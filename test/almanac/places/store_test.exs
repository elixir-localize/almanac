defmodule Almanac.Places.StoreTest do
  use ExUnit.Case, async: true

  alias Almanac.Places.{Store, UnavailableError}

  doctest Almanac.Places.Store

  test "a name is found in the locale's own names, and in those it falls back to" do
    assert {:ok, [%{id: "Q1741", name: "Wien"}]} = Store.find("wien", :de)
    assert {:ok, [%{id: "Q1741", name: "Vienna"} | _others]} = Store.find("Vienna", :de)
  end

  test "each city is there once, by the name nearest the reader" do
    {:ok, rows} = Store.find("Berlin", :de)
    assert length(rows) == rows |> Enum.uniq_by(& &1.id) |> length()
  end

  test "the most populous is first" do
    {:ok, rows} = Store.find("San Jose", :en)
    populations = Enum.map(rows, & &1.population)

    assert [_, _ | _] = populations
    assert populations == Enum.sort(populations, :desc)
  end

  @tag :tmp_dir
  test "without its files it starts, and says what is missing", %{tmp_dir: directory} do
    server = start_supervised!({Store, name: :places_without_data, directory: directory})

    assert {:error, %UnavailableError{reason: :no_data} = error} =
             Store.find("Berlin", :en, server)

    assert Exception.message(error) =~ "mix almanac.build_places"
    assert {:error, %UnavailableError{reason: :no_data}} = Store.maximum_length(:en, server)
  end

  @tag :tmp_dir
  test "a file that is not a database is answered and not raised on", %{tmp_dir: directory} do
    for file <- ["places.db", "zones.db"] do
      File.write!(
        Path.join(directory, file),
        "this is not a database, and is long enough to say so"
      )
    end

    server = start_supervised!({Store, name: :places_with_bad_data, directory: directory})

    assert {:error, %UnavailableError{reason: {:sqlite, _why}}} =
             Store.find("Berlin", :en, server)
  end

  test "when it is not running it says so" do
    assert {:error, %UnavailableError{reason: :not_started} = error} =
             Store.find("Berlin", :en, :nobody)

    assert Exception.message(error) =~ "Almanac.Supervisor"
  end

  test "every reason has a message" do
    for reason <- [:no_exqlite, :no_data, :not_started, {:sqlite, "disk I/O error"}] do
      assert [reason: reason]
             |> UnavailableError.exception()
             |> Exception.message()
             |> is_binary()
    end
  end
end
