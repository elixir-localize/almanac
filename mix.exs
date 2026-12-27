defmodule Almanac.MixProject do
  use Mix.Project

  @version "0.2.1"
  @source_url "https://github.com/elixir-localize/almanac"

  def project do
    [
      app: :almanac,
      version: @version,
      name: "Almanac",
      source_url: @source_url,
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      description: description(),
      package: package(),
      docs: docs(),
      test_coverage: [ignore_modules: [~r/^Mix\.Tasks\./]],
      dialyzer: [
        plt_add_apps: [:mix],
        flags: [:error_handling, :unknown, :underspecs, :extra_return, :missing_return]
      ]
    ]
  end

  def application do
    [
      mod: {Almanac.Application, []},
      extra_applications: [:logger]
    ]
  end

  # `mix/` has the tasks that download the data and build its files, which are for
  # maintaining this package and not for using it.
  defp elixirc_paths(:prod) do
    ["lib"]
  end

  defp elixirc_paths(:release) do
    ["lib"]
  end

  defp elixirc_paths(_dev_or_test) do
    ["lib", "mix"]
  end

  defp deps do
    [
      {:localize, "~> 1.14"},

      # CLDR's `Latin-ASCII` transform, which is how a name typed without its
      # accents is matched. See `Almanac.Name`. Before 1.2.1 it also took the
      # marks off other scripts, and read `й` as `и`.
      {:unicode_transform, "~> 1.2 and >= 1.2.1"},

      # `Almanac.Calendars` answers with its modules and calls none of them.
      {:calendrical, "~> 2.6", optional: true},

      # `Almanac.Places` keeps its cities in a SQLite file. Nothing else uses it.
      {:exqlite, "~> 0.44", optional: true},

      # The tests ask it whether it knows every zone the cities are filed under.
      {:tz, "~> 0.28", only: [:dev, :test]},

      # For `mix almanac.download_places`, which asks it for the time zone of
      # each city.
      {:tz_world, "~> 2.5", only: :dev, runtime: false},

      # For the tasks that download data.
      {:req, "~> 0.5", only: [:dev, :test]},
      {:ex_doc, "~> 0.38", only: [:dev, :release], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  # Locale data is downloaded and not kept here, and a locale without it is
  # answered in English, so the tests fetch it before they start. The files of
  # places are built and not kept here, so they are built before the tests, and
  # before the package that has them in it.
  #
  # That is a command of its own for the package, because compiling in the same one
  # takes Hex's modules off the code path.
  defp aliases do
    [
      test: ["localize.download_locales", "almanac.build_places", "test"],
      "hex.build": ["cmd mix almanac.build_places", "hex.build"],
      "hex.publish": ["cmd mix almanac.build_places", "hex.publish"]
    ]
  end

  defp description do
    "What a reader means by a name, in their own language: time zones, places, currencies, " <>
      "units, months, weekdays and calendars, matched by their CLDR names."
  end

  defp package do
    [
      maintainers: ["Kip Cole"],
      licenses: ["Apache-2.0", "CC0-1.0", "ODbL-1.0"],
      links: links(),
      files: [
        "lib",
        "priv/iana",
        "priv/places/places.db",
        "priv/places/zones.db",
        "priv/places/zone_names.tsv",
        "mix.exs",
        "README*",
        "CHANGELOG*",
        "LICENSE*"
      ]
    ]
  end

  defp links do
    %{
      "GitHub" => @source_url,
      "Readme" => "#{@source_url}/blob/v#{@version}/README.md",
      "Changelog" => "#{@source_url}/blob/v#{@version}/CHANGELOG.md"
    }
  end

  defp docs do
    [
      source_ref: "v#{@version}",
      main: "readme",
      extras: [
        "README.md",
        "guides/matching_names.md",
        "guides/places.md",
        "CHANGELOG.md",
        "LICENSE.md"
      ],
      formatters: ["html", "markdown"],
      groups_for_modules: groups_for_modules()
    ]
  end

  defp groups_for_modules do
    [
      "Datasets of names": [
        Almanac.Calendars,
        Almanac.Cities,
        Almanac.Currencies,
        Almanac.Months,
        Almanac.Units,
        Almanac.Weekdays,
        Almanac.Zones
      ],
      Places: [
        Almanac.Place,
        Almanac.Places,
        Almanac.Places.UnavailableError
      ],
      "Other questions": [
        Almanac.CalendarNames,
        Almanac.HourMarkers
      ],
      Supervision: [
        Almanac.Supervisor
      ],
      "Matching text": [
        Almanac.Name,
        Almanac.Text
      ],
      Internals: [
        Almanac.Airports,
        Almanac.Locales,
        Almanac.Names,
        Almanac.Places.Store,
        Almanac.Point,
        Almanac.Regions,
        Almanac.Table,
        Almanac.ZoneTable
      ]
    ]
  end
end
