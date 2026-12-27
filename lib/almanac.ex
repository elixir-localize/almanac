defmodule Almanac do
  @moduledoc """
  What a reader means by a name, in their own language.

  Almanac takes a name as somebody typed it and answers with the thing it
  names: `Tokio` is the time zone `Asia/Tokyo` to a German reader, `yen
  japonais` the currency `:JPY` to a French one, and `週間` the unit `week` to a
  Japanese one. The names are those of the Unicode CLDR, read through
  [Localize](https://hexdocs.pm/localize), and the cities are those of the IANA
  time zone database and of Wikidata.

  ## The datasets of names

  Each is a module with the same lookup: `resolve/2` answers what a name means
  and `maximum_length/1` how long a name can be.

  * `Almanac.Zones` — large cities, countries, some states and airport codes, to
    a time zone.

  * `Almanac.Cities` — every city IANA names a time zone for, and where it is.

  * `Almanac.Currencies` — currencies, to an ISO 4217 code.

  * `Almanac.Units` — units of measure, to a CLDR unit.

  * `Almanac.Weekdays` and `Almanac.Months` — to a number.

  * `Almanac.Calendars` — calendars, to a calendar module.

  ## Every place a name can mean

  `Almanac.Places` knows thousands of cities, and every country and state. A name
  can mean several of them, so `Almanac.Places.resolve/2` answers with a list. It
  needs the optional `:exqlite` dependency.

  ## Two other questions

  * `Almanac.CalendarNames` — whether some text holds the name of a month or of
    a day of the week.

  * `Almanac.HourMarkers` — the word a language writes after an hour, such as
    `Uhr` or `時`.

  ## How a name is matched

  A name is looked for as it is spelled, in any case, and only when that finds
  nothing with its accents folded away, so `Zurich` finds `Zürich`. Nothing is
  guessed beyond that: a name that is not found is `:error`, whatever it is
  close to. `Almanac.Names` describes the lookup and `Almanac.Name` the folding.

  ## Which locales are read

  A locale's names are those of its CLDR data, which Localize has to have. For a
  locale it has no data for, Localize answers with English, and so does
  Almanac. `mix localize.download_locales` fetches the data.

  A locale's names are built the first time somebody asks for them and then
  kept. `Almanac.Supervisor` says how to run the process that keeps them.

  """
end
