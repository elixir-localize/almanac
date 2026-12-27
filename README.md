# Almanac

Almanac answers what a reader means by a name, in their own language. `Tokio` is the time zone `Asia/Tokyo` to a German reader, `yen japonais` is the currency `:JPY` to a French one, and `週間` is the unit `week` to a Japanese one. The names come from the [Unicode CLDR](https://cldr.unicode.org), through [Localize](https://hexdocs.pm/localize), and those of the larger cities from [Wikidata](https://www.wikidata.org).

## Features

* **Time zones and cities** — a city, a country or an airport code gives an IANA time zone, and a zone gives the coordinates of its city.

* **Places** — a name gives every place it can mean, among about 5,400 cities, every country and state, and the airports known by their codes, with its time zone where it keeps one.

* **Currencies** — a name in the singular or the plural gives an ISO 4217 code.

* **Units of measure** — a name gives a CLDR unit, with German's cases, both spellings of English, and the gallon the reader's own country means.

* **Months, weekdays and calendars** — a name in full or abbreviated gives a number, and the name of a calendar gives its module.

* **Accents are optional** — a name is matched as it is spelled, and then with its accents folded by CLDR's own rules. Nothing is guessed beyond that.

* **Built on demand** — the names of a language are built the first time they are asked for, and a language nobody asks for costs nothing.

## Supported Elixir and OTP versions

Requires **Elixir 1.20** or later on **OTP 27** or later.

## Installation

```elixir
def deps do
  [
    {:almanac, "~> 0.2"}
  ]
end
```

Localize comes with English. Name the other locales you read in its configuration:

```elixir
config :localize, supported_locales: [:en, :de, :fr, :ja]
```

Then download their data, in development and when you build a release:

```bash
mix localize.download_locales
```

A locale without data is read as English, and nothing says so. A German city then goes unrecognised.

## Quick start

Every dataset has the same lookup. A name that is not in it is `:error`.

```elixir
iex> Almanac.Zones.resolve("Tokio", :de)
{:ok, "Asia/Tokyo"}
iex> Almanac.Currencies.resolve("Australischer Dollar", :de)
{:ok, :AUD}
iex> Almanac.Units.resolve("semaines", :fr)
{:ok, "week"}
iex> Almanac.Weekdays.resolve("miercoles", :es)
{:ok, 3}
iex> Almanac.Months.resolve("breakfast")
:error
```

The locale is a language tag, not only a language, because some names depend on the country:

```elixir
iex> Almanac.Units.resolve("gallons", "en-GB")
{:ok, "gallon-imperial"}
iex> Almanac.Units.resolve("gallons", "en-US")
{:ok, "gallon"}
```

To find names in running text, try runs of words no longer than the longest name:

```elixir
iex> Almanac.Currencies.maximum_length(:en) >= String.length("New Zealand dollars")
true
```

## Which languages a name is read in

Time zones, cities and calendars are read in the reader's language and in English, because English is what other software prints. Currencies, units, months and weekdays are read in the reader's language alone, where a short English name can be another word: a French `mon` is "my", and not Monday.

```elixir
iex> Almanac.Zones.resolve("Tokyo", :de)
{:ok, "Asia/Tokyo"}
iex> Almanac.Weekdays.resolve("mon", :fr)
:error
```

## Places

`Almanac.Places` answers with every place a name can mean, the most populous first. The cities are in a SQLite file that comes with Almanac, and reading it needs [exqlite](https://hexdocs.pm/exqlite), which is an optional dependency:

```elixir
def deps do
  [
    {:almanac, "~> 0.2"},
    {:exqlite, "~> 0.44"}
  ]
end
```

```elixir
iex> {:ok, [munich | _others]} = Almanac.Places.resolve("München", :de)
iex> {munich.zone, munich.territories, munich.subdivision}
{"Europe/Berlin", [:DE], :deby}
```

The time zones of the cities are worked out from OpenStreetMap, whose contributors have to be credited by an application that is shipped with them or shows them to the public. [Finding places](https://hexdocs.pm/almanac/places.html) has the words to use.

## Calendars

`Almanac.Calendars` answers with the calendar modules of [Calendrical](https://hexdocs.pm/calendrical), which is an optional dependency. Add it to use them:

```elixir
def deps do
  [
    {:almanac, "~> 0.2"},
    {:calendrical, "~> 2.6"}
  ]
end
```

```elixir
iex> Almanac.Calendars.resolve("jüdischer Kalender", :de)
{:ok, {Calendrical.Hebrew, :full}}
```

## Supervision

Almanac keeps its names in a table that one supervised process owns, and reads its places through another. It starts both with your application. To run them in your own supervision tree instead, see [Almanac.Supervisor](https://hexdocs.pm/almanac/Almanac.Supervisor.html).

## Documentation

* [Matching names](https://hexdocs.pm/almanac/matching_names.html) — what is folded, what is not, and why removing the accents yourself goes wrong.

* [Finding places](https://hexdocs.pm/almanac/places.html) — which module to use, how to choose between two places of one name, and the credit the data asks for.

* [Almanac](https://hexdocs.pm/almanac/Almanac.html) — the datasets, and how a name is matched.

* [Almanac.Name](https://hexdocs.pm/almanac/Almanac.Name.html) — how accents are folded, and why not by dropping combining marks.

* [Changelog](https://hexdocs.pm/almanac/changelog.html) — what changed in each release.

Full API documentation is on [HexDocs](https://hexdocs.pm/almanac).

## License

Apache License 2.0. The IANA time zone table and the cities from Wikidata are in the public domain, and the time zones of the cities, from OpenStreetMap, are under the Open Database License 1.0. See [LICENSE.md](https://github.com/elixir-localize/almanac/blob/v0.2.2/LICENSE.md).
