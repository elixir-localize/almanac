# TODO

The design is in LocalizePad's [plans/three-layers.md](https://github.com/elixir-localize/localize_pad/blob/main/plans/three-layers.md) and [plans/name-matching.md](https://github.com/elixir-localize/localize_pad/blob/main/plans/name-matching.md).

## In progress

* [ ] **Know the world's larger cities and its states** — Reckon found 16 large cities and every state missing, and the cities written by hand are known only in English. `Almanac.Places`, the wider `Almanac.Zones` and the build tasks are written, and wait for review. Design in [plans/places.md](plans/places.md).

## Done

* [x] **A guide to matching names** — [guides/matching_names.md](guides/matching_names.md), with its examples run as tests. 2026-12-27, v0.1.1.

* [x] **Report names that fold to one** — `Almanac.Names.collisions/2` lists them, and the tests hold their locales to none. 2026-12-27, v0.1.1.

* [x] **An older zone name has no coordinates** — `Asia/Calcutta` and 125 others have those of the current zone. 2026-12-27, v0.1.1.

* [x] **Publish 0.1.0** — Reckon depends on the hex package. 2026-12-26, v0.1.0.

* [x] **Take the data and its lookup out of LocalizePad** — nine datasets, the name matcher and the table they are kept in. 2026-12-26.
