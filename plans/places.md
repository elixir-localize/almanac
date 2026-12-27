# Places

**Status:** implemented (v0.2.1), 2026-12-28

A dataset of the world's larger cities, with their names in every language, their coordinates, country, state and time zone, built from Wikidata. Countries and states keep the names CLDR gives them through Localize.

## The problem

`Almanac.Zones` names 60 zones by CLDR's city for each, and 20 more cities by hand. Reckon reported on 2026-12-27 that this leaves out:

* **Large cities** — Osaka, Barcelona, Bangalore, Shenzhen, Hamburg, Lyon, Geneva, Manchester, Edinburgh, Cape Town, Philadelphia, Atlanta, Las Vegas, San Diego, Austin and Ottawa.

* **States and provinces** — California, Hawaii and Queensland each keep one time zone, and none of them is known.

The cities written by hand have a second gap: they are known only by their English names. `München` and `Mailand` are not found in German, nor `Pékin` in French, though `Munich` is found in German. Adding more cities by hand widens that gap.

## What each kind of place needs

| Place | Names | Location | Time zone |
|---|---|---|---|
| Country | CLDR, through Localize | Not needed | CLDR, where there is one |
| State or province | CLDR, through Localize | Not needed | Its country's, or written by hand |
| City | Wikidata | Wikidata | From its coordinates |

A city also needs its country and state, which tell one Portland from the other, and its population, which ranks cities that share a name.

## Why Wikidata

Wikidata and OpenStreetMap were measured on 2026-12-27, on the 11,476 places OpenStreetMap tags as a city and links to Wikidata.

| Measure | OpenStreetMap | Wikidata |
|---|---|---|
| Name in English | 73% | 99% |
| Name in German | 40% | 94% |
| Name in French | 58% | 96% |
| Name in Spanish | 32% | 88% |
| Name in Japanese | 50% | 93% |
| Population | 85% | 91% |
| State | 1% | 99% |
| Licence | ODbL, share-alike | CC0, no conditions |

* **Coordinates** — 99% of the Wikidata entries have them. Half are within 0.6 km of OpenStreetMap's and 95% within 4.2 km. 33 are more than 50 km away, and have not been looked into.

* **States** — 98% of the cities lead to exactly one nearest ISO 3166-2 code. 99% of the codes found are ones CLDR has. The rest are mostly codes that have been replaced, or a level CLDR does not list, such as `GB-UKM`.

* **Agreement** — outside China the two sources give the same name for 87 to 89% of cities in the five languages. That shows they are consistent, not that either is right.

GeoNames is the other candidate. It is CC BY 4.0, and lists population, state and time zone for each city. Its data has not been sampled.

## Choosing the cities

This is the hard part, because Wikidata has no reliable list of cities.

* Entries classed as a "city" with 100,000 people or more number 4,052, and leave out Los Angeles.

* Entries classed as any human settlement number 7,654, and include Los Angeles. They still miss 1,783 of the 5,445 cities of that size in OpenStreetMap. Of those, 1,091 are in China, where OpenStreetMap tags districts and counties as cities. For 1,254 the reason is the class, and for 529 a population that is missing or lower.

The classes missed are few. Most are Chinese counties, districts and county-level cities. The rest include the special wards of Japan, and the municipalities of Spain, Brazil and Colombia, which is where Santander and Fortaleza are likely to be lost.

The settlement class also takes in much that is not a city. OpenStreetMap tags 3,902 of the 7,654 as cities. The other 3,752 include real cities, such as Hindupur and Silifke, but the commonest classes among them are the upazilas of Bangladesh, the metropolitan and urban areas of the United States, city districts in Russia, the towns of China and the wards of Japan. A metropolitan area would give a second place for a city already in the list.

### The rule

Decided by Kip on 2026-12-28. An entry is considered when it has coordinates and a population of at least 100,000, or is classed as a "big city", which Wikidata defines as 100,000 people, and has no population at all. The first line that fits decides:

