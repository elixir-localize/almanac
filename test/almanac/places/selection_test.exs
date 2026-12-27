defmodule Almanac.Places.SelectionTest do
  use ExUnit.Case, async: true

  alias Almanac.Places.{Files, Selection}

  doctest Almanac.Places.Selection

  # Berlin's class is below "city", and its district's below "quarter".
  @below %{
    "Q515" => ["Q515", "Q1549591", "Q200250", "Q174844"],
    "Q486972" => ["Q486972", "Q515", "Q1549591", "Q174844", "Q200250", "Q3957", "Q821435"],
    "Q2983893" => ["Q2983893", "Q821435", "Q1187811"],
    "Q1907114" => ["Q1907114", "Q1768043"]
  }

  setup_all do
    below = fn id -> Map.get(@below, id, [id]) end
    rows = Files.read("classes.tsv")
    ids = for [_kind, "below", id | _name] <- rows, into: %{}, do: {id, below.(id)}

    %{classes: Selection.classes(rows, ids)}
  end

  defp decide(classes, ids, options \\ []) do
    entry = %{
      classes: ids,
      abolished: Keyword.get(options, :abolished, false),
      languages: Keyword.get(options, :languages, 50)
    }

    Selection.decide(entry, classes)
  end

  test "a city is one whatever else it is", %{classes: classes} do
    assert decide(classes, ["Q1549591"]) == {:city, :city}
    # Lagos: a big city, a megacity and a metropolitan area.
    assert decide(classes, ["Q1907114", "Q174844", "Q1549591"]) == {:city, :city}
    assert decide(classes, ["Q1549591"], abolished: true) == {:city, :city}
  end

  test "a part of a city, or the area around one, is not", %{classes: classes} do
    # A borough of Berlin.
    assert decide(classes, ["Q821435"]) == {:not_a_city, :part}
    # Greater Mexico City is a megacity too, which says nothing of what it is.
    assert decide(classes, ["Q1907114", "Q174844"]) == {:not_a_city, :part}
    # An upazila of Bangladesh.
    assert decide(classes, ["Q620471"]) == {:not_a_city, :part}
  end

  test "a word that only describes a city is enough when nothing is against it", %{
    classes: classes
  } do
    # Delhi was found by "megacity" and "metropolis" alone.
    assert decide(classes, ["Q174844", "Q200250"]) == {:city, :settlement}
  end

  test "what is abolished is dropped, except the cities of Vietnam", %{classes: classes} do
    assert decide(classes, ["Q3957"], abolished: true) == {:not_a_city, :abolished}
    assert decide(classes, ["Q3249005"], abolished: true) == {:city, :abolished_city}
  end

  test "a municipality that is a city in all but class is one", %{classes: classes} do
    assert decide(classes, ["Q1070990"]) == {:city, :municipality}
    assert decide(classes, ["Q5327704"]) == {:city, :municipality}
    # A county of China.
    assert decide(classes, ["Q1289426"]) == {:not_a_city, :other}
  end

  test "a bare settlement has to be known in many languages", %{classes: classes} do
    assert decide(classes, ["Q486972"], languages: 20) == {:city, :known_settlement}
    assert decide(classes, ["Q486972"], languages: 19) == {:not_a_city, :unknown_settlement}
  end

  test "an entry with no class is not a city", %{classes: classes} do
    assert decide(classes, []) == {:not_a_city, :other}
  end

  describe "merge/2" do
    defp entry(id, english, languages, coordinates) do
      %{id: id, english: english, languages: languages, coordinates: coordinates}
    end

    test "keeps the better known of two entries for one city" do
      madrid = entry("Q2807", "Madrid", 160, {40.42, -3.70})
      second = entry("Q1", "Madrid city", 17, {40.40, -3.69})

      assert Selection.merge([second, madrid], []) == {[madrid], [{"Q1", "Q2807"}]}
    end

    test "leaves alone two cities of a name, and any that are said to be two" do
      oregon = entry("Q6106", "Portland", 100, {45.52, -122.68})
      maine = entry("Q49201", "Portland", 80, {43.66, -70.26})
      assert {[_, _], []} = Selection.merge([oregon, maine], [])

      missouri = entry("Q41819", "Kansas City", 101, {39.10, -94.58})
      kansas = entry("Q486472", "Kansas City", 86, {39.11, -94.63})
      assert {[_, _], []} = Selection.merge([missouri, kansas], ["Q486472"])
    end

    test "merges nothing that has no English name" do
      one = entry("Q1", nil, 1, {0.0, 0.0})
      two = entry("Q2", nil, 1, {0.0, 0.0})
      assert {[_, _], []} = Selection.merge([one, two], [])
    end
  end
end
