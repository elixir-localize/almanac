defmodule Almanac.PlacesTest do
  use ExUnit.Case, async: true

  alias Almanac.{Name, Place, Places}
  alias Almanac.Places.Files

  doctest Almanac.Places
  doctest_file("guides/places.md")

  # What each must mean first, in several languages.
  @known [
    {"Osaka", :en, "Q35765", "Asia/Tokyo"},
    {"Barcelona", :en, "Q1492", "Europe/Madrid"},
    {"Bangalore", :en, "Q1355", "Asia/Kolkata"},
    {"Shenzhen", :en, "Q15174", "Asia/Shanghai"},
    {"Hamburg", :en, "Q1055", "Europe/Berlin"},
    {"Lyon", :en, "Q456", "Europe/Paris"},
    {"Geneva", :en, "Q71", "Europe/Zurich"},
    {"Manchester", :en, "Q18125", "Europe/London"},
    {"Edinburgh", :en, "Q23436", "Europe/London"},
    {"Cape Town", :en, "Q5465", "Africa/Johannesburg"},
    {"Philadelphia", :en, "Q1345", "America/New_York"},
    {"Atlanta", :en, "Q23556", "America/New_York"},
    {"Las Vegas", :en, "Q23768", "America/Los_Angeles"},
    {"San Diego", :en, "Q16552", "America/Los_Angeles"},
    {"Austin", :en, "Q16559", "America/Chicago"},
    {"Ottawa", :en, "Q1930", "America/Toronto"},
    {"München", :de, "Q1726", "Europe/Berlin"},
    {"Mailand", :de, "Q490", "Europe/Rome"},
    {"Pékin", :fr, "Q956", "Asia/Shanghai"},
    {"Londres", :es, "Q84", "Europe/London"},
    {"大阪", :ja, "Q35765", "Asia/Tokyo"},
    {"パリ", :ja, "Q90", "Europe/Paris"},
    {"Dhanbad", :en, "Q244159", "Asia/Kolkata"},
    {"Shibuya", :en, "Q193638", "Asia/Tokyo"},
    {"Nice", :en, "Q33959", "Europe/Paris"},
    {"Reykjavik", :en, "Q1764", "Atlantic/Reykjavik"}
  ]

  test "a city is found in the reader's language, with its time zone" do
    for {name, locale, id, zone} <- @known do
      assert {^name, {:ok, [%Place{kind: :city, id: ^id, zone: ^zone} | _others]}} =
               {name, Places.resolve(name, locale)}
    end
  end

  test "a city has its coordinates, population, country and state" do
    {:ok, [munich | _others]} = Places.resolve("München", :de)
    {longitude, latitude} = munich.coordinates

    assert_in_delta longitude, 11.58, 0.1
    assert_in_delta latitude, 48.14, 0.1
    assert munich.population > 1_000_000
    assert munich.territories == [:DE]
    assert munich.subdivision == :deby
  end

  test "cities that share a name are all there, and their states tell them apart" do
    {:ok, places} = Places.resolve("Kansas City")
    assert places |> Enum.map(& &1.subdivision) |> Enum.sort() == [:usks, :usmo]
  end

  test "a country is before a city, and a city before a state" do
    assert {:ok, [%{id: :GE}, %{id: :usga}]} = Places.resolve("Georgia")
    {:ok, places} = Places.resolve("New York")
    assert [%{kind: :city, id: "Q60"} | _others] = places
    assert %{kind: :subdivision, id: :usny} = List.last(places)
  end

  test "a name is found without its accents" do
    assert {:ok, [%{id: "Q72"} | _others]} = Places.resolve("ZURICH", :de)
    assert {:ok, [%{id: "Q174"} | _others]} = Places.resolve("Sao Paulo", :en)
  end

  test "a city is found without the word that says it is one" do
    assert {:ok, [%{id: "Q34600"} | _others]} = Places.resolve("京都", :ja)

    # Of languages the tests have no locale for.
    names = MapSet.new(Files.read("names.tsv"))
    assert ["Q8684", "ko", "서울"] in names
    assert ["Q956", "zh", "北京"] in names
  end

  test "every city has a country" do
    countries = MapSet.new(Localize.Territory.individual_territories(), &Atom.to_string/1)

    for [_id, _latitude, _longitude, _population, territories, _state, name] <-
          Files.read("cities.tsv") do
      codes = String.split(territories)
      assert match?([_ | _], codes), "#{name} has no country"
      assert Enum.all?(codes, &(&1 in countries)), "#{name} is in #{territories}"
    end
  end

  test "a city has the country CLDR gives it" do
    for {name, territory} <- [{"Amsterdam", :NL}, {"Hong Kong", :HK}, {"Taipei", :TW}] do
      {:ok, places} = Places.resolve(name)
      assert %{territories: [^territory]} = Enum.find(places, &(&1.kind == :city))
    end
  end

  test "what the rule for cities gets wrong is put right" do
    for name <- ["East Berlin", "Konak", "Çankaya", "Kadıköy"] do
      {:ok, places} = Places.resolve(name)
      assert {name, Enum.filter(places, &(&1.kind == :city))} == {name, []}
    end

    {:ok, [veracruz | _others]} = Places.resolve("Veracruz")
    assert veracruz.population < 1_000_000
  end

  test "a town with a population that is far too high is left out" do
    {:ok, places} = Places.resolve("Palermo", :it)
    assert [%{id: "Q2656", territories: [:IT]}] = Enum.filter(places, &(&1.kind == :city))

    assert Places.resolve("Parachinar") == {:ok, []}
    assert Places.resolve("Niani") == {:ok, []}
  end

  test "anything that is not a place is answered and never raises" do
    for name <- [
          "",
          " ",
          "breakfast",
          nil,
          7,
          <<255, 254>>,
          "'; DROP TABLE name",
          String.duplicate("a", 5000)
        ],
        locale <- [:de, "not a locale", nil] do
      assert Places.resolve(name, locale) == {:ok, []}
    end
  end

  test "the longest name bounds every name" do
    {:ok, longest} = Places.maximum_length(:de)
    assert longest >= String.length("Villingen-Schwenningen")
  end

  # The file is built with the folding of its time, and a lookup uses today's.
  test "every name is kept as it is folded now" do
    path = Application.app_dir(:almanac, "priv/places/places.db")
    {:ok, connection} = Exqlite.Sqlite3.open(path, mode: :readonly)
    {:ok, statement} = Exqlite.Sqlite3.prepare(connection, "SELECT folded, name FROM name")
    {:ok, rows} = Exqlite.Sqlite3.fetch_all(connection, statement)
    :ok = Exqlite.Sqlite3.close(connection)

    assert length(rows) > 100_000
    assert for([folded, name] <- rows, Name.fold(name) != folded, do: name) == []
  end

  # A caller finds the coordinates of the city `Almanac.Zones` means by its zone. A name
  # that also means a country, as Mexico does, is the country's there.
  test "a city Almanac.Zones knows has the same zone here" do
    apart =
      for locale <- [:en, :de, :fr, :es, :ja],
          {{:exact, name}, zone} <- Almanac.Zones.rows(locale),
          {:ok, places} = Places.resolve(name, locale),
          not Enum.any?(places, &(&1.kind == :territory)),
          [_ | _] = cities <- [Enum.filter(places, &(&1.kind == :city))],
          zone not in Enum.map(cities, & &1.zone) do
        {locale, name, zone, Enum.map(cities, & &1.zone)}
      end

    assert apart == []
  end

  # Wikidata has Kemerovo in Novosibirsk's province until 1943. It says only where
  # Seville once was, which is still the province it is in.
  test "a city is in the state it is in now" do
    states = Map.new(Files.read("cities.tsv"), &{hd(&1), Enum.at(&1, 5)})

    for {id, state} <- [
          {"Q6066", "rukem"},
          {"Q5196", "ruce"},
          {"Q156752", "ua59"},
          {"Q8717", "esse"},
          {"Q38380", "fr49"}
        ] do
      assert {id, states[id]} == {id, state}
    end
  end

  test "the north of Vietnam has the zone of the rest of it" do
    zones = Map.new(Files.read("zones.tsv"), &List.to_tuple/1)

    cities =
      for [id, _latitude, _longitude, _population, "VN", _state, _name] <-
            Files.read("cities.tsv") do
        zones[id]
      end

    assert Enum.uniq(cities) == ["Asia/Ho_Chi_Minh"]
  end

  test "every city has a time zone Almanac knows, and a name in English" do
    zones = Map.new(Files.read("zones.tsv"), &List.to_tuple/1)

    for [id, _latitude, _longitude, _population, _territories, _state, name] <-
          Files.read("cities.tsv") do
      assert is_map_key(zones, id), "#{name} (#{id}) has no time zone"
    end

    for zone <- Enum.uniq(Map.values(zones)) do
      assert match?({:ok, _now}, DateTime.now(zone)), "#{zone} is not a time zone"
    end
  end
end