1. **A city is taken.** Its class is "city", "big city", "capital city" or a kind of city, such as "city of Japan". This comes first, so that Lagos is kept though it is also classed as a metropolitan area.

2. **A part of a city, or an area around one, is dropped.** The classes are listed below.

3. **A former city of Vietnam is taken.** Vietnam's provincial cities, Đà Lạt and Hội An among them, are marked in Wikidata as abolished. That was a change of government, and people still name them.

4. **Anything else marked as dissolved or abolished is dropped.**

5. **A municipality that is a city in all but class is taken.** The classes are listed below.

6. **Any other specific kind of settlement is taken**, such as a town.

7. **A bare "human settlement" is taken only when it has a name in 20 languages or more.** The class covers Serekunda and also whole regions.

8. **Everything else is dropped.**

Words that describe a city and are not a kind of place, such as "megacity", "metropolis", "port city" and "college town", count only at step 6. Otherwise they bring in Greater Mexico City and the New York metropolitan area at step 1.

| Classes to add at step 5 | Where |
|---|---|
| County-level and subprefecture-level cities | China |
| Municipalities | Brazil, Colombia, Spain, Portugal, the Netherlands, Argentina, the Dominican Republic, Guatemala, Honduras, Nicaragua, Niger, Norway, the Philippines, Tunisia |
| Communes | France, Italy, Algeria, Madagascar, urban communes of Morocco |
| Special wards | Tokyo |
| Others | Special municipalities of Taiwan, towns in Myanmar, special-level cities of North Korea, Howrah's municipal corporation |

| Classes to drop at step 2 | Where |
|---|---|
| Quarters, neighbourhoods and city districts, with every class below them | Everywhere |
| Metropolitan areas, agglomerations and conurbations, with every class below them | Everywhere |
| Urban areas, metropolitan and micropolitan areas, townships | United States |
| Upazilas and thanas | Bangladesh |
| Towns, which are divisions of a county | China |
| Wards, other than Tokyo's special wards | Japan |
| Districts | Taiwan, Turkey, Bangkok, Vietnam |
| Communes | Burundi, Democratic Republic of the Congo |
| Metropolitan municipalities | South Africa, where the city has an entry of its own |
| Provinces | Turkey, Vietnam |

**Duplicates.** Two entries less than 40 km apart, whose English names are the same once words such as "City" and "Greater" are removed, are one city. The entry with names in more languages is kept. This merges 91, such as "Madrid city" into Madrid. It also wrongly merges the two Kansas Cities, which go in the corrections.

### What the rule gives

| Measure | Result |
|---|---|
| Cities chosen, before capitals, corrections and the 43 "big city" entries with no population | 5,363 |
| With 1,000,000 people or more | 726 |
| Of 3,810 entries outside China that OpenStreetMap tags as cities, those reached | 3,724, or 98% |
| Of 197 well-known cities, Reckon's 16 among them, those found | 197 |
| Dropped from the 7,654 settlements | 2,905 |

* **The 86 not reached** — most are provinces, regencies and municipalities that OpenStreetMap links in place of the city, such as Hatay Province. Some are real losses, for the corrections: Halifax in Canada, Gijón, Ernakulam, Secunderabad, and several Nigerian cities known to Wikidata only as local government areas.

* **China** — 687 cities are chosen. The counties, about 1,100, and the city districts, about 900, are left out.

* **Missing facts** — a city with no population in Wikidata cannot be found by this rule. Dhanbad, Gorakhpur, Nnewi and Polokwane are lost this way. Huai'an and Francistown are lost because they have no coordinates. The build task lists cities that lack either and have names in many languages, to be read by hand.

* **Country** — 37 of the chosen cities have no country code, Amsterdam and the other Dutch cities among them. Nine have two, such as Jerusalem and Yevpatoriya. The state's code gives the country where there is none, and those with two are settled by hand.

