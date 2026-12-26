# Changelog

All notable changes to this project will be documented in this file. This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
