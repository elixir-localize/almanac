defmodule Almanac.Places do
  @moduledoc """
  Every place a name can mean: the world's larger cities, its countries, and
  their states and provinces.

  This is for text already known to name a place, such as what follows "in", or
  what is typed into a field that asks for one. `Reading` and `Nice` are cities
  here. `Almanac.Zones` is for a word of any text, and knows neither.

  A name often means several places, so `resolve/2` answers with all of them and
  chooses none. The caller takes the first, or uses the country and state of each
  to ask which was meant.

  ## What it needs

  The cities are kept in a SQLite file, which is read through
  [`exqlite`](https://hexdocs.pm/exqlite). That is an optional dependency, so an
  application that uses this module has to add it:

      {:exqlite, "~> 0.44"}

  Without it every answer is an `Almanac.Places.UnavailableError`. No other part
  of Almanac needs it.

  ## Which cities

  Those of 100,000 people or more, every capital, and every city IANA names a
  time zone for: some 5,400 in all. China's counties are left out, and so are the
  districts of a city, though not the special wards of Tokyo.

  ## Which names

  A city is named as Wikidata names it, in each language CLDR has a locale for.
  Its larger languages name nearly every city and its smaller ones few: Croatian
  has a name for about four in ten. English names are read in every locale, so a
  city with no name in the reader's language is still found by its English one.
  The names of countries and states are CLDR's, and a country has its short and
  other names too, such as `UK` and `Turkey`.

  A name is matched with its accents folded, as `Almanac.Name.fold/1` does, so
  `San Jose` finds the city in California and `San José` in Costa Rica.

  The few airport codes `Almanac.Zones` knows, such as `LHR`, are here too, with
  where each airport is.

  ## Where the data comes from, and its license

  The cities, their names, places and populations, and the airports are from
  [Wikidata](https://www.wikidata.org), which puts no conditions on them. The time
  zones of the cities are worked out from
  [OpenStreetMap](https://www.openstreetmap.org/copyright), and are under the Open
  Database License. An application that is shipped with `priv/places/zones.db`,
  or that shows the public something made from it, has to credit OpenStreetMap's
  contributors, as `LICENSE.md` says.

  """

  alias Almanac.{Airports, Locales, Place, Regions}
  alias Almanac.Places.{Store, UnavailableError}

  @doc """
  Every place a name can mean.

  ### Arguments

  * `name` is the name of a city, a country, a state or a province, or the code
    of an airport, in any case, with or without its accents.

  * `locale` is the locale the name is written in. English names are read in
    every locale. The default is `:en`.

  ### Returns

  * `{:ok, places}` where `places` is a list of `t:Almanac.Place.t/0`. The
    countries are first, then the cities with the most populous first, then the
    states, and then an airport. It is empty when the name is no place's, or

  * `{:error, exception}` when the cities cannot be read. The exception is an
    `Almanac.Places.UnavailableError`.

  ### Examples

      iex> {:ok, [vienna | _others]} = Almanac.Places.resolve("Wien", :de)
      iex> {vienna.kind, vienna.territories, vienna.zone}
      {:city, [:AT], "Europe/Vienna"}

      iex> {:ok, places} = Almanac.Places.resolve("Portland")
      iex> for place <- places, do: place.subdivision
      [:usor, :jm04]

      iex> Almanac.Places.resolve("breakfast")
      {:ok, []}

  """
  @spec resolve(String.t(), Locales.locale()) ::
          {:ok, [Place.t()]} | {:error, UnavailableError.t()}
  def resolve(name, locale \\ :en)

  def resolve(name, locale) when is_binary(name) do
    with {:ok, rows} <- Store.find(name, locale) do
      cities = Enum.map(rows, &city/1)
      {states, countries} = Enum.split_with(Regions.find(name, locale), &state?/1)

      {:ok, countries ++ cities ++ states ++ Airports.find(name)}
    end
  end

  def resolve(_not_a_name, _locale) do
    {:ok, []}
  end

  @doc """
  The length of the longest name a locale can match, in characters.

  ### Arguments

  * `locale` is the locale the name is written in. The default is `:en`.

  ### Returns

  * `{:ok, length}`, or

  * `{:error, exception}` when the cities cannot be read.

  ### Example

      iex> {:ok, length} = Almanac.Places.maximum_length(:en)
      iex> length >= String.length("Saint Petersburg")
      true

  """
  @spec maximum_length(Locales.locale()) ::
          {:ok, non_neg_integer()} | {:error, UnavailableError.t()}
  def maximum_length(locale \\ :en) do
    with {:ok, length} <- Store.maximum_length(locale) do
      {:ok, max(length, Regions.maximum_length(locale))}
    end
  end

  defp state?(%Place{kind: kind}) do
    kind == :subdivision
  end

  defp city(row) do
    %Place{
      kind: :city,
      id: row.id,
      name: row.name,
      coordinates: {row.longitude, row.latitude},
      population: row.population,
      territories: Enum.flat_map(row.territories, &codes/1),
      subdivision: List.first(codes(row.subdivision)),
      zone: row.zone
    }
  end

  defp codes(text) do
    case Regions.code(text) do
      {:ok, code} -> [code]
      :error -> []
    end
  end
end
