# TODO

The design is in LocalizePad's [plans/three-layers.md](https://github.com/elixir-localize/localize_pad/blob/main/plans/three-layers.md) and [plans/name-matching.md](https://github.com/elixir-localize/localize_pad/blob/main/plans/name-matching.md).

## Open

* [ ] **Publish 0.1.0** — LocalizePad then depends on the hex package and no longer on this checkout.

* [ ] **An older zone name has no coordinates** — `Asia/Calcutta` is not in `zone.tab`, so `Almanac.Cities.coordinates/1` answers `:error` for it. Chrome still reports it for India.

* [ ] **Report names that fold to one** — two names that differ only in their accents give one folded name, and the first in sort order has it silently.

* [ ] **A guide to matching names** — leading with what `Latin-ASCII` folds and dropping combining marks breaks, since that is what a reader cannot derive.

## Done

* [x] **Take the data and its lookup out of LocalizePad** — nine datasets, the name matcher and the table they are kept in. 2026-12-26.
