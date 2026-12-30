# TODO

The design is in LocalizePad's [plans/three-layers.md](https://github.com/elixir-localize/localize_pad/blob/main/plans/three-layers.md) and [plans/name-matching.md](https://github.com/elixir-localize/localize_pad/blob/main/plans/name-matching.md).

## Open

* [ ] **Look into 33 coordinates** — Wikidata and OpenStreetMap put these cities more than 50 km apart, and one of them is wrong. Analysis in [plans/places.md](plans/places.md).

* [ ] **Smaller cities** — Tromsø and Portland in Maine have fewer than 100,000 people and are not here, so a caller cannot tell that Portland is ambiguous. A limit of 50,000 is to be measured before it is decided.

## Done

* [x] **Leave out towns whose population is wrong** — Palermo in Colombia came before the one in Italy. Parachinar and Niani are out too. 2026-12-30, v0.2.2.

* [x] **Short calendar names in Italian** — `ebraico` as well as `calendario ebraico`. 2026-12-29, v0.2.2.

* [x] **Know countries by their short names** — `Almanac.Places` reads `UK`, `USA` and CLDR's other names. 2026-12-28, v0.2.2.

* [x] **Know where the airports are** — `Almanac.Places` answers the 28 codes of `Almanac.Zones`. 2026-12-28, v0.2.1.

* [x] **Put Kemerovo in its own state** — the download no longer follows where a place once was. 2026-12-28, v0.2.1.

* [x] **Give more states a time zone** — every state that one clock serves has one, from IANA's table. 2026-12-28, v0.2.1.

* [x] **Know the world's larger cities and its states** — `Almanac.Places`, and 16 cities and 44 states more in `Almanac.Zones`. 2026-12-28, v0.2.0.

* [x] **A guide to matching names** — [guides/matching_names.md](guides/matching_names.md), with its examples run as tests. 2026-12-27, v0.1.1.

* [x] **Report names that fold to one** — `Almanac.Names.collisions/2` lists them, and the tests hold their locales to none. 2026-12-27, v0.1.1.

* [x] **An older zone name has no coordinates** — `Asia/Calcutta` and 125 others have those of the current zone. 2026-12-27, v0.1.1.

* [x] **Publish 0.1.0** — Reckon depends on the hex package. 2026-12-26, v0.1.0.

* [x] **Take the data and its lookup out of LocalizePad** — nine datasets, the name matcher and the table they are kept in. 2026-12-26.
