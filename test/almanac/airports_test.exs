defmodule Almanac.AirportsTest do
  use ExUnit.Case, async: true

  alias Almanac.{Airports, Places, Zones}
  alias Almanac.Places.{Files, Selection}

  doctest Almanac.Airports

  # No city these serve is further from its airport, in kilometres.
  @far 80

  test "every code is an airport in Almanac.Places, with the zone Almanac.Zones gives it" do
    codes = Airports.zones()
    assert map_size(codes) == 28

    for {code, zone} <- codes do
      assert {:ok, places} = Places.resolve(code)
      assert %{kind: :airport, zone: ^zone} = List.last(places)
      assert Zones.resolve(code) == {:ok, zone}
    end
  end

  test "a code is read in any case and any locale" do
    for code <- ["LHR", "lhr", " Lhr "], locale <- [:en, :ja] do
      assert {:ok, [%{id: "LHR", territories: [:GB]}]} = Places.resolve(code, locale)
    end
  end

  # The coordinates, countries and zones are written by hand, so each airport is
  # checked against the largest city of its country near it. Shenzhen is nearer
  # to Hong Kong's airport than 80 kilometres.
  test "every airport is near a large city of its country and its zone" do
    zones = Map.new(Files.read("zones.tsv"), &List.to_tuple/1)

    cities =
      for [id, latitude, longitude, population, territories, _state, _name] <-
            Files.read("cities.tsv"),
          population != "" do
        point = {String.to_float(latitude), String.to_float(longitude)}
        {String.to_integer(population), point, territories, zones[id]}
      end

    for code <- Map.keys(Airports.zones()) do
      [%{coordinates: {longitude, latitude}, territories: [territory]} = airport] =
        Airports.find(code)

      {population, _point, _territories, zone} =
        cities
        |> Enum.filter(fn {_population, point, territories, _zone} ->
          territories == Atom.to_string(territory) and
            Selection.distance(point, {latitude, longitude}) < @far
        end)
        |> Enum.max()

      assert population > 400_000, code
      assert {code, zone} == {code, airport.zone}
    end
  end

  test "what is not a code is no airport" do
    for name <- ["", "zzz", "lhrr", <<255>>] do
      assert Airports.find(name) == []
    end
  end
end
