defmodule Mix.Tasks.Almanac.BuildPlaces do
  @shortdoc "Builds the SQLite files Almanac.Places reads"

  @moduledoc """
  Builds `priv/places/places.db` and `priv/places/zones.db` from the text files in
  `data/places`.

      mix almanac.build_places
      mix almanac.build_places --force

  The two files are not committed. They are built before the tests and before the
  package is, and only when something they are built from is newer than they are.
  That includes `Almanac.Name`, since each name is kept as it folds it.

  ## Options

  * `--force` builds them whether or not they are out of date.

  """

  use Mix.Task

  alias Almanac.Name
  alias Almanac.Places.Files
  alias Exqlite.Sqlite3

  @sources ["data/places/cities.tsv", "data/places/names.tsv", "data/places/zones.tsv"]
  @code ["lib/almanac/name.ex", "mix/tasks/almanac.build_places.ex", "mix.lock"]

  @places_schema """
  CREATE TABLE place (
    id INTEGER PRIMARY KEY,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    population INTEGER,
    territories TEXT NOT NULL,
    subdivision TEXT
  );
  CREATE TABLE name (
    locale TEXT NOT NULL,
    folded TEXT NOT NULL,
    place INTEGER NOT NULL,
    name TEXT NOT NULL,
    PRIMARY KEY (locale, folded, place)
  ) WITHOUT ROWID;
  CREATE TABLE longest (locale TEXT PRIMARY KEY, length INTEGER NOT NULL) WITHOUT ROWID;
  """

  @zones_schema """
  CREATE TABLE notice (text TEXT NOT NULL);
  CREATE TABLE zone (place INTEGER PRIMARY KEY, zone TEXT NOT NULL);
  """

  @notice "Contains information from OpenStreetMap, (c) OpenStreetMap contributors, by way of " <>
            "timezone-boundary-builder, which is made available here under the Open Database " <>
            "License (ODbL) 1.0: https://opendatacommons.org/licenses/odbl/1-0/"

  @impl Mix.Task
  def run(arguments) do
    {options, []} = OptionParser.parse!(arguments, strict: [force: :boolean])
    Mix.Task.run("compile")

    directory = Path.join(root(), "priv/places")
    files = Enum.map(["places.db", "zones.db"], &Path.join(directory, &1))

    if Keyword.get(options, :force, false) or stale?(files) do
      build(files)
    end

    :ok
  end

  defp root do
    Path.dirname(Mix.Project.project_file())
  end

  defp stale?(files) do
    sources = Enum.map(@sources ++ @code, &Path.join(root(), &1))
    Mix.Utils.stale?(sources, files)
  end

  defp build([places, zones]) do
    names = Files.read("names.tsv")
    cities = Files.read("cities.tsv")

    if Enum.empty?(cities) or Enum.empty?(names) do
      Mix.raise("There are no cities in data/places. Run mix almanac.download_places")
    end

    write(places, @places_schema, [
      {"INSERT INTO place VALUES (?, ?, ?, ?, ?, ?)", Enum.map(cities, &place/1)},
      {"INSERT OR IGNORE INTO name VALUES (?, ?, ?, ?)", Enum.map(names, &name/1)},
      {"INSERT INTO longest VALUES (?, ?)", longest(names)}
    ])

    write(zones, @zones_schema, [
      {"INSERT INTO notice VALUES (?)", [[@notice]]},
      {"INSERT INTO zone VALUES (?, ?)", Enum.map(Files.read("zones.tsv"), &zone/1)}
    ])

    Mix.shell().info(
      "Built #{Path.relative_to_cwd(places)} with #{length(cities)} cities and " <>
        "#{length(names)} names, and #{Path.relative_to_cwd(zones)}"
    )
  end

  defp place([id, latitude, longitude, population, territories, subdivision, _name]) do
    [
      number(id),
      String.to_float(latitude),
      String.to_float(longitude),
      optional(population, &String.to_integer/1),
      territories,
      optional(subdivision, & &1)
    ]
  end

  defp name([id, locale, name]) do
    [locale, Name.fold(name), number(id), name]
  end

  defp zone([id, zone]) do
    [number(id), zone]
  end

  # As `Almanac.Names` counts it: folding can make a name longer.
  defp longest(names) do
    names
    |> Enum.group_by(fn [_id, locale, _name] -> locale end, fn [_id, _locale, name] ->
      max(String.length(Name.normalize(name)), String.length(Name.fold(name)))
    end)
    |> Enum.map(fn {locale, lengths} -> [locale, Enum.max(lengths)] end)
  end

  defp number("Q" <> number) do
    String.to_integer(number)
  end

  defp optional("", _read) do
    nil
  end

  defp optional(value, read) do
    read.(value)
  end

  # Built beside the file and then moved over it, so that a build that fails
  # leaves the old one, and a reader never sees half of a new one.
  defp write(path, schema, inserts) do
    building = path <> ".new"
    File.mkdir_p!(Path.dirname(path))
    File.rm(building)

    {:ok, connection} = Sqlite3.open(building)
    :ok = Sqlite3.execute(connection, "PRAGMA journal_mode = OFF; PRAGMA synchronous = OFF;")
    :ok = Sqlite3.execute(connection, schema)
    :ok = Sqlite3.execute(connection, "BEGIN")
    Enum.each(inserts, fn {sql, rows} -> insert(connection, sql, rows) end)
    :ok = Sqlite3.execute(connection, "COMMIT")
    :ok = Sqlite3.execute(connection, "VACUUM")
    :ok = Sqlite3.close(connection)

    File.rename!(building, path)
  end

  defp insert(connection, sql, rows) do
    {:ok, statement} = Sqlite3.prepare(connection, sql)

    Enum.each(rows, fn row ->
      :ok = Sqlite3.bind(statement, row)
      :done = Sqlite3.step(connection, statement)
    end)

    :ok = Sqlite3.release(connection, statement)
  end
end