### What the build added to the rule

* **More municipalities** — those of Nicaragua, Norway, Galicia and Asturias. Without them Managua, Stavanger, Vigo and Oviedo were lost. They were found by reading every entry with 100,000 people and an article in 55 languages that the rule had left out.

* **An entry with no English name is dropped** — all eight were second entries for a city already taken.

* **The country follows the state** — where a city has no country, and where CLDR gives the place a country code of its own. Hong Kong is `HK`, where Wikidata has it in China.

### Corrections

Capitals, and every city IANA names a zone for, are taken whatever their population. A short list of additions and exclusions, written by Wikidata id with a reason for each, corrects what the rule gets wrong. The list is `data/places/corrections.tsv`. All 726 entries above 1,000,000 people were read, and the smaller ones whose names or facts looked odd. These are the kinds of thing it leaves out:

* **Wrong population** — San Pedro Zacachimalpa in Mexico, Tanke in Nigeria, and Santo Domingo in Chile. Four real cities have their population corrected instead, Veracruz among them.

* **A region or a former part** — Dagbon, Murang'a, Đồng Nai, Quilamba Quiaxi, Thủ Đức and East Berlin.

* **A second entry for one city** — Kota Semarang.

* **A district of a Turkish city** — Konak in İzmir, Çankaya in Ankara and 34 more. Wikidata calls each a town, as it does Tarsus and Kuşadası, so no class tells them apart. A town with a center of its own stays, though it is a district in law.

The other entries below 1,000,000 people have not been read one by one.

### Choices in the rule

These were decided with the rule.

* **Tokyo's special wards** — taken, since each is a municipality of its own and people name Shibuya. The wards of other Japanese cities are not.

* **China's counties and city districts** — left out. Taking them would add about 2,000 places, many of them parts of a city or rural.

* **Large towns and municipalities of the Philippines** — taken, though OpenStreetMap tags none of the municipalities as a city.

* **20 languages for a bare settlement** — a lower number adds mostly places OpenStreetMap does not call cities. A higher one loses some that it does.

The list must not be selected from OpenStreetMap, since that would probably make it a derived database under the ODbL. OpenStreetMap was used to test the rule, and no place is taken or left out because of its tag there.

## Names

* **Label** — each city's name in a language is its Wikidata label. Where there is none, Wikidata's `mul` label, meant for any language, is used, and then the English one.

* **Aliases** — these are needed, because Wikidata's label is `Bengaluru` and `Bangalore` is an alias. They cannot be taken whole: `Silicon Valley of India` is an alias of the same city. None is taken by default. The wanted ones are listed by hand in `data/places/aliases.tsv`, starting with former names still in common use.

* **Added words** — some labels name the administrative area: `New Taipei City`, `district de Heping`. Leaving districts out removes most of them. A name that ends in the word for a city, as `大阪市` does, is kept beside the shorter one people use. `Almanac.Places.Languages.shorter/3` has the rule for each language.

* **Collisions** — `Almanac.Names.collisions/2` already lists names that differ only in their accents, and applies here as it stands.

## Time zones

`tz_world` gives the zone of each city from its coordinates while the data is built, so that nobody who uses the data needs it installed. Its boundaries come from timezone-boundary-builder, whose data is under the ODbL.

Decided by Kip on 2026-12-27: the zones come from `tz_world`, and are kept in a SQLite file of their own under the ODbL.

* **The file** — it holds an IANA zone for each city, by Wikidata id. It is attached to the main file when read, so the rest of the data stays free of conditions.

* **The licence** — it covers this file and not Almanac's code. `LICENSE.md` holds the ODbL beside Almanac's own licence, with credit to OpenStreetMap and timezone-boundary-builder, and `mix.exs` lists `ODbL-1.0`. The text file the zones are built from carries the same notice. An application shipped with the file has to give the same credit, even if it never uses places, and the README says so.

