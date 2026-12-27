defmodule Almanac.RegionsTest do
  use ExUnit.Case, async: true

  alias Almanac.Places.Files
  alias Almanac.Regions

  doctest Almanac.Regions

  test "a country and a state are found in the reader's language and in English" do
    assert [%{id: :AT, kind: :territory, zone: "Europe/Vienna"}] = Regions.find("Österreich", :de)
    assert [%{id: :AT}] = Regions.find("austria", :de)
    assert [%{id: :usca, territories: [:US]}] = Regions.find("Kalifornien", :de)
  end

  test "every state is in a country, however far below it" do
    countries = Localize.Territory.individual_territories()

    wrong =
      for {{:folded, _name}, places} <- Regions.rows(:en),
          %{territories: [country]} = place <- places,
          country not in countries do
        place
      end

    assert wrong == []
    assert Regions.territory(:mk85) == :MK
    assert [%{id: :gbkhl, territories: [:GB]}] = Regions.find("Kingston upon Hull", :en)
  end

  test "a country with several zones has none" do
    assert [%{id: :US, zone: nil}] = Regions.find("United States", :en)
  end

  test "the parts of a country that keep another zone have that one" do
    assert Regions.zone(:esct) == {:ok, "Europe/Madrid"}
    assert Regions.zone(:escn) == {:ok, "Atlantic/Canary"}
    assert Regions.zone(:gbsct) == {:ok, "Europe/London"}
    assert Regions.zone(:nowhere) == :error
  end

  test "a state of a country with several zones has its own" do
    for {state, zone} <- [
          rumow: "Europe/Moscow",
          rupri: "Asia/Vladivostok",
          idki: "Asia/Makassar",
          mxson: "America/Hermosillo",
          mxjal: "America/Mexico_City",
          idjw: "Asia/Jakarta",
          idba: "Asia/Makassar",
          kz27: "Asia/Oral",
          kz71: "Asia/Almaty",
          my13: "Asia/Kuching"
        ] do
      assert {state, Regions.zone(state)} == {state, {:ok, zone}}
    end
  end

  test "a state that keeps two times has no zone" do
    for state <- [:ustx, :usaz, :cabc, :rusa, :mxchh, :bram, :idka, :aunsw, :clvs] do
      assert {state, Regions.zone(state)} == {state, :error}
    end
  end

  test "all but a few states have a zone, and it is one IANA has" do
    known = Almanac.Cities.zones()

    states =
      for {{:folded, _name}, places} <- Regions.rows(:en),
          %{kind: :subdivision} = place <- places,
          uniq: true do
        place
      end

    {without, with_zone} = Enum.split_with(states, &is_nil(&1.zone))

    assert length(without) < 60
    assert Enum.reject(with_zone, &(&1.zone in known)) == []
  end

  test "a country has its short and its other names" do
    for {name, locale, territory} <- [
          {"UK", :en, :GB},
          {"uk", :de, :GB},
          {"U.K.", :en, :GB},
          {"US", :en, :US},
          {"USA", :en, :US},
          {"U.S.", :en, :US},
          {"USA", :ja, :US},
          {"EE. UU.", :es, :US},
          {"英国", :ja, :GB},
          {"Turkey", :en, :TR},
          {"Ivory Coast", :en, :CI},
          {"Elfenbeinküste", :de, :CI}
        ] do
      assert {^name, [%{kind: :territory, id: ^territory}]} = {name, Regions.find(name, locale)}
    end
  end

  # A short name that two countries shared would answer with both.
  test "a name of a country means that country alone" do
    shared =
      for locale <- [:en, :de, :fr, :es, :ja],
          {{:folded, name}, places} <- Regions.rows(locale),
          [_, _ | _] = countries <- [Enum.filter(places, &(&1.kind == :territory))] do
        {locale, name, Enum.map(countries, & &1.id)}
      end

    assert shared == []
  end

  test "a place that is a country and a part of one is here once" do
    assert [%{id: :PR, kind: :territory}] = Regions.find("Puerto Rico", :en)
    assert [%{id: :TW, kind: :territory}] = Regions.find("Taiwan", :en)
    assert [%{id: :HK, zone: "Asia/Hong_Kong"}] = Regions.find("Hong Kong", :en)
    assert [%{id: :MO}] = Regions.find("Macau", :en)
  end

  # The zones of states are written by hand, so they are checked against those of
  # every city that is in one. The clocks are compared and not the names, since
  # a state can have two zones that agree. Eucla keeps a time of its own that Western Australia does not recognize.
  test "every city of a state that has a zone keeps its time" do
    zones = Map.new(Files.read("zones.tsv"), &List.to_tuple/1)

    states =
      for {{:folded, _name}, places} <- Regions.rows(:en),
          %{kind: :subdivision, zone: zone} = place when not is_nil(zone) <- places,
          into: %{} do
        {Atom.to_string(place.id), zone}
      end

    wrong =
      for [id, _latitude, _longitude, _population, _territories, state, name] <-
            Files.read("cities.tsv"),
          zone = Map.get(states, state),
          name != "Eucla",
          zones[id] != zone,
          clock(zones[id]) != clock(zone) do
        {name, state, zone, zones[id]}
      end

    assert wrong == []
  end

  defp clock(zone) do
    for month <- 1..12 do
      {:ok, utc} = DateTime.new(Date.new!(2027, month, 15), ~T[12:00:00])
      utc |> DateTime.shift_zone!(zone) |> DateTime.to_naive()
    end
  end
end
