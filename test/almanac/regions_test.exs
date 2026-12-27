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
      for {_above, states} <- Localize.SupplementalData.territory_subdivisions(),
          state <- states,
          Regions.territory(state) not in countries do
        state
      end

    assert wrong == []
    assert Regions.territory(:mk85) == :MK
    assert [%{id: :gbkhl, territories: [:GB]}] = Regions.find("Kingston upon Hull", :en)
  end

  test "a country with several zones has none" do
    assert [%{id: :US, zone: nil}] = Regions.find("United States", :en)
  end

  test "the parts of a country that keep another zone have none" do
    assert Regions.zone(:esct) == {:ok, "Europe/Madrid"}
    assert Regions.zone(:escn) == :error
    assert Regions.zone(:gbsct) == {:ok, "Europe/London"}
    assert Regions.zone(:nowhere) == :error
  end

  test "a place that is a country and a part of one is here once" do
    assert [%{id: :PR, kind: :territory}] = Regions.find("Puerto Rico", :en)
    assert [%{id: :TW, kind: :territory}] = Regions.find("Taiwan", :en)
    assert [%{id: :HK, zone: "Asia/Hong_Kong"}] = Regions.find("Hong Kong", :en)
    assert [%{id: :MO}] = Regions.find("Macau", :en)
  end

  # The zones of states are written by hand, so they are checked against those of
  # every city that is in one. The clocks are compared and not the names: CLDR has
  # one zone for Vietnam, and the boundaries put its north in Bangkok's. Eucla
  # keeps a time of its own that Western Australia does not recognize.
  test "every city of a state that has a zone keeps its time" do
    zones = Map.new(Files.read("zones.tsv"), &List.to_tuple/1)

    wrong =
      for [id, _latitude, _longitude, _population, _territories, state, name] <-
            Files.read("cities.tsv"),
          {:ok, code} <- [Regions.code(state)],
          {:ok, zone} <- [Regions.zone(code)],
          name != "Eucla",
          zones[id] != zone,
          clock(zones[id]) != clock(zone) do
        {name, state, zone, zones[id]}
      end

    assert wrong == []
  end

  defp clock(zone) do
    for month <- 1..12 do
      {:ok, utc} = DateTime.new(Date.new!(2026, month, 15), ~T[12:00:00])
      utc |> DateTime.shift_zone!(zone) |> DateTime.to_naive()
    end
  end
end
