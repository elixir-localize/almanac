defmodule Almanac.Places.Store do
  @moduledoc """
  Reads the cities of `Almanac.Places` out of SQLite.

  One supervised process owns the connection, which only ever reads, and it
  answers one lookup at a time. A lookup takes some microseconds, so a queue of
  them is short.

  The process starts whether or not the `:exqlite` dependency and the data files
  are there. Where they are not it holds no connection, and answers every lookup
  with an `Almanac.Places.UnavailableError` that says what is missing.

  ## Why two files

  `places.db` has the cities and their names, from Wikidata, which puts no
  conditions on them. `zones.db` has the time zone of each, worked out from
  OpenStreetMap's boundaries and under the Open Database License. They are kept
  apart so that the license covers the second alone.

  """

  use GenServer

  alias Almanac.{Locales, Name}
  alias Almanac.Places.UnavailableError

  @sqlite Exqlite.Sqlite3
  @compile {:no_warn_undefined, @sqlite}

  # The most locales a name is looked for in: `zh-Hant-HK`, `zh-Hant`, `zh`,
  # English, and the names that are for every language.
  @most_locales 6

  @find """
  SELECT place.id, place.latitude, place.longitude, place.population,
         place.territories, place.subdivision, zone.zone, name.locale, name.name
  FROM name
  JOIN place ON place.id = name.place
  LEFT JOIN zones.zone AS zone ON zone.place = place.id
  WHERE name.locale IN (?1, ?2, ?3, ?4, ?5, ?6) AND name.folded = ?7
  ORDER BY place.population IS NULL, place.population DESC, place.id
  """

  @longest "SELECT max(length) FROM longest WHERE locale IN (?1, ?2, ?3, ?4, ?5, ?6)"

  @typedoc "One name of one city, with what is known of the city."
  @type row :: %{
          id: String.t(),
          latitude: float(),
          longitude: float(),
          population: non_neg_integer() | nil,
          territories: [String.t()],
          subdivision: String.t() | nil,
          zone: String.t() | nil,
          locale: String.t(),
          name: String.t()
        }

  @doc """
  Starts the process that owns the connection.

  ### Arguments

  * `options` is a keyword list of options.

  ### Options

  * `:name` is the name to register the process under. The default is this
    module.

  * `:directory` is where the two data files are. The default is Almanac's own.

  ### Returns

  * `{:ok, pid}`, or

  * `{:error, {:already_started, pid}}` when there is one of that name.

  """
  @spec start_link(Keyword.t()) :: GenServer.on_start()
  def start_link(options \\ []) do
    name = Keyword.get(options, :name, __MODULE__)
    GenServer.start_link(__MODULE__, options, name: name)
  end

  @doc """
  The cities a name can mean, the most populous first.

  ### Arguments

  * `name` is a name as somebody typed it.

  * `locale` is the locale it is written in.

  * `server` is the process to ask. The default is the one Almanac starts.

  ### Returns

  * `{:ok, rows}`, which has one row for each city and is empty when there is
    none, or

  * `{:error, exception}` when the data cannot be read.

  """
  @spec find(String.t(), Locales.locale(), GenServer.server()) ::
          {:ok, [row()]} | {:error, UnavailableError.t()}
  def find(name, locale, server \\ __MODULE__) do
    locales = locales(locale_id(locale))

    with {:ok, rows} <- call(server, {:find, locales, Name.fold(name)}) do
      {:ok, one_each(rows, locales)}
    end
  end

  @doc """
  The length of the longest name of a city in a locale, in characters.

  ### Arguments

  * `locale` is the locale the name is written in.

  * `server` is the process to ask. The default is the one Almanac starts.

  ### Returns

  * `{:ok, length}`, or

  * `{:error, exception}` when the data cannot be read.

  """
  @spec maximum_length(Locales.locale(), GenServer.server()) ::
          {:ok, non_neg_integer()} | {:error, UnavailableError.t()}
  def maximum_length(locale, server \\ __MODULE__) do
    call(server, {:maximum_length, locales(locale_id(locale))})
  end

  @doc """
  The locales whose names a locale reads, its own first.

  A name that is the same in one of the later ones is not kept in an earlier
  one, so a lookup has to read them all.

  ### Arguments

  * `locale_id` is a CLDR locale id, as a string.

  ### Returns

  * A list of ids. English is in every one, and so is `mul`, where Wikidata keeps
    the names that are for any language.

  ### Example

      iex> Almanac.Places.Store.locales("zh-Hant-HK")
      ["zh-Hant-HK", "zh-Hant", "zh", "en", "mul"]

  """
  @spec locales(String.t()) :: [String.t()]
  def locales("mul") do
    ["mul"]
  end

  def locales(locale_id) do
    locale_id
    |> String.split("-")
    |> shortened()
    |> norwegian()
    |> Kernel.++(["en", "mul"])
    |> Enum.uniq()
    |> Enum.take(@most_locales)
  end

  defp shortened([_language] = subtags) do
    subtags
  end

  defp shortened(subtags) do
    [Enum.join(subtags, "-") | subtags |> Enum.drop(-1) |> shortened()]
  end

  # Wikidata keeps Bokmål under both codes, and Nynorsk has few names of its own.
  defp norwegian(locales) do
    if List.last(locales) in ["nb", "nn"] do
      locales ++ ["no"]
    else
      locales
    end
  end

  defp locale_id(locale) do
    locale
    |> Locales.id()
    |> Atom.to_string()
  end

  # A city found by its name in several of the locales has the first one's.
  defp one_each(rows, locales) do
    named = Enum.group_by(rows, & &1.id)

    rows
    |> Enum.uniq_by(& &1.id)
    |> Enum.map(fn %{id: id} ->
      named
      |> Map.fetch!(id)
      |> Enum.min_by(fn row -> Enum.find_index(locales, &(&1 == row.locale)) end)
    end)
  end

  defp call(server, request) do
    if is_nil(GenServer.whereis(server)) do
      {:error, UnavailableError.exception(reason: :not_started)}
    else
      GenServer.call(server, request)
    end
  end

  @impl GenServer
  def init(options) do
    {:ok, open(directory(options))}
  end

  @impl GenServer
  def handle_call(_request, _from, {:error, _exception} = unavailable) do
    {:reply, unavailable, unavailable}
  end

  def handle_call({:find, locales, folded}, _from, {:ok, open} = state) do
    {:reply, found(query(open, :find, padded(locales) ++ [folded])), state}
  end

  def handle_call({:maximum_length, locales}, _from, {:ok, open} = state) do
    {:reply, length_found(query(open, :longest, padded(locales))), state}
  end

  defp directory(options) do
    Keyword.get_lazy(options, :directory, fn -> Application.app_dir(:almanac, "priv/places") end)
  end

  defp open(directory) do
    places = Path.join(directory, "places.db")
    zones = Path.join(directory, "zones.db")

    cond do
      not Code.ensure_loaded?(@sqlite) -> unavailable(:no_exqlite)
      not (File.regular?(places) and File.regular?(zones)) -> unavailable(:no_data)
      true -> connect(places, zones)
    end
  end

  defp connect(places, zones) do
    with {:ok, connection} <- sqlite(@sqlite.open(places, mode: :readonly)),
         :ok <- sqlite(@sqlite.execute(connection, attach(zones))),
         {:ok, find} <- sqlite(@sqlite.prepare(connection, @find)),
         {:ok, longest} <- sqlite(@sqlite.prepare(connection, @longest)) do
      {:ok, %{connection: connection, find: find, longest: longest}}
    end
  end

  defp attach(path) do
    "ATTACH DATABASE '#{String.replace(path, "'", "''")}' AS zones"
  end

  defp query(open, statement, values) do
    prepared = Map.fetch!(open, statement)

    with :ok <- sqlite(@sqlite.bind(prepared, values)) do
      sqlite(@sqlite.fetch_all(open.connection, prepared))
    end
  end

  # SQLite says what is wrong in an atom or in a string.
  defp sqlite({:error, reason}) do
    unavailable({:sqlite, to_string(reason)})
  end

  defp sqlite(answer) do
    answer
  end

  defp unavailable(reason) do
    {:error, UnavailableError.exception(reason: reason)}
  end

  # A statement has a fixed number of places for locales, and a name is never
  # kept under none.
  defp padded(locales) do
    locales ++ List.duplicate(nil, @most_locales - length(locales))
  end

  defp found({:ok, rows}) do
    {:ok, Enum.map(rows, &row/1)}
  end

  defp found({:error, _exception} = error) do
    error
  end

  defp length_found({:ok, [[length]]}) do
    {:ok, length || 0}
  end

  defp length_found({:error, _exception} = error) do
    error
  end

  defp row([id, latitude, longitude, population, territories, subdivision, zone, locale, name]) do
    %{
      id: "Q#{id}",
      latitude: latitude,
      longitude: longitude,
      population: population,
      territories: String.split(territories),
      subdivision: subdivision,
      zone: zone,
      locale: locale,
      name: name
    }
  end
end
