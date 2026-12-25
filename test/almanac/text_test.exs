defmodule Almanac.TextTest do
  use ExUnit.Case, async: true

  alias Almanac.Text

  doctest Almanac.Text

  describe "scrub/1" do
    test "returns valid text unchanged" do
      assert Text.scrub("Zürich") == "Zürich"
      assert Text.scrub("東京の日の出") == "東京の日の出"
      assert Text.scrub("") == ""
    end

    test "replaces a byte that is not valid UTF-8" do
      assert Text.scrub(<<"Z", 0xFF, "rich">>) == "Z�rich"
    end

    test "replaces a bare continuation byte" do
      assert Text.scrub(<<0x80>>) == "�"
    end

    test "replaces a truncated character" do
      assert Text.scrub(<<"Z", 0xC3>>) == "Z�"
    end

    test "keeps the valid characters either side of a bad byte" do
      assert Text.scrub(<<"Z", 0xC3, 0xBC, 0xFF, "rich">>) == "Zü�rich"
    end

    test "replaces each byte of a run" do
      assert Text.scrub(<<"a", 0xFF, 0xFE, 0xFD, "b">>) == "a���b"
    end

    test "always answers valid text" do
      for bad <- [
            <<0xFF>>,
            <<0x80>>,
            <<"Z", 0xC3>>,
            <<0xFF, 0xFF>>,
            <<"a", 0xED, 0xA0, 0x80, "b">>
          ] do
        assert String.valid?(Text.scrub(bad))
      end
    end
  end
end
