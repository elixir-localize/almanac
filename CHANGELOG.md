# Changelog

All notable changes to this project will be documented in this file. This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.2.2] — Unreleased

### Added

* `Almanac.Places` knows a country by its short and its other names, such as `UK`, `US`, `USA`, Turkey and Ivory Coast, in the reader's language and in English.

* `Almanac.Calendars` reads Italian names without the word for calendar, such as `ebraico`, and those CLDR lacks, such as `giuliano`.

### Fixed

* `Almanac.Places` leaves out three towns whose population is far too high in Wikidata, so `Palermo` is the city in Italy and no longer the town in Colombia.

## [v0.2.1] — 2026-12-28

### Added

* `Almanac.Places` has the time zone of the states of Russia, Mexico, Brazil, Indonesia, Kazakhstan and the other countries that keep several, where one clock serves all of a state.

* `Almanac.Places` answers the 28 airport codes `Almanac.Zones` knows, such as `LHR`, with the coordinates of the airport. The `:kind` of each is `:airport`.

### Fixed

* `Almanac.Places` no longer puts a city in a state it was once in, as it did Kemerovo, and gives a state to 11 cities that had none.

* `Almanac.Places` gives Hanoi and 17 other cities in the north of Vietnam `Asia/Ho_Chi_Minh`, as `Almanac.Zones` does, and not `Asia/Bangkok`.

## [v0.2.0] — 2026-12-28

### Added

* `Almanac.Places` answers with every place a name can mean, among about 5,400 cities and every country and state, each with its time zone. It needs the optional `exqlite`.

* `Almanac.Zones` knows 16 more large cities, such as Osaka and Barcelona, and 44 states that keep one time zone, such as California.

* A guide, [Finding places](https://hexdocs.pm/almanac/places.html).

### Changed

* The package includes data from OpenStreetMap, under the Open Database License. An application that is shipped with it or shows it has to credit OpenStreetMap's contributors.

### Fixed

* `Almanac.Zones` knows a city that shares another's zone in the reader's language, and not only in English: `München` and `Mailand`.

## [v0.1.1] — 2026-12-27

### Added

* `Almanac.Names.collisions/2` lists the names of a dataset that differ only in their accents and mean different things.

* A Greek name is matched without its accents and in capitals, and a Russian one with `е` for `ё`, by Almanac's own rule.

* A guide, [Matching names](https://hexdocs.pm/almanac/matching_names.html).

### Fixed

* `Almanac.Cities.coordinates/1` answers for an older zone name, such as `Asia/Calcutta`, with the coordinates of the zone it is now a name for.

* A letter such as the Russian `й` is no longer read as the letter without its mark. This needs `unicode_transform` 1.2.1.

## [v0.1.0] — 2026-12-26

### Highlights

The first release, taken from LocalizePad. See the [README](https://hexdocs.pm/almanac/readme.html) for the full documentation.

* Resolves the names of time zones, cities, currencies, units, months, weekdays and calendars as a reader writes them, in any locale Localize has data for.

* Matches a name as it is spelled, and then with its accents folded by CLDR's `Latin-ASCII` transform.

* Gives the coordinates of the city IANA names each time zone for.
