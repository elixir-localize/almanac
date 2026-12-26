defmodule Almanac.NamesTest do
  use ExUnit.Case, async: true

  alias Almanac.{Names, Table}

  doctest Almanac.Names
  doctest_file("guides/matching_names.md")

  defmodule Dataset do
    @behaviour Table

    # `cote` is an exact name in the last layer and a folded one in the first.
    @impl Table
    def rows(_locale_id) do
      Names.rows([
        %{"côte" => :coast, "shared" => :first},
        %{"shared" => :second, "cote" => :rating}
      ])
    end
  end

  test "a name in two layers means what the earlier one says" do
    assert Names.resolve(Dataset, "shared", :en) == {:ok, :first}
  end

  test "an exact name in any layer beats a folded one in an earlier layer" do
    assert Names.resolve(Dataset, "cote", :en) == {:ok, :rating}
    assert Names.resolve(Dataset, "côte", :en) == {:ok, :coast}
  end

  test "a name nobody wrote exactly is tried with its accents folded away" do
    assert Names.resolve(Dataset, "CÔTÉ", :en) == {:ok, :coast}
    assert Names.resolve(Dataset, "coast", :en) == :error
  end

  test "the longest name counts the folded ones, and nothing is 0" do
    defmodule Folded do
      @behaviour Table

      @impl Table
      def rows(:en) do
        Names.rows([%{"straße" => 1}])
      end

      def rows(_locale_id) do
        Names.rows([%{}])
      end
    end

    assert Names.maximum_length(Folded, :en) == String.length("strasse")
    assert Names.maximum_length(Folded, :de) == 0
  end

  describe "names that fold to one" do
    defmodule Colliding do
      @behaviour Table

      @impl Table
      def rows(_locale_id) do
        Names.rows([
          %{"št" => 4, "st" => 3, "bogotá" => 1, "bogota" => 1, "ut" => 2},
          %{"út" => 9, "pä" => 5, "pá" => 6}
        ])
      end
    end

    test "are listed where they mean different things, the one that wins first" do
      assert Names.collisions(Colliding, :en) == [
               {"st", [{"st", 3}, {"št", 4}]},
               {"pa", [{"pá", 6}, {"pä", 5}]}
             ]
    end

    test "are each found as spelled, and otherwise mean the first listed" do
      for {folded, [{_name, first} | _others] = names} <- Names.collisions(Colliding, :en) do
        for {name, value} <- names do
          assert Names.resolve(Colliding, name, :en) == {:ok, value}
        end

        assert Names.resolve(Colliding, folded, :en) == {:ok, first}
      end
    end
  end

  # Found rather than listed, so that a dataset added later is held to this too.
  describe "every dataset of names" do
    @locales [:en, :"en-GB", :"en-AU", :de, :fr, :es, :ja]

    defp datasets do
      {:ok, modules} = :application.get_key(:almanac, :modules)

      for module <- modules,
          Code.ensure_loaded?(module),
          {:behaviour, behaviours} <- module.module_info(:attributes),
          Names in behaviours do
        module
      end
    end

    test "is found" do
      names = Enum.map(datasets(), &List.last(Module.split(&1)))

      assert Enum.sort(names) ==
               ~w(Calendars Cities Currencies Months Units Weekdays Zones)
    end

    test "answers each of its names, none longer than it says" do
      for dataset <- datasets(), locale <- @locales do
        longest = dataset.maximum_length(locale)
        names = for {{:exact, name}, value} <- dataset.rows(locale), do: {name, value}

        assert match?([_ | _], names)

        for {name, value} <- names do
          assert {dataset, dataset.resolve(name, locale)} == {dataset, {:ok, value}}
          assert String.length(name) <= longest
        end
      end
    end

    # CLDR does have a few in other locales. One here would be new, and would
    # say that a name these tests rely on has become ambiguous.
    test "has no two names that fold to one and mean different things" do
      for dataset <- datasets(), locale <- @locales do
        assert {dataset, locale, Names.collisions(dataset, locale)} == {dataset, locale, []}
      end
    end

    test "answers the same for a locale however it is given" do
      {:ok, tag} = Localize.validate_locale("de-AT")

      for dataset <- datasets(), locale <- ["de", "de-AT", tag] do
        {{:exact, name}, value} =
          Enum.find(dataset.rows(:de), &match?({{:exact, _name}, _value}, &1))

        assert dataset.resolve(name, locale) == {:ok, value}
        assert dataset.maximum_length(locale) == dataset.maximum_length(:de)
      end
    end

    test "answers what is not a name, and never raises" do
      long = String.duplicate("a", 10_000)

      for dataset <- datasets(),
          junk <- [nil, "", " ", :"", 7, %{}, [], <<"Z", 255, "rich">>, long],
          locale <- [:en, :ja, nil, "", <<255>>, "not a locale", :"", 3] do
        assert {dataset, junk, dataset.resolve(junk, locale)} == {dataset, junk, :error}
      end
    end

    test "says where its names come from" do
      for dataset <- datasets() do
        {:docs_v1, _line, _language, _format, %{"en" => text}, _metadata, _docs} =
          Code.fetch_docs(dataset)

        assert text =~ "## Where the names come from"
      end
    end
  end
end