* **States** — a state has its country's zone where the country has one, and otherwise the one written by hand in `Almanac.Regions`. A state that is not written there has none. Working them out from the cities was the first plan, and would have put them under the ODbL. The tests compare the clocks of the two instead.

* **`Almanac.Zones`** — the zones of its short list are written by hand, as they are now, and not copied from this file, which keeps its own list clear of the ODbL.

Taking the zones from GeoNames or from Wikidata was considered, and is not pursued.

## Matching

`resolve/2` answers with one value or `:error`. Among several thousand cities a name often means more than one place, and some, such as `Reading` and `Nice`, are ordinary words. So there are two ways in:

* **`Almanac.Places`** — a new module, for text already known to name a place, such as what follows "in". It returns every place a name can mean, the most populous first, with the country and state of each. The caller chooses, or asks the reader.

* **`Almanac.Zones`** — keeps its cautious contract, since it is offered any word of any text. Its hand-written cities become a list of Wikidata ids, each with its zone, and the names of those few cities in every language are kept in a small text file. It never reads SQLite, so it works without `exqlite`. Reckon's 16 cities join that list, and `Portland` and `Washington` stay out of it.

States in `Almanac.Zones` follow the same caution, and are written by hand too: only those with one zone, whose name is not also a country or a city in another zone.

## Storage

Decided by Kip on 2026-12-27: the places are kept in SQLite, and nothing else in Almanac is.

* **Why it suits the places** — a lookup reads only the rows it needs, so several thousand cities in every language are not held in memory. Finding every place a name can mean, the most populous first, is one query.

* **Why the other datasets stay in ETS** — their names come from CLDR through Localize, and are built for each locale when first asked for. A copy in SQLite would go stale with each release of Localize. The only data file Almanac ships is IANA's zone table, of about 20 KB.

A trial file of the 11,465 entries measured, in nine languages, is 3.9 MB, or 1.6 MB compressed. It finds a name in about 7 µs, and finds that a word is not a name in about 6 µs. That was timed from Python. `Almanac.Places.resolve/2` takes about 37 µs through `exqlite` with the finished files, 29 µs of it in SQLite, and 50 processes at once are answered about 34,000 times a second. That is with the one process and connection, so no pool is needed.

Two tables are enough:

* **`place`** — the Wikidata id, latitude, longitude, population, country and state.

* **`name`** — the locale, the folded name, the place and the name as written. Its key starts with the locale and the folded name, which is what a lookup has.

The file is opened read-only. Its connection belongs to a supervised process, which a host can put in its own supervision tree. The process always starts, and without `exqlite` it answers that the dependency is missing.

A name is stored as `Almanac.Name.fold/1` folds it, so the file has to be built again whenever `fold/1` changes. The two are released together, and the tests fold every stored name again and compare.

## Packaging

Decided by Kip on 2026-12-28: the places are part of Almanac, and `exqlite` is an optional dependency, as Calendrical is.

* **Without `exqlite`** — everything Almanac does today works as before. `Almanac.Places` answers with an error that names the missing dependency.

* **Size** — everyone who installs Almanac downloads the data, whether or not they use it. It fits what hex accepts, as measured below.

* **Files** — both SQLite files are added to `files` in `mix.exs`. They are not committed, so they come with the hex package and not with a git dependency, where `Almanac.Places` answers with an error.

### Size in every language

Measured on 2026-12-28, with every Wikidata label in a language CLDR has. Hex accepts a package of 16 MB compressed and 128 MB uncompressed.

| Cities | Every name | Compressed | Without repeats | Compressed |
|---|---|---|---|---|
| 3,902, the settlements OpenStreetMap also tags as cities | 10.6 MB | 4.2 MB | 7.2 MB | 2.5 MB |
| 7,654, every settlement | 13.8 MB | 5.4 MB | 9.6 MB | 3.3 MB |
| 10,358, with the cities the settlement class misses | 16.8 MB | 6.4 MB | 12.2 MB | 4.2 MB |

