defmodule Mix.Tasks.Almanac.DownloadPlaces do
  @shortdoc "Downloads the cities of Almanac.Places from Wikidata"

  @moduledoc """
  Downloads the world's larger cities from Wikidata into the text files
  `mix almanac.build_places` builds from.

      mix almanac.download_places
      mix almanac.download_places --time-zones ../../tz_world/priv

  It takes some minutes. Which entries are cities is decided by
  `Almanac.Places.Selection`, from the classes in `data/places/classes.tsv`,
  and what that gets wrong is put right by `data/places/corrections.tsv`.
  Capitals and the cities IANA names a time zone for are taken whatever their
  population.

  It writes:

  * `data/places/cities.tsv`, where each city is.

  * `data/places/names.tsv`, what each is called in the languages CLDR has.

  * `data/places/zones.tsv`, the time zone of each.

  * `priv/places/zone_names.tsv`, the names of the few cities `Almanac.Zones` has.

  Anyone can edit Wikidata, so it lists what has changed since the last time:
  read that, and the difference in the files, before committing them.

  ## Options

  * `--time-zones` is the directory with the data of `tz_world`, which `mix
    tz_world.update` installs. The default is where that puts it.

  """

  use Mix.Task

  alias Almanac.Places.{Files, Languages, Selection, Wikidata}
  alias Almanac.Regions

  # TzWorld is a dependency of the `:dev` environment alone.
  @compile {:no_warn_undefined, [TzWorld, TzWorld.Backend.SpatialIndex]}

  @minimum_population 100_000

  # Queried a band at a time, because all of it at once is too much for one answer.
  @bands [100_000, 120_000, 150_000, 200_000, 300_000, 500_000, 1_000_000, 100_000_000_000]

  @big_city "Q1549591"
  @sovereign_state "Q3624078"

  # How far a city may be from where IANA puts it, in kilometres.
  @near_enough 40

  # An area with a code is a state or province. Few cities are further below one.
  @levels 6

  # Where a place is now. Wikidata also has where it once was, with the date that
  # ended: Kemerovo was in the province of Novosibirsk until 1943.
  @located_in "SELECT DISTINCT ?c ?v { VALUES ?c { %ids% } ?c p:P131 ?s . " <>
                "?s a wikibase:BestRank; ps:P131 ?v " <>
                "FILTER NOT EXISTS { ?s pq:P582 ?end } }"

  # For a city whose present place leads to no state, as Seville's does not.
  @ever_located_in "SELECT DISTINCT ?c ?v { VALUES ?c { %ids% } ?c wdt:P131 ?v }"

  # A move or a change this large is worth a look, in kilometres and as a ratio.
  @moved 20
  @grown 1.5

  @impl Mix.Task
  def run(arguments) do
    {options, []} = OptionParser.parse!(arguments, strict: [time_zones: :string])
    Mix.Task.run("app.start")
    start_time_zones(options)

    corrections = corrections()
    classes = classes()
    info("Asking which entries have #{@minimum_population} people or more")
    always = always(corrections, classes)

    entries =
      candidates()
      |> Enum.concat(always)
      |> Enum.uniq()
      |> Kernel.--(corrected(corrections, "exclude"))
      |> facts(corrections)

    info("#{length(entries)} entries. Asking for the names of those that may be cities")
    cities = cities(entries, always, corrections, classes)

    info("#{length(cities)} cities. Asking which state each is in")
    write(cities, subdivisions(cities))
  end

  # ── Which entries ────────────────────────────────────────────────────

  defp classes do
    rows = Files.read("classes.tsv")

    below =
      for [_kind, "below", id | _name] <- rows, into: %{} do
        answers = Wikidata.all(["SELECT ?k { ?k wdt:P279* wd:#{id} }"])
        {id, Enum.map(answers, & &1["k"])}
      end

    Selection.classes(rows, below)
  end

  defp candidates do
    bands =
      for {from, to} <- Enum.zip(@bands, Enum.drop(@bands, 1)) do
        "SELECT DISTINCT ?c { ?c wdt:P1082 ?p . hint:Prior hint:rangeSafe true . " <>
          "FILTER(?p >= #{decimal(from)} && ?p < #{decimal(to)}) }"
      end

    # A "big city" has 100,000 people by definition, so one is taken at its word.
    uncounted =
      "SELECT ?c { ?c wdt:P31 wd:#{@big_city} FILTER NOT EXISTS { ?c wdt:P1082 ?p } }"

    [uncounted | bands]
    |> Wikidata.all()
    |> ids()
  end

  # The service looks a range up in its index only when told that every value is of
  # one type, and then finds nothing if the limits are of another.
  defp decimal(number) do
    ~s("#{number}"^^xsd:decimal)
  end

  # Those taken whatever the rule says of them.
  defp always(corrections, classes) do
    capitals =
      Wikidata.all([
        "SELECT DISTINCT ?c { ?s wdt:P31 wd:#{@sovereign_state}; wdt:P36 ?c " <>
          "FILTER NOT EXISTS { ?s wdt:P576 ?end } }"
      ])

    capitals
    |> ids()
    |> Enum.concat(zone_cities(classes))
    |> Enum.concat(corrected(corrections, "add"))
    |> Enum.concat(Map.keys(Almanac.Zones.cities()))
    |> Enum.uniq()
    |> Kernel.--(corrected(corrections, "exclude"))
  end

  # IANA gives a name and a point. The city is the best known settlement of that
  # name near the point.
  defp zone_cities(classes) do
    points =
      for zone <- Almanac.Cities.zones(), into: %{} do
        {:ok, name} = Localize.DateTime.Timezone.exemplar_city(zone, :en)
        {:ok, {longitude, latitude}} = Almanac.Cities.coordinates(zone)
        {name, {latitude, longitude}}
      end

    found =
      points
      |> Map.keys()
      |> Enum.chunk_every(60)
      |> Enum.map(&named_query/1)
      |> Wikidata.all()
      |> Enum.group_by(fn %{"l" => {name, _language}} -> name end)

    missing = Map.keys(points) -- Map.keys(found)
    info("IANA's cities with no entry of that name: #{Enum.join(missing, ", ")}")

    for {name, answers} <- found,
        id = best_known(answers, Map.fetch!(points, name), classes),
        not is_nil(id) do
      id
    end
  end

  defp named_query(names) do
    names = Enum.map_join(names, " ", &(JSON.encode!(&1) <> "@en"))

    "SELECT ?c ?l ?p ?k ?s { VALUES ?l { #{names} } ?c rdfs:label ?l; wdt:P625 ?p; " <>
      "wdt:P31 ?k; wikibase:sitelinks ?s FILTER(?s >= 3) }"
  end

  defp best_known(answers, point, classes) do
    settlements = Enum.reduce([:settlement, :bare], classes.city, &MapSet.union(classes[&1], &2))

    answers
    |> Enum.filter(fn answer ->
      MapSet.member?(settlements, answer["k"]) and
        Selection.distance(point(answer["p"]), point) < @near_enough
    end)
    |> Enum.max_by(&String.to_integer(&1["s"]), fn -> %{} end)
    |> Map.get("c")
  end

  # ── What is known of them ────────────────────────────────────────────

  defp facts(ids, corrections) do
    about = fn select, where ->
      Wikidata.about(ids, 900, "SELECT DISTINCT ?c #{select} { VALUES ?c { %ids% } #{where} }")
    end

    classes = grouped(about.("?v", "?c wdt:P31 ?v"))
    points = grouped(about.("?v", "?c wdt:P625 ?v"))
    populations = grouped(about.("?v", "?c wdt:P1082 ?v"))
    territories = grouped(about.("?v", "?c wdt:P17/wdt:P297 ?v"))
    abolished = grouped(about.("?v", "?c wdt:P576 ?v"))

    for id <- ids, coordinates = coordinates(id, points, corrections), not is_nil(coordinates) do
      %{
        id: id,
        classes: Map.get(classes, id, []),
        coordinates: coordinates,
        population: population(id, populations, corrections),
        territories: territories(id, territories, corrections),
        abolished: Map.has_key?(abolished, id)
      }
    end
  end

  defp coordinates(id, points, corrections) do
    case {correction(corrections, "coordinates", id), Map.get(points, id, [])} do
      {[value], _points} -> corrected_point(value)
      {[], [point | _others]} -> point(point)
      {[], []} -> nil
    end
  end

  defp corrected_point(value) do
    [latitude, longitude] = String.split(value)
    {number(latitude), number(longitude)}
  end

  defp population(id, populations, corrections) do
    case correction(corrections, "population", id) do
      [""] -> nil
      [value] -> String.to_integer(value)
      [] -> populations |> Map.get(id, []) |> Enum.map(&count/1) |> Enum.max(fn -> nil end)
    end
  end

  defp count(value) do
    value
    |> number()
    |> round()
  end

  defp territories(id, territories, corrections) do
    case correction(corrections, "territories", id) do
      [value] -> String.split(value)
      [] -> territories |> Map.get(id, []) |> known_territories()
    end
  end

  # Wikidata has codes for countries that are gone, such as `SU`.
  defp known_territories(codes) do
    known = MapSet.new(Localize.Territory.individual_territories(), &Atom.to_string/1)

    codes
    |> Enum.filter(&MapSet.member?(known, &1))
    |> Enum.sort()
  end

  # ── Which of them are cities, and their names ────────────────────────

  defp cities(entries, always, corrections, classes) do
    always = MapSet.new(always)

    # A bare settlement is a city if enough languages name it, which is not known
    # until its names are, so all of them pass the first time.
    possible = Enum.filter(entries, &city?(Map.put(&1, :languages, 1000), always, classes))
    names = names(Enum.map(possible, & &1.id))

    {cities, merged} =
      possible
      |> Enum.map(&named(&1, Map.get(names, &1.id, %{})))
      |> Enum.filter(&(city?(&1, always, classes) and not is_nil(&1.english)))
      |> Selection.merge(corrected(corrections, "distinct"))

    info("#{length(merged)} second entries for a city were merged into the first")
    Enum.sort_by(cities, &number_of/1)
  end

  defp city?(entry, always, classes) do
    MapSet.member?(always, entry.id) or
      match?({:city, _reason}, Selection.decide(entry, classes))
  end

  defp named(entry, names) do
    english = Map.get(names, "en", Map.get(names, "mul"))
    Map.merge(entry, %{names: names, languages: map_size(names), english: english})
  end

  defp names(ids) do
    known = Languages.known()

    ids
    |> Wikidata.about(250, "SELECT ?c ?v { VALUES ?c { %ids% } ?c rdfs:label ?v }")
    |> grouped()
    |> Map.new(fn {id, names} -> {id, Languages.by_locale(names, known)} end)
  end

  # ── The state each is in ─────────────────────────────────────────────

  defp subdivisions(cities) do
    ids = Enum.map(cities, & &1.id)
    now = states(ids, @located_in)
    unknown = Enum.filter(ids, &is_nil(Map.fetch!(now, &1)))

    Map.merge(now, states(unknown, @ever_located_in))
  end

  defp states(ids, located_in) do
    {above, codes} = climb(ids, MapSet.new(ids), {%{}, %{}}, located_in, @levels)
    Map.new(ids, fn id -> {id, nearest([id], above, codes, @levels)} end)
  end

  defp climb([], _seen, found, _located_in, _levels) do
    found
  end

  defp climb(_ids, _seen, found, _located_in, 0) do
    found
  end

  defp climb(ids, seen, {above, codes}, located_in, levels) do
    new_codes =
      ids
      |> Wikidata.about(900, "SELECT DISTINCT ?c ?v { VALUES ?c { %ids% } ?c wdt:P300 ?v }")
      |> grouped()

    # Nothing above an area with a code is asked for.
    new_above =
      (ids -- Map.keys(new_codes))
      |> Wikidata.about(900, located_in)
      |> grouped()

    next =
      new_above
      |> Map.values()
      |> List.flatten()
      |> Enum.uniq()
      |> Enum.reject(&MapSet.member?(seen, &1))

    seen = MapSet.union(seen, MapSet.new(next))
    found = {Map.merge(above, new_above), Map.merge(codes, new_codes)}
    climb(next, seen, found, located_in, levels - 1)
  end

  # The nearest code CLDR has, when there is only one.
  defp nearest([], _above, _codes, _levels) do
    nil
  end

  defp nearest(_ids, _above, _codes, 0) do
    nil
  end

  defp nearest(ids, above, codes, levels) do
    found =
      ids
      |> Enum.flat_map(&Map.get(codes, &1, []))
      |> Enum.map(&(&1 |> String.replace("-", "") |> String.downcase()))
      |> Enum.uniq()

    case found do
      [] -> ids |> Enum.flat_map(&Map.get(above, &1, [])) |> nearest(above, codes, levels - 1)
      [code] -> known_subdivision(code)
      _several -> nil
    end
  end

  # The whole of the United Kingdom has a code as if it were a state, which
  # Wikidata has for Gibraltar and the Falkland Islands.
  defp known_subdivision("gbukm") do
    nil
  end

  defp known_subdivision(code) do
    if match?({:ok, _name}, Localize.Territory.Subdivision.display_name(code, locale: :en)) do
      code
    end
  end

  # ── Time zones ───────────────────────────────────────────────────────

  defp start_time_zones(options) do
    directory = Keyword.get(options, :time_zones)

    if not Code.ensure_loaded?(TzWorld) do
      Mix.raise("tz_world is a dependency of the :dev environment. Run the task there")
    end

    if not is_nil(directory) do
      Application.put_env(:tz_world, :data_dir, Path.expand(directory))
    end

    {:ok, _started} = Application.ensure_all_started(:tz_world)

    case TzWorld.Backend.SpatialIndex.start_link() do
      {:ok, _pid} -> :ok
      {:error, {:already_started, _pid}} -> :ok
    end

    if not match?({:ok, _version}, TzWorld.version()) do
      Mix.raise("tz_world has no data. Run mix tz_world.update, or give --time-zones")
    end
  end

  defp zone({%{coordinates: {latitude, longitude}, id: id, english: english}, territories}) do
    case TzWorld.timezone_at({longitude, latitude}, TzWorld.Backend.SpatialIndex) do
      {:ok, zone} ->
        [[id, listed_zone(zone, territories)]]

      {:error, _reason} ->
        info("No time zone at #{english} (#{id})")
        []
    end
  end

  # The boundaries put the north of Vietnam in Bangkok's zone, whose clock it kept
  # until 1975. The two have agreed since, and IANA's `zone.tab`, CLDR and so
  # `Almanac.Zones` have the one zone for the whole country.
  defp listed_zone("Asia/Bangkok", "VN") do
    "Asia/Ho_Chi_Minh"
  end

  defp listed_zone(zone, _territories) do
    zone
  end

  # ── Writing ──────────────────────────────────────────────────────────

  defp write(cities, subdivisions) do
    before = Files.read("cities.tsv")
    rows = Enum.map(cities, &city_row(&1, Map.fetch!(subdivisions, &1.id)))
    with_territories = Enum.zip(cities, Enum.map(rows, &Enum.at(&1, 4)))
    aliases = Enum.group_by(Files.read("aliases.tsv"), &hd/1)

    Files.write("cities.tsv", cities_heading(), rows)
    Files.write("names.tsv", names_heading(), Enum.flat_map(cities, &name_rows(&1, aliases)))
    Files.write("zones.tsv", zones_heading(), Enum.flat_map(with_territories, &zone/1))
    write_zone_names(cities, aliases)
    report(before, rows)
  end

  defp city_row(city, subdivision) do
    {latitude, longitude} = city.coordinates

    [
      city.id,
      Float.round(latitude, 4),
      Float.round(longitude, 4),
      city.population,
      city.territories |> country(subdivision) |> Enum.join(" "),
      subdivision,
      city.english
    ]
  end

  # Wikidata has Amsterdam in the Kingdom of the Netherlands, which has no code,
  # and Hong Kong in China. The state says which country of CLDR's it is.
  defp country(territories, nil) do
    territories
  end

  defp country(territories, subdivision) do
    {:ok, state} = Regions.code(subdivision)
    country = Atom.to_string(Regions.territory(state))
    written = subdivision |> String.slice(0, 2) |> String.upcase()

    cond do
      Enum.empty?(territories) -> [country]
      territories == [written] -> [country]
      true -> territories
    end
  end

  defp name_rows(city, aliases) do
    names = Languages.without_repeats(city.names)
    also = for [_id, locale, name] <- Map.get(aliases, city.id, []), do: {locale, name}

    short =
      for {locale, name} <- names, short <- Languages.shorter(name, locale, city.territories) do
        {locale, short}
      end

    for {locale, name} <- Enum.sort(Enum.uniq(Map.to_list(names) ++ also ++ short)) do
      [city.id, locale, name]
    end
  end

  defp write_zone_names(cities, aliases) do
    few = Almanac.Zones.cities()

    rows =
      cities
      |> Enum.filter(&Map.has_key?(few, &1.id))
      |> Enum.flat_map(&name_rows(&1, aliases))

    path = Path.join([Path.dirname(Mix.Project.project_file()), "priv/places/zone_names.tsv"])
    Files.write_to(path, zone_names_heading(), rows)
  end

  defp cities_heading do
    """
    Cities, from Wikidata, whose data is in the public domain under CC0.
    Written by `mix almanac.download_places`, and not by hand.

    id\tlatitude\tlongitude\tpopulation\tterritories\tsubdivision\tname in English
    """
  end

  defp names_heading do
    """
    The names of the cities by CLDR locale, from Wikidata, under CC0, with those
    of aliases.tsv. A name that is the same as the one in a locale this one falls
    back to is left out. Written by `mix almanac.download_places`, and not by hand.

    id\tlocale\tname
    """
  end

  defp zones_heading do
    """
    The time zone of each city, worked out from the boundaries of
    https://github.com/evansiroky/timezone-boundary-builder, which are made from
    OpenStreetMap: (c) OpenStreetMap contributors. This file is made available
    under the Open Database License 1.0: https://opendatacommons.org/licenses/odbl/1-0/
    The north of Vietnam has Asia/Ho_Chi_Minh and not the Asia/Bangkok of the
    boundaries, since IANA lists the one zone for the country.
    Written by `mix almanac.download_places`, and not by hand.

    id\ttime zone
    """
  end

  defp zone_names_heading do
    """
    The names of the cities `Almanac.Zones` has, from Wikidata, under CC0. A name
    that is the same as the one in a locale this one falls back to is left out.
    Written by `mix almanac.download_places`, and not by hand.

    id\tlocale\tname
    """
  end

  # ── What changed ─────────────────────────────────────────────────────

  defp report(before, now) do
    old = Map.new(before, &{hd(&1), &1})
    new = Map.new(now, fn row -> {hd(row), Enum.map(row, fn value -> to_string(value) end)} end)

    listed("added", Map.drop(new, Map.keys(old)))
    listed("removed", Map.drop(old, Map.keys(new)))

    for {id, row} <- new, was = Map.get(old, id), not is_nil(was) do
      changed(was, row)
    end

    info("#{map_size(new)} cities, where there were #{map_size(old)}. Read the difference")
  end

  # Before there are any files, all of them are new.
  defp listed(what, rows) when map_size(rows) > 1000 do
    info("#{map_size(rows)} #{what}")
  end

  defp listed(what, rows) do
    for {id, row} <- rows do
      info("  #{what}: #{List.last(row)} (#{id})")
    end
  end

  defp changed(was, now) do
    {[id, latitude, longitude, population | _more], name} = {now, List.last(now)}
    [_id, old_latitude, old_longitude, old_population | _rest] = was

    moved =
      Selection.distance(
        {number(old_latitude), number(old_longitude)},
        {number(latitude), number(longitude)}
      )

    if moved > @moved do
      info("  moved #{round(moved)} km: #{name} (#{id})")
    end

    if much_changed?(old_population, population) do
      info("  population #{old_population} is now #{population}: #{name} (#{id})")
    end

    if List.last(was) != name do
      info("  renamed: #{List.last(was)} is now #{name} (#{id})")
    end
  end

  defp much_changed?(same, same) do
    false
  end

  defp much_changed?(old, new) when old == "" or new == "" do
    true
  end

  defp much_changed?(old, new) do
    ratio = String.to_integer(new) / max(String.to_integer(old), 1)
    ratio > @grown or ratio < 1 / @grown
  end

  # ── Small things ─────────────────────────────────────────────────────

  defp corrections do
    Enum.map(Files.read("corrections.tsv"), fn [action, id, _name, _reason, value] ->
      {action, id, value}
    end)
  end

  defp corrected(corrections, action) do
    for {^action, id, _value} <- corrections do
      id
    end
  end

  defp correction(corrections, action, id) do
    for {^action, ^id, value} <- corrections do
      value
    end
  end

  defp ids(rows) do
    rows
    |> Enum.map(& &1["c"])
    |> Enum.uniq()
  end

  # "There is one, and nobody knows what" is a value too, and is an address.
  defp grouped(rows) do
    rows
    |> Enum.reject(&match?(%{"v" => "http" <> _unknown}, &1))
    |> Enum.group_by(& &1["c"], & &1["v"])
  end

  # `Point(13.4 52.5)` is a longitude and then a latitude.
  defp point("Point(" <> rest) do
    [longitude, latitude] =
      rest
      |> String.trim_trailing(")")
      |> String.split()

    {number(latitude), number(longitude)}
  end

  # A globe other than the Earth is written before the point.
  defp point(_elsewhere) do
    nil
  end

  defp number(text) do
    {number, ""} = Float.parse(text)
    number
  end

  defp number_of(%{id: "Q" <> number}) do
    String.to_integer(number)
  end

  defp info(text) do
    Mix.shell().info(text)
  end
end
