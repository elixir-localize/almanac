defmodule Almanac.ZonesTest do
  use ExUnit.Case, async: true

  alias Almanac.Zones

  doctest Almanac.Zones

  test "a name is read in the reader's language and in English" do
    assert Zones.resolve("Tokio", :de) == {:ok, "Asia/Tokyo"}
    assert Zones.resolve("Tokyo", :de) == {:ok, "Asia/Tokyo"}
    assert Zones.resolve("Tokio", :ja) == :error
  end

  test "a name may be typed without its accents, in any case" do
    assert Zones.resolve("Zürich", :de) == {:ok, "Europe/Zurich"}
    assert Zones.resolve("ZURICH", :de) == {:ok, "Europe/Zurich"}
    assert Zones.resolve("reykjavik", :de) == {:ok, "Atlantic/Reykjavik"}
  end

  test "a city that shares another's zone is known in the reader's language" do
    for {name, locale, zone} <- [
          {"München", :de, "Europe/Berlin"},
          {"Munich", :de, "Europe/Berlin"},
          {"Mailand", :de, "Europe/Rome"},
          {"Pékin", :fr, "Asia/Shanghai"},
          {"北京", :ja, "Asia/Shanghai"},
          {"大阪", :ja, "Asia/Tokyo"},
          {"Barcelona", :en, "Europe/Madrid"},
          {"Bangalore", :en, "Asia/Kolkata"},
          {"Las Vegas", :en, "America/Los_Angeles"},
          {"Kiev", :en, "Europe/Kyiv"}
        ] do
      assert {name, Zones.resolve(name, locale)} == {name, {:ok, zone}}
    end
  end

  test "every city written down has a name" do
    path = Application.app_dir(:almanac, "priv/places/zone_names.tsv")

    named =
      for line <- path |> File.read!() |> String.split("\n", trim: true),
          ["Q" <> _number = id, _locale, _name] <- [String.split(line, "\t")],
          uniq: true do
        id
      end

    assert Enum.sort(named) == Enum.sort(Map.keys(Zones.cities()))
  end

  test "a state that keeps one zone has it, unless its name is another word" do
    assert Zones.resolve("California") == {:ok, "America/Los_Angeles"}
    assert Zones.resolve("Kalifornien", :de) == {:ok, "America/Los_Angeles"}
    assert Zones.resolve("Hawaii") == {:ok, "Pacific/Honolulu"}
    assert Zones.resolve("Queensland") == {:ok, "Australia/Brisbane"}

    for name <- ["Texas", "Virginia", "Victoria", "Georgia (state)", "Portland"] do
      assert {name, Zones.resolve(name)} == {name, :error}
    end
  end

  test "a country with several zones is not one, unless it is written down here" do
    assert Zones.resolve("Vereinigte Staaten", :de) == :error
    assert Zones.resolve("usa", :de) == {:ok, "America/New_York"}
  end

  test "an atom, a string and a language tag name the same locale" do
    {:ok, tag} = Localize.validate_locale("de-AT")

    for locale <- [:de, "de", :"de-AT", tag] do
      assert Zones.resolve("Tokio", locale) == {:ok, "Asia/Tokyo"}
    end
  end

  test "a locale nobody has heard of still reads English" do
    assert Zones.resolve("Sydney", "not a locale") == {:ok, "Australia/Sydney"}
    assert Zones.resolve("Sydney", nil) == {:ok, "Australia/Sydney"}
  end

  test "text that names nothing is refused, whatever is in it" do
    for name <- [
          "",
          " ",
          "breakfast",
          <<255, 254>>,
          "caf" <> <<233>>,
          String.duplicate("a", 5000)
        ] do
      assert Zones.resolve(name, :de) == :error
    end
  end
end
