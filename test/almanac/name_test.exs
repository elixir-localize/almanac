defmodule Almanac.NameTest do
  use ExUnit.Case, async: true

  alias Almanac.Name

  doctest Almanac.Name

  describe "normalize/1" do
    test "lowercases and trims" do
      assert Name.normalize("  Port Moresby  ") == "port moresby"
    end

    test "drops the format characters CLDR writes into a name" do
      # The German exemplar city for `Atlantic/Reykjavik` carries a soft
      # hyphen where the word may break. Nobody types one, so a name that
      # holds it has to reach the table without it.
      assert Name.normalize("Reykja­vík") == "reykjavík"
      assert Name.normalize("a‍b") == "ab"
    end

    test "leaves an accent alone" do
      assert Name.normalize("Zürich") == "zürich"
    end
  end

  test "what is not a string is no name" do
    for junk <- [nil, :"", 1, %{}, ["a"]] do
      assert Name.normalize(junk) == ""
      assert Name.fold(junk) == ""
    end
  end

  describe "fold/1" do
    test "folds the accents off a Latin name" do
      assert Name.fold("Zürich") == "zurich"
      assert Name.fold("Bogotá") == "bogota"
      assert Name.fold("São Paulo") == "sao paulo"
      assert Name.fold("dólares australianos") == "dolares australianos"
    end

    test "normalizes as well, so a folded name is also stripped and lowered" do
      assert Name.fold("  Reykja­vík ") == "reykjavik"
    end

    test "leaves a name with no accents exactly as it is" do
      assert Name.fold("port moresby") == "port moresby"
    end

    test "folds the letters a decomposition cannot reach" do
      # These have no canonical decomposition, so the `NFD; strip marks; NFC`
      # recipe leaves every one of them. CLDR's `Latin-ASCII` transform carries
      # explicit mappings instead.
      assert Name.fold("Łódź") == "lodz"
      assert Name.fold("Tromsø") == "tromso"
      assert Name.fold("Ærøskøbing") == "aeroskobing"
      assert Name.fold("gleichermaßen") == "gleichermassen"
    end

    test "folds the punctuation CLDR writes but nobody types" do
      # 26 city names carry a curly apostrophe.
      assert Name.fold("Coeur d’Alene") == "coeur d'alene"
      assert Name.fold("There\u00A0and Back") == "there and back"
    end

    test "reads a Latin script whose marks are phonemic the way people type it" do
      assert Name.fold("Đà Nẵng") == "da nang"
      assert Name.fold("İstanbul") == "istanbul"
      assert Name.fold("Diyarbakır") == "diyarbakir"
    end

    test "reads Greek as it is written without accents, and in capitals" do
      assert Name.fold("Αθήνα") == "αθηνα"
      assert Name.fold("ΑΘΗΝΑ") == "αθηνα"
      assert Name.fold("Βρυξέλλες") == Name.fold("ΒΡΥΞΕΛΛΕΣ")
      assert Name.fold("Μαΐου") == "μαιου"
      # Polytonic, with a breathing and a circumflex.
      assert Name.fold("Ἀθῆναι") == "αθηναι"
    end

    test "reads a Russian ё as the е it is typed as, however it is encoded" do
      assert Name.fold("Орёл") == "орел"
      assert Name.fold(String.normalize("Орёл", :nfd)) == "орел"
    end

    test "keeps a Cyrillic letter that is written with a mark and is not optional" do
      # `й`, `ї` and `ў` are letters of their own, not `и`, `і` and `у`.
      for name <- ["май", "київ", "ўзбекістан"] do
        assert Name.fold(name) == name
        assert Name.fold(String.normalize(name, :nfd)) == name
      end
    end

    test "leaves the marks of other scripts" do
      # A Devanagari nukta, an Arabic shadda and a Hebrew shin dot.
      for name <- ["हिन्दी", "ज़", "شدّة", "שׁ"] do
        assert Name.fold(name) == String.normalize(name, :nfc)
      end
    end

    test "does not touch a Japanese voiced consonant" do
      # Kana writes a voiced consonant as a base and a combining mark — `ダ` is
      # `タ` followed by U+3099 — so folding marks everywhere would turn
      # Amsterdam into a different word. These are the names of real zones.
      assert Name.fold("アムステルダム") == "アムステルダム"
      assert Name.fold("ジャカルタ") == "ジャカルタ"
      assert Name.fold("ベルリン") == "ベルリン"
      assert Name.fold("東京") == "東京"
    end
  end

  describe "text that is not text" do
    # A name pasted from somewhere with another encoding is not valid UTF-8. A
    # Unicode pattern raises on it rather than failing, so both have to step
    # around it.
    @invalid <<"Z", 0xC3, 0xBC, 0xFF, "rich">>

    test "normalize/1 does not raise" do
      assert Name.normalize(@invalid) == <<"z", 0xC3, 0xBC, 0xFF, "rich">>
    end

    test "fold/1 does not raise" do
      # `fold/1` replaces with a Unicode pattern, so it has to keep bytes that
      # are not text away from it.
      assert Name.fold(@invalid) == <<"z", 0xC3, 0xBC, 0xFF, "rich">>
    end

    test "a truncated character does not raise either" do
      assert Name.fold(<<"Z", 0xC3>>) == <<"z", 0xC3>>
    end
  end

  describe "folded_index/1" do
    test "keys a table by its folded names" do
      index = Name.folded_index(%{"bogotá" => "America/Bogota"})

      assert index == %{"bogota" => "America/Bogota"}
    end

    test "keeps the first name by sort order when two fold to one" do
      index = Name.folded_index(%{"a" => :first, "á" => :second})

      assert index == %{"a" => :first}
    end
  end
end