* **Without repeats** — a name that is the same as the one a lookup would fall back to is not stored. This is the form to use, and it needs the lookup to try the parent locale, then `mul`, then English.

* **What is not counted** — aliases, which are few. The coordinates, country and state were stand-ins of the usual size. The zones file adds about 0.3 MB before compression.

* **Leaving languages out** — keeping only the languages CLDR covers at its modern level saves less than a sixth, so there is no reason to.

### Names in every language

The size is not the limit, but the coverage is. Of the 3,902 cities, this many have a label of their own in each language:

| Cities with a label | All 253 languages | The 95 at CLDR's modern level |
|---|---|---|
| 90% or more | 31 | 29 |
| 50 to 90% | 24 | 20 |
| 10 to 50% | 64 | 34 |
| Under 10% | 66 | 12 |
| None | 68 | 0 |

The major languages are well covered: German, French, Spanish, Japanese, Russian, Arabic, Chinese and Hindi are all at 95% or more. Croatian is at 42%, Icelandic at 27% and Amharic at 12%. A missing name falls back to the English one, which often serves in a language written in Latin letters and does not in the others. "Every language" therefore means every language Wikidata has a name in, and the documentation has to say so.

### The alternative

A separate package, `almanac_places`, was considered. It would keep the download small and the ODbL out of Almanac, at the cost of a second release and a requirement between the two on the version of `fold/1`.

## Building the data

* A Mix task, compiled only in dev and test like `mix almanac.download_cities`, queries Wikidata and writes sorted text files. They are committed, so a build never depends on the network, and a change to them can be read in a diff.

* A second task builds the SQLite file from the text files. The file is not committed, since a diff of it says nothing. It is built before the tests and before publishing, and goes in the package.

* The first task also writes the names that `Almanac.Zones` needs.

* Queries are small and simple. Asking Wikidata's server for a city's whole chain of areas in one query timed out, and climbing one level at a time took 46 seconds for all the cities.

* Anyone can edit Wikidata, so each refresh reports what changed: cities added and removed, names changed, and coordinates or populations that moved a long way. The report is read before the files are committed.

* Tests hold a list of cities that must resolve, in several languages, with Reckon's among them.

## Tasks

* [ ] **Look into the 33 coordinates** — find out which source is wrong where they are more than 50 km apart.

### Done

* [x] **Airports, and cities in a state they once were in** — the 28 codes of `Almanac.Zones` have coordinates, and the download follows where a place was only when where it is gives no state. 2026-12-28, v0.2.1.

* [x] **States with no zone** — written from the words of IANA's `zone.tab`, for every country with several zones. The 40 without one keep two times, or are uninhabited islands IANA has no zone for. 2026-12-28, v0.2.1.

* [x] **Review and release** — published as v0.2.0. 2026-12-28.

* [x] **Drop the districts of Turkish cities** — 36, such as Konak and Çankaya. 2026-12-28.

* [x] **Give states a zone** — by hand, in `Almanac.Regions`, with 44 of them in `Almanac.Zones`. 2026-12-28.

* [x] **Move the cities of `Almanac.Zones` to ids** — 33 cities, Reckon's 16 among them, known in every language. 2026-12-28.

* [x] **Add `Almanac.Places`** — every place a name can mean, with `exqlite` optional. 2026-12-28.

* [x] **Write the build tasks** — `mix almanac.download_places` and `mix almanac.build_places`. 2026-12-28.

* [x] **Time `exqlite`** — about 37 µs for a lookup. 2026-12-28.

* [x] **Write the corrections list** — `data/places/corrections.tsv`. 2026-12-28.

* [x] **Settle the selection rule** — 5,363 cities, with Tokyo's special wards and without China's counties. 2026-12-28.

* [x] **Measure every CLDR language** — at most 6.4 MB compressed, against the 16 MB hex accepts. 2026-12-28.
