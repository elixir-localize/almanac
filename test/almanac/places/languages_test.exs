defmodule Almanac.Places.LanguagesTest do
  use ExUnit.Case, async: true

  alias Almanac.Places.Languages

  doctest Almanac.Places.Languages

  test "a script Wikidata writes in the language is the locale's" do
    names = [{"台北市", "zh-hant"}, {"台北", "zh"}, {"Beograd", "sr-el"}, {"Београд", "sr"}]

    assert Languages.by_locale(names, MapSet.new(["zh", "sr"])) == %{
             "zh" => "台北",
             "zh-Hant" => "台北市",
             "sr" => "Београд",
             "sr-Latn" => "Beograd"
           }
  end

  test "Portuguese is Brazilian where there is a name for that, and the other where not" do
    known = MapSet.new(["pt"])

    assert Languages.by_locale([{"Moscou", "pt-br"}, {"Moscovo", "pt"}], known) ==
             %{"pt" => "Moscou", "pt-PT" => "Moscovo"}

    assert Languages.by_locale([{"Berlim", "pt"}], known) ==
             %{"pt" => "Berlim", "pt-PT" => "Berlim"}
  end

  test "a name is found without the word for a city" do
    assert Languages.shorter("서울특별시", "ko", ["KR"]) == ["서울"]
    assert Languages.shorter("北京市", "zh-Hant", ["CN"]) == ["北京"]
    assert Languages.shorter("Kota Malang", "id", ["ID"]) == ["Malang"]
    assert Languages.shorter("Gori Municipality", "en", ["GE"]) == ["Gori"]
  end

  test "what only looks like the word is left" do
    assert Languages.shorter("신시내티시", "ko", ["US"]) == []
    assert Languages.shorter("Kota Bharu", "ms", ["MY"]) == []
    assert Languages.shorter("Quezon City", "en", ["PH"]) == []
    assert Languages.shorter("津市", "ja", ["JP"]) == []
  end

  test "a name for any language is kept, and every one that repeats it is not" do
    names = %{"mul" => "Berlin", "en" => "Berlin", "de" => "Berlin", "pt" => "Berlim"}
    assert Languages.without_repeats(names) == %{"mul" => "Berlin", "pt" => "Berlim"}
  end
end
