# Finding places

`Almanac.Places` answers with every place a name can mean: the world's larger cities, its countries, and their states and provinces. This guide covers what it needs, how to choose between two places of one name, and what your application owes to the sources of the data.

## Which module to use

Three modules know the names of places, and they are for different text.

| Module | Knows | For |
|---|---|---|
| `Almanac.Zones` | About 100 large cities, countries, some states and airport codes | A word of any text |
| `Almanac.Cities` | Every city IANA names a time zone for | A city known to have a zone |
| `Almanac.Places` | About 5,400 cities, every country, every state and the same airport codes | Text known to name a place |

`Nice`, `Reading` and `Mobile` are cities, and a sentence that has one of those words is seldom about the city. Use `Almanac.Places` where the reader has already said that a place comes next: a field that asks for a city, or the words after "in".

## Installation

The cities are in a SQLite file that comes with Almanac. It is read with `exqlite`, which is an optional dependency, so add it yourself:

```elixir
def deps do
  [
    {:almanac, "~> 0.2"},
    {:exqlite, "~> 0.44"}
  ]
end
```

Without it `Almanac.Places` answers with an error that says so. Nothing else in Almanac needs it.

## Finding a city

```elixir
iex> {:ok, [osaka | _others]} = Almanac.Places.resolve("Osaka")
iex> {osaka.name, osaka.zone, osaka.territories}
{"Osaka", "Asia/Tokyo", [:JP]}
```

The name is read in the reader's language, and in English. Its accents are optional:

```elixir
iex> {:ok, [munich | _others]} = Almanac.Places.resolve("munchen", :de)
iex> {munich.name, munich.zone}
{"München", "Europe/Berlin"}
```

The locale has to be one your application has Localize's data for, as for every other name in Almanac. Any other is read as English, although the file has names in some 180 languages.

The coordinates are a longitude and then a latitude, in degrees, as they are in `Almanac.Cities`.

A name that is no place's is an empty list, and not an error:

```elixir
iex> Almanac.Places.resolve("breakfast")
{:ok, []}
```

## Finding a country

A country is found by its name, and by the short and other names CLDR has for it, such as `UK` and `Turkey`:

```elixir
iex> for name <- ["United Kingdom", "UK", "USA", "Turkey"] do
...>   {:ok, [country]} = Almanac.Places.resolve(name)
...>   country.id
...> end
[:GB, :GB, :US, :TR]
```

## Finding an airport

The airport codes `Almanac.Zones` knows are here with the coordinates of the airport, whose `:kind` is `:airport`:

```elixir
iex> {:ok, [munich]} = Almanac.Places.resolve("MUC")
iex> {munich.kind, munich.coordinates, munich.zone}
{:airport, {11.7861, 48.3538}, "Europe/Berlin"}
```

There are 28 of them, the ones most often written in place of a city.

## When a name means several places

`Almanac.Places` chooses none. The answer is in this order:

1. Countries.

2. Cities, with the most populous first.

3. States and provinces.

4. The airport a code names.

Taking the first is a good guess where nobody can be asked. Where somebody can, the country and state of each say which is which:

```elixir
iex> {:ok, places} = Almanac.Places.resolve("Kansas City")
iex> for place <- places do
...>   {:ok, state} = Localize.Territory.Subdivision.display_name(place.subdivision, locale: :en)
...>   state
...> end
["Missouri", "Kansas"]
```

## When a place has no time zone

A country that keeps several time zones has `nil` for its zone. So do about 40 states, such as Texas, because a zone is given only when one clock serves all of the state. Ask for a city in it instead.

```elixir
iex> {:ok, [texas]} = Almanac.Places.resolve("Texas")
iex> texas.zone
nil
```

## What is missing

* **Smaller places** — a city is here when it has 100,000 people, is a capital, or has a time zone named for it. Portland in Maine has 68,000, and is not.

* **Parts of a city** — Brooklyn and Pudong are not here. The special wards of Tokyo are, because each is a city in law.

* **Counties of China** — some have a million people, and few people would call them cities.

* **Names in smaller languages** — Wikidata has nearly every city in the larger languages, and few in the smaller ones. The English name is found in every language.

## The license of the data

The cities, their names and their coordinates are from [Wikidata](https://www.wikidata.org), which puts no conditions on them.

The time zone of each city is worked out from [OpenStreetMap](https://www.openstreetmap.org/copyright), under the Open Database License, and is kept in a file of its own, `zones.db`. That license asks for a notice from an application that is shipped with the file, and from one that shows the public something made from it, such as the time zone of a city they looked up. Put it where your other credits are:

```text
Contains information from OpenStreetMap, © OpenStreetMap contributors, which is made available under the Open Database License (ODbL).
```

A release has the file in it whether or not the application uses `Almanac.Places`. The license itself is in [LICENSE.md](https://github.com/elixir-localize/almanac/blob/v0.2.2/LICENSE.md), and says what it asks in full.
