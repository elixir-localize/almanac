defmodule Almanac.Places.FilesTest do
  use ExUnit.Case, async: true

  alias Almanac.Places.Files

  doctest Almanac.Places.Files

  @tag :tmp_dir
  test "what is written is read back", %{tmp_dir: directory} do
    path = Path.join(directory, "rows.tsv")

    :ok =
      Files.write_to(path, "What it is.\n\nid\tname\n", [["Q1", "one\ttwo\nthree"], ["Q2", nil]])

    assert path |> File.read!() |> Files.parse() == [["Q1", "one two three"], ["Q2", ""]]
  end

  test "a file that is not there has no rows" do
    assert Files.read("nothing.tsv") == []
  end
end
