defmodule Almanac.Cities do
  @moduledoc """
  Every city IANA names a time zone for, and where it is.

  A name resolves to the zone of the city, in the reader's own language and in
  English, and the zone to the city's coordinates. This is a far wider
  vocabulary than `Almanac.Zones`, and deliberately so: `Nome` and `Thule` are
  words that would be dangerous to treat as places in ordinary text, and are
  plainly places in a question that has already asked for one.

  The names are kept in `Almanac.Table`, built for a locale the first time it is
  asked for. The coordinates are the same in every language, so they are read
  when this module compiles.

  ## Where the names come from

  They are CLDR's, read through Localize, which derives one from the zone's
  identifier where CLDR has none.

  The zones and their coordinates are IANA's own table,
  `priv/iana/zone.tab`, public domain and shipped with every copy of tzdb. Its
  precision is the arc-minute or better, and its city is the city the zone is
  named for. A new one comes with a new release of Almanac.

  An older name, such as `Asia/Calcutta`, is not in that table. CLDR knows it as
  another name for a zone that is, so it has that zone's coordinates.

  """

  @behaviour Almanac.Names
  @behaviour Almanac.Table

  alias Almanac.{Locales, Name, Names, Point, Table, ZoneTable}
  alias Localize.DateTime.Timezone

  @table Path.join([:code.priv_dir(:almanac), "iana", "zone.tab"])
  @external_resource @table

  # IANA writes each zone's principal city as ISO 6709: a sign, then degrees
  # and minutes and optionally seconds, run together with no separator —
  # `+415100-0873900` is Chicago. Read once, at compile time, into a map from
  # zone identifier to `{longitude, latitude}` in the order Astro takes them.
  {:ok, zones} =
    @table
    |> File.read!()
    |> ZoneTable.parse()

  @coordinates Map.new(zones, fn {zone, {_country, point}} -> {zone, Point.parse(point)} end)

  # CLDR has these as other names for a zone with a city, `EST` for Panama's.
  # They name an offset, and a reader who gives one has not said where they are.
  @offset_names ["CET", "EET", "EST", "HST", "MET", "MST", "WET"]

  @doc """
  Resolves the name of a city to its time zone.

  ### Arguments

  * `name` is a city, in any case, with or without its accents.

  * `locale` is the locale the name is written in. English names are read in
    every locale. The default is `:en`.

  ### Returns

  * `{:ok, identifier}` where `identifier` is an IANA zone identifier, or

  * `:error` when IANA names no zone for such a city.

  ### Examples

      iex> Almanac.Cities.resolve("Kairo", :de)
      {:ok, "Africa/Cairo"}

      iex> Almanac.Cities.resolve("Atlantis")
      :error

  """
  @impl Names
  @spec resolve(String.t(), Locales.locale()) :: {:ok, String.t()} | :error
  def resolve(name, locale \\ :en) do
    Names.resolve(__MODULE__, name, locale)
  end

  @doc """
  The coordinates of a zone's principal city.

  An older name for a zone has the coordinates of the zone it is now a name for.
  Where IANA has merged one city's zone into another's, that is the other city:
  `America/Montreal` has the coordinates of Toronto.

  ### Arguments

  * `zone` is an IANA zone identifier, current or older.

  ### Returns

  * `{:ok, {longitude, latitude}}`, in the order Astro takes them, or

  * `:error` when there is no such zone, or when it names an offset and not a
    place, as `Etc/UTC` and `EST` do.

  ### Examples

      iex> {:ok, {longitude, latitude}} = Almanac.Cities.coordinates("America/Chicago")
      iex> {Float.round(longitude, 2), Float.round(latitude, 2)}
      {-87.65, 41.85}

      iex> Almanac.Cities.coordinates("Asia/Calcutta") == Almanac.Cities.coordinates("Asia/Kolkata")
      true

      iex> Almanac.Cities.coordinates("Middle/Earth")
      :error

  """
  @spec coordinates(String.t()) :: {:ok, {float(), float()}} | :error
  def coordinates(zone) when is_map_key(@coordinates, zone) do
    Map.fetch(@coordinates, zone)
  end

  def coordinates(zone) when zone in @offset_names do
    :error
  end

  def coordinates(zone) do
    zone
    |> Timezone.short_zone_id()
    |> Timezone.get_short_zone()
    |> current_coordinates()
  end

  @doc """
  The length of the longest name a locale can match, in characters.

  ### Arguments

  * `locale` is the locale the name is written in. The default is `:en`.

  ### Returns

  * An integer.

  ### Example

      iex> Almanac.Cities.maximum_length(:en) >= String.length("New Salem, North Dakota")
      true

  """
  @impl Names
  @spec maximum_length(Locales.locale()) :: non_neg_integer()
  def maximum_length(locale \\ :en) do
    Names.maximum_length(__MODULE__, locale)
  end

  @doc """
  The zones whose cities are named here.

  ### Returns

  * A list of IANA identifiers.

  ### Example

      iex> "Europe/Paris" in Almanac.Cities.zones()
      true

  """
  @spec zones() :: [String.t()]
  def zones do
    Map.keys(@coordinates)
  end

  @doc false
  @impl Table
  def rows(locale_id) do
    # The reader's own language first, then English, because somebody pasting a
    # booking confirmation is not switching locale first.
    Names.rows([cities(locale_id), cities(:en)])
  end

  # CLDR gives a zone's names together, and at most one of them is in the table.
  defp current_coordinates(%{aliases: [_ | _] = names}) do
    names
    |> Enum.find(&is_map_key(@coordinates, &1))
    |> then(&Map.fetch(@coordinates, &1))
  end

  defp current_coordinates(_no_names) do
    :error
  end

  defp cities(locale_id) do
    for zone <- zones(),
        {:ok, city} <- [Localize.DateTime.Timezone.exemplar_city(zone, locale_id)],
        into: %{} do
      {Name.normalize(city), zone}
    end
  end
end
