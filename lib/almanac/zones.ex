defmodule Almanac.Zones do
  @moduledoc """
  The names people type for a time zone, and the IANA identifier each means.

  A city is named in the reader's own language and in English: `Tokio` and
  `Tokyo` are both `Asia/Tokyo` in German. A country names a zone only
  where it has exactly one, and a state or province where all of it keeps one:
  `Kalifornien` is `America/Los_Angeles`, and Texas names none. Airport codes and
  a few other names are written here by hand, because CLDR has no answer for them.

  The names are kept in `Almanac.Table`, built for a locale the first time it is
  asked for.

  ## Where the names come from

  The names of countries and states are CLDR's, read through Localize, and so are
  those of the cities that a zone is named for. Those of the other cities are
  Wikidata's. The identifiers are IANA's. The aliases, the countries that span
  several zones and the airport codes are this module's own.

  ## Why a curated list rather than every IANA city

  IANA ships 597 zones, and taking the last path segment of each would give a
  city index for free. It would also give `Truk`, `Thule`, `Yap`, and a long
  tail of names that collide with ordinary words. This dataset is meant to be
  offered any word of any text, where a word wrongly taken for a place does
  more harm than a place that is missed. So it is curated to the large cities
  people write down. For text that is already known to name a place,
  `Almanac.Cities` has every city IANA's table does, and `Almanac.Places` has
  thousands more and answers with every place a name can mean.

  """

  @behaviour Almanac.Names
  @behaviour Almanac.Table

  alias Almanac.{Locales, Name, Names, Regions, Table}
  alias Almanac.Places.Store

  # The zones this module will name. Which zones are worth naming is a product
  # judgement and stays here.
  #
  # What their *names* are is not. Every name comes from
  # `Localize.DateTime.Timezone.exemplar_city/3`, which returns the locale's own
  # exemplar city and falls back to deriving one from the identifier, exactly as
  # TR35 prescribes. That is what makes `Tokio` work in German and
  # `Londres` in French without a word of it being written down here.
  @zones [
    "Africa/Cairo",
    "Africa/Johannesburg",
    "Africa/Lagos",
    "Africa/Nairobi",
    "America/Argentina/Buenos_Aires",
    "America/Bogota",
    "America/Chicago",
    "America/Denver",
    "America/Lima",
    "America/Los_Angeles",
    "America/Mexico_City",
    "America/New_York",
    "America/Santiago",
    "America/Sao_Paulo",
    "America/Toronto",
    "America/Vancouver",
    "Asia/Bangkok",
    "Asia/Dubai",
    "Asia/Ho_Chi_Minh",
    "Asia/Hong_Kong",
    "Asia/Jakarta",
    "Asia/Jerusalem",
    "Asia/Karachi",
    "Asia/Kolkata",
    "Asia/Manila",
    "Asia/Riyadh",
    "Asia/Seoul",
    "Asia/Shanghai",
    "Asia/Singapore",
    "Asia/Taipei",
    "Asia/Tehran",
    "Asia/Tokyo",
    "Atlantic/Reykjavik",
    "Australia/Brisbane",
    "Australia/Melbourne",
    "Australia/Perth",
    "Australia/Sydney",
    "Europe/Amsterdam",
    "Europe/Athens",
    "Europe/Berlin",
    "Europe/Brussels",
    "Europe/Copenhagen",
    "Europe/Dublin",
    "Europe/Helsinki",
    "Europe/Istanbul",
    "Europe/Kyiv",
    "Europe/Lisbon",
    "Europe/London",
    "Europe/Madrid",
    "Europe/Moscow",
    "Europe/Oslo",
    "Europe/Paris",
    "Europe/Prague",
    "Europe/Rome",
    "Europe/Stockholm",
    "Europe/Vienna",
    "Europe/Warsaw",
    "Europe/Zurich",
    "Pacific/Auckland",
    "Pacific/Honolulu"
  ]

  # Large cities that share the zone of another, by their Wikidata id. CLDR has no
  # names for them, so those are Wikidata's, in `priv/places/zone_names.tsv`. The
  # zones are written here by hand.
  #
  # A city goes in only when its name means one place to most readers. `Portland`
  # and `Washington` each name two, in different zones, and stay out.
  @cities %{
    # Atlanta
    "Q23556" => "America/New_York",
    # Austin
    "Q16559" => "America/Chicago",
    # Barcelona
    "Q1492" => "Europe/Madrid",
    # Beijing
    "Q956" => "Asia/Shanghai",
    # Bengaluru
    "Q1355" => "Asia/Kolkata",
    # Boston
    "Q100" => "America/New_York",
    # Cape Town
    "Q5465" => "Africa/Johannesburg",
    # Dallas
    "Q16557" => "America/Chicago",
    # Delhi
    "Q1353" => "Asia/Kolkata",
    # Edinburgh
    "Q23436" => "Europe/London",
    # Frankfurt
    "Q1794" => "Europe/Berlin",
    # Geneva
    "Q71" => "Europe/Zurich",
    # Hamburg
    "Q1055" => "Europe/Berlin",
    # Hanoi
    "Q1858" => "Asia/Ho_Chi_Minh",
    # Houston
    "Q16555" => "America/Chicago",
    # Las Vegas
    "Q23768" => "America/Los_Angeles",
    # Lyon
    "Q456" => "Europe/Paris",
    # Manchester
    "Q18125" => "Europe/London",
    # Miami
    "Q8652" => "America/New_York",
    # Milan
    "Q490" => "Europe/Rome",
    # Montreal
    "Q340" => "America/Toronto",
    # Mumbai
    "Q1156" => "Asia/Kolkata",
    # Munich
    "Q1726" => "Europe/Berlin",
    # Osaka
    "Q35765" => "Asia/Tokyo",
    # Ottawa
    "Q1930" => "America/Toronto",
    # Philadelphia
    "Q1345" => "America/New_York",
    # Rio De Janeiro
    "Q8678" => "America/Sao_Paulo",
    # San Diego
    "Q16552" => "America/Los_Angeles",
    # San Francisco
    "Q62" => "America/Los_Angeles",
    # Seattle
    "Q5083" => "America/Los_Angeles",
    # Shenzhen
    "Q15174" => "Asia/Shanghai",
    # Tel Aviv
    "Q33935" => "Asia/Jerusalem",
    # Wellington
    "Q23661" => "Pacific/Auckland"
  }

  # Older names for a zone's own city, and names written another way.
  @aliases %{
    "bogota" => "America/Bogota",
    "kiev" => "Europe/Kyiv",
    "sao paulo" => "America/Sao_Paulo"
  }

  # States and provinces that keep one time zone, which `Almanac.Regions` has.
  # Left out are the names a word of any text could be: `Virginia` and `Victoria`
  # are people, `Georgia` is a country, and `Washington` and `New York` are first
  # of all cities.
  @states [
    :usal,
    :usar,
    :usca,
    :usco,
    :usct,
    :ushi,
    :usia,
    :usil,
    :usla,
    :usma,
    :usmd,
    :usmn,
    :usmo,
    :usms,
    :usmt,
    :usnc,
    :usnh,
    :usnj,
    :usnm,
    :usoh,
    :usok,
    :uspa,
    :usri,
    :ussc,
    :usut,
    :usvt,
    :uswi,
    :uswv,
    :uswy,
    :caab,
    :camb,
    :canb,
    :cans,
    :auqld,
    :ausa,
    :autas,
    :auwa,
    :aunt,
    :gbeng,
    :gbsct,
    :gbwls,
    :deby,
    :esct,
    :esan
  ]

  # Countries, using the capital's zone where the country spans several.
  @countries %{
    "argentina" => "America/Argentina/Buenos_Aires",
    "australia" => "Australia/Sydney",
    "brazil" => "America/Sao_Paulo",
    "canada" => "America/Toronto",
    "china" => "Asia/Shanghai",
    "france" => "Europe/Paris",
    "germany" => "Europe/Berlin",
    "india" => "Asia/Kolkata",
    "ireland" => "Europe/Dublin",
    "italy" => "Europe/Rome",
    "japan" => "Asia/Tokyo",
    "mexico" => "America/Mexico_City",
    "netherlands" => "Europe/Amsterdam",
    "new zealand" => "Pacific/Auckland",
    "norway" => "Europe/Oslo",
    "poland" => "Europe/Warsaw",
    "russia" => "Europe/Moscow",
    "singapore" => "Asia/Singapore",
    "spain" => "Europe/Madrid",
    "sweden" => "Europe/Stockholm",
    "switzerland" => "Europe/Zurich",
    "thailand" => "Asia/Bangkok",
    "turkey" => "Europe/Istanbul",
    "uk" => "Europe/London",
    "usa" => "America/New_York"
  }

  # Airport codes, which people use as shorthand for a city rather than an
  # airport: `7:30am LAX`.
  @airports %{
    "ams" => "Europe/Amsterdam",
    "atl" => "America/New_York",
    "bkk" => "Asia/Bangkok",
    "bos" => "America/New_York",
    "cdg" => "Europe/Paris",
    "dfw" => "America/Chicago",
    "dub" => "Europe/Dublin",
    "dxb" => "Asia/Dubai",
    "fco" => "Europe/Rome",
    "fra" => "Europe/Berlin",
    "hkg" => "Asia/Hong_Kong",
    "hnd" => "Asia/Tokyo",
    "iad" => "America/New_York",
    "ist" => "Europe/Istanbul",
    "jfk" => "America/New_York",
    "lax" => "America/Los_Angeles",
    "lhr" => "Europe/London",
    "mel" => "Australia/Melbourne",
    "mex" => "America/Mexico_City",
    "mia" => "America/New_York",
    "muc" => "Europe/Berlin",
    "nrt" => "Asia/Tokyo",
    "ord" => "America/Chicago",
    "sfo" => "America/Los_Angeles",
    "sin" => "Asia/Singapore",
    "syd" => "Australia/Sydney",
    "yyz" => "America/Toronto",
    "zrh" => "Europe/Zurich"
  }

  @doc """
  Resolves a name to a zone identifier.

  ### Arguments

  * `name` is a city, a country or an airport code, in any case, with or
    without its accents.

  * `locale` is the locale the name is written in. English names are read in
    every locale. The default is `:en`.

  ### Returns

  * `{:ok, identifier}` where `identifier` is an IANA zone identifier, or

  * `:error` when the name is not a zone — which is the common case, since
    most words are not.

  ### Examples

      iex> Almanac.Zones.resolve("Tokio", :de)
      {:ok, "Asia/Tokyo"}

      iex> Almanac.Zones.resolve("breakfast")
      :error

  """
  @impl Names
  @spec resolve(String.t(), Locales.locale()) :: {:ok, String.t()} | :error
  def resolve(name, locale \\ :en) do
    Names.resolve(__MODULE__, name, locale)
  end

  @doc """
  The length of the longest name a locale can match, in characters.

  ### Arguments

  * `locale` is the locale the name is written in. The default is `:en`.

  ### Returns

  * An integer.

  ### Example

      iex> Almanac.Zones.maximum_length(:en) >= String.length("Buenos Aires")
      true

  """
  @impl Names
  @spec maximum_length(Locales.locale()) :: non_neg_integer()
  def maximum_length(locale \\ :en) do
    Names.maximum_length(__MODULE__, locale)
  end

  @doc """
  The zone identifiers this module will name.

  ### Returns

  * A list of IANA identifiers.

  ### Example

      iex> "Asia/Tokyo" in Almanac.Zones.zones()
      true

  """
  @spec zones() :: [String.t()]
  def zones do
    @zones
  end

  @doc false
  @spec cities() :: %{String.t() => String.t()}
  def cities do
    @cities
  end

  @doc false
  @impl Table
  def rows(locale_id) do
    # The reader's own names first, then the identifier-derived ones. A German
    # reader should be understood when they write `Tokio`, and no less when they write
    # `Tokyo` — the IANA name is what half the world's software prints, and
    # somebody pasting a booking confirmation is not switching locale first.
    [own | read_too] = city_names(locale_id)

    Names.rows(
      [cities(locale_id), own, cities(:en)] ++
        read_too ++
        [
          @aliases,
          countries(locale_id),
          countries(:en),
          @countries,
          states(locale_id),
          states(:en),
          @airports
        ]
    )
  end

  # The names of the cities CLDR has none for, the reader's own first. The file is
  # part of the package, and without it only these cities go unnamed.
  defp city_names(locale_id) do
    named = Enum.group_by(name_rows(), fn [_id, locale, _name] -> locale end)

    for locale <- Store.locales(Atom.to_string(locale_id)) do
      for [id, _locale, name] <- Map.get(named, locale, []),
          zone = Map.get(@cities, id),
          not is_nil(zone),
          into: %{} do
        {Name.normalize(name), zone}
      end
    end
  end

  defp name_rows do
    case File.read(Application.app_dir(:almanac, "priv/places/zone_names.tsv")) do
      {:ok, text} ->
        for line <- String.split(text, "\n", trim: true),
            [_id, _locale, _name] = row <- [String.split(line, "\t")],
            not String.starts_with?(line, "#") do
          row
        end

      {:error, _reason} ->
        []
    end
  end

  defp states(locale_id) do
    for state <- @states,
        {:ok, zone} <- [Regions.zone(state)],
        {:ok, name} <- [Localize.Territory.Subdivision.display_name(state, locale: locale_id)],
        into: %{} do
      {Name.normalize(name), zone}
    end
  end

  # City name to zone, in the reader's language. English is not a special
  # case: `London` reaches this the same way `Londres` does, because
  # `exemplar_city/3` derives a name from the identifier wherever CLDR has
  # none — which is most of them, English included.
  defp cities(locale_id) do
    for zone <- @zones,
        {:ok, city} <- [Localize.DateTime.Timezone.exemplar_city(zone, locale_id)],
        into: %{} do
      {Name.normalize(city), zone}
    end
  end

  # A country name means a zone only where the country *has* one zone. `Japan`
  # is unambiguous and `Vereinigtes Königreich` is too; the United States has
  # twenty-nine and Australia twelve, so naming either says nothing about which
  # clock. That is the same test CLDR applies when it chooses between a country
  # name and a city for a zone's display name.
  defp countries(locale_id) do
    territories = Localize.DateTime.Timezone.territories_by_timezone()

    for zone <- @zones,
        territory = Map.get(territories, zone),
        not is_nil(territory),
        Localize.DateTime.Timezone.timezone_count_for_territory(territory) == {:ok, 1},
        {:ok, name} <- [Localize.Territory.display_name(territory, locale: locale_id)],
        into: %{} do
      {Name.normalize(name), zone}
    end
  end
end
