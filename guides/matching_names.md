# Matching names

People leave out accents. They type `Zurich` for `Zürich` and `Lodz` for `Łódź`, and a program that reads names has to understand them. This guide explains how Almanac does that, what the usual way of removing accents gets wrong, and what Almanac will not match.

## Why not just remove the accents?

The recipe most programs use is to decompose the text, drop every combining mark and compose it again:

```elixir
iex> strip = fn name ->
...>   name
...>   |> String.normalize(:nfd)
...>   |> String.replace(~r/\p{Mn}/u, "")
...>   |> String.normalize(:nfc)
...> end
iex> strip.("Zürich")
"Zurich"
iex> strip.("アムステルダム")
"アムステルタム"
iex> strip.("Łódź")
"Łodz"
iex> strip.("Straße")
"Straße"
```

It works for `Zürich` and fails in two ways for the others:

* **It changes words that have no accents.** In Japanese, `ダ` (da) is `タ` (ta) with a combining mark, so the recipe turns Amsterdam into a word that means nothing. Hindi, Arabic and Hebrew also use combining marks to write different sounds.

* **It misses letters that are not a letter and a mark.** `ł`, `ø`, `đ` and `ß` do not decompose, so they stay as they are and `Lodz` never matches `Łódź`.

Comparing with collation at primary strength has the first problem too. It is right for sorting a list of names and wrong for finding one:

```elixir
iex> Localize.Collation.compare("アムステルダム", "アムステルタム", strength: :primary)
:eq
```

## What Almanac folds

`Almanac.Name.fold/1` uses `Latin-ASCII`, the transform CLDR publishes for writing Latin text in ASCII. It has a rule for each letter that does not decompose, and it leaves Japanese alone:

```elixir
iex> Almanac.Name.fold("Łódź")
"lodz"
iex> Almanac.Name.fold("Straße")
"strasse"
iex> Almanac.Name.fold("アムステルダム")
"アムステルダム"
```

| Written | Folded | What changed |
|---|---|---|
| `Zürich` | `zurich` | An accent |
| `Tromsø` | `tromso` | A letter with a stroke |
| `Ærøskøbing` | `aeroskobing` | A ligature becomes two letters |
| `Đà Nẵng` | `da nang` | Vietnamese, as it is typed in ASCII |
| `Diyarbakır` | `diyarbakir` | Turkish dotless `ı` |
| `N’Djamena` | `n'djamena` | A curly apostrophe |

Almanac adds two rules of its own, for marks that writers of a language often leave out:

* **Greek** — accents are dropped, and `ς` is read as `σ`, so a name in capitals matches.

* **Russian** — `ё` is read as `е`.

```elixir
iex> Almanac.Name.fold("ΒΡΥΞΕΛΛΕΣ") == Almanac.Name.fold("Βρυξέλλες")
true
iex> Almanac.Name.fold("Орёл")
"орел"
```

## The order names are tried in

A name is looked up as it is spelled, ignoring case and the spaces around it. Only when that finds nothing is it folded and looked up again:

```elixir
iex> Almanac.Cities.resolve(" ZÜRICH ", :de)
{:ok, "Europe/Zurich"}
iex> Almanac.Cities.resolve("Zurich", :de)
{:ok, "Europe/Zurich"}
```

So a correct spelling is never answered with some other name that only looks like it.

After that Almanac stops. It does not correct spelling or suggest the nearest name, and a name it does not have is `:error`:

```elixir
iex> Almanac.Cities.resolve("Zurick", :de)
:error
```

## When two names fold to one

Some names differ only in their accents. In Slovak, `st` is Wednesday and `št` is Thursday. Each is still found as it is spelled. When neither spelling matches, the first in sort order is the answer.

`Almanac.Names.collisions/2` lists the names a dataset has like this in a locale. None of the datasets has any in English, French, German, Japanese or Spanish:

```elixir
iex> Almanac.Names.collisions(Almanac.Weekdays, :de)
[]
```

Check it for the locales you support if a wrong answer would matter.

## Which languages are read

Zones, cities and calendars are matched in the reader's language and then in English, because other software prints them in English and people paste them. Currencies, units, months and weekdays are matched in the reader's language alone, where a short English name can be another word. In French, `mon` means "my":

```elixir
iex> Almanac.Cities.resolve("Kairo", :de)
{:ok, "Africa/Cairo"}
iex> Almanac.Cities.resolve("Cairo", :de)
{:ok, "Africa/Cairo"}
iex> Almanac.Weekdays.resolve("mon", :en)
{:ok, 1}
iex> Almanac.Weekdays.resolve("mon", :fr)
:error
```

A locale needs its data. Localize answers in English for a locale it has no data for, so German names go unrecognised until `mix localize.download_locales` has fetched German.

## Matching your own names

`Almanac.Name` is public, so the same rules can match a list of your own. Look for the exact name first, and then the folded one:

```elixir
iex> offices = %{"malmö" => 1, "kraków" => 2}
iex> folded = Almanac.Name.folded_index(offices)
iex> find = fn name ->
...>   with :error <- Map.fetch(offices, Almanac.Name.normalize(name)) do
...>     Map.fetch(folded, Almanac.Name.fold(name))
...>   end
...> end
iex> find.("Malmö")
{:ok, 1}
iex> find.("KRAKOW")
{:ok, 2}
iex> find.("Oslo")
:error
```

The keys of the map must be as `Almanac.Name.normalize/1` leaves them.
