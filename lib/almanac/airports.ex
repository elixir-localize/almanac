defmodule Almanac.Airports do
  @moduledoc """
  The airports people name by their code, and where each is.

  A code is shorthand for a city as often as for an airport: `7:30am LAX`. So
  these are a few that are well known and are not words, chosen by hand.
  `Almanac.Zones` reads the time zone of each, and `Almanac.Places` the whole of
  it.

  The coordinates are from [Wikidata](https://www.wikidata.org), under CC0. They
  and the time zones are written here by hand, and owe nothing to OpenStreetMap.

  """

  alias Almanac.{Name, Place}

  # The coordinates are a longitude and then a latitude, as Astro takes them.
  @airports %{
    "AMS" => {{4.7642, 52.3081}, :NL, "Europe/Amsterdam"},
    "ATL" => {{-84.4281, 33.6367}, :US, "America/New_York"},
    "BKK" => {{100.7472, 13.6811}, :TH, "Asia/Bangkok"},
    "BOS" => {{-71.0064, 42.3631}, :US, "America/New_York"},
    "CDG" => {{2.5478, 49.0097}, :FR, "Europe/Paris"},
    "DFW" => {{-97.0381, 32.8969}, :US, "America/Chicago"},
    "DUB" => {{-6.27, 53.4214}, :IE, "Europe/Dublin"},
    "DXB" => {{55.3644, 25.2528}, :AE, "Asia/Dubai"},
    "FCO" => {{12.2499, 41.7956}, :IT, "Europe/Rome"},
    "FRA" => {{8.5705, 50.0333}, :DE, "Europe/Berlin"},
    "HKG" => {{113.9144, 22.3089}, :HK, "Asia/Hong_Kong"},
    "HND" => {{139.7811, 35.5533}, :JP, "Asia/Tokyo"},
    "IAD" => {{-77.4558, 38.9444}, :US, "America/New_York"},
    "IST" => {{28.7422, 41.2608}, :TR, "Europe/Istanbul"},
    "JFK" => {{-73.78, 40.64}, :US, "America/New_York"},
    "LAX" => {{-118.4081, 33.9425}, :US, "America/Los_Angeles"},
    "LHR" => {{-0.4614, 51.4775}, :GB, "Europe/London"},
    "MEL" => {{144.8433, -37.6733}, :AU, "Australia/Melbourne"},
    "MEX" => {{-99.0719, 19.4361}, :MX, "America/Mexico_City"},
    "MIA" => {{-80.2906, 25.7933}, :US, "America/New_York"},
    "MUC" => {{11.7861, 48.3538}, :DE, "Europe/Berlin"},
    "NRT" => {{140.3885, 35.7649}, :JP, "Asia/Tokyo"},
    "ORD" => {{-87.9047, 41.9786}, :US, "America/Chicago"},
    "SFO" => {{-122.375, 37.6189}, :US, "America/Los_Angeles"},
    "SIN" => {{103.9894, 1.3592}, :SG, "Asia/Singapore"},
    "SYD" => {{151.1761, -33.9483}, :AU, "Australia/Sydney"},
    "YYZ" => {{-79.6306, 43.6767}, :CA, "America/Toronto"},
    "ZRH" => {{8.5481, 47.4581}, :CH, "Europe/Zurich"}
  }

  @doc """
  The time zone of each airport, by its code as `Almanac.Name.normalize/1` has it.

  ### Returns

  * A map of codes to IANA time zone identifiers.

  ### Example

      iex> Almanac.Airports.zones()["lhr"]
      "Europe/London"

  """
  @spec zones() :: %{String.t() => String.t()}
  def zones do
    Map.new(@airports, fn {code, {_coordinates, _territory, zone}} ->
      {Name.normalize(code), zone}
    end)
  end

  @doc """
  The airport a code names.

  ### Arguments

  * `name` is a code of three letters, in any case.

  ### Returns

  * A list of the one `t:Almanac.Place.t/0`, or an empty list when the code is not
    one of these.

  ### Examples

      iex> [munich] = Almanac.Airports.find("muc")
      iex> {munich.kind, munich.id, munich.zone}
      {:airport, "MUC", "Europe/Berlin"}

      iex> Almanac.Airports.find("breakfast")
      []

  """
  @spec find(String.t()) :: [Place.t()]
  def find(name) do
    code =
      name
      |> Name.normalize()
      |> String.upcase()

    case Map.fetch(@airports, code) do
      {:ok, airport} -> [place(code, airport)]
      :error -> []
    end
  end

  defp place(code, {coordinates, territory, zone}) do
    %Place{
      kind: :airport,
      id: code,
      name: code,
      coordinates: coordinates,
      territories: [territory],
      zone: zone
    }
  end
end
