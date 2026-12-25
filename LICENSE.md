# License

Copyright 2026 Kip Cole

Licensed under the Apache License, Version 2.0 (the "License"); you may not use this file except in
compliance with the License. You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software distributed under the License
is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
implied. See the License for the specific language governing permissions and limitations under the
License.

## Third-party data

### IANA Time Zone Database

`priv/iana/zone.tab` is the time zone description table from the [IANA Time Zone Database](https://www.iana.org/time-zones). It carries its own notice:

```text
# This file is in the public domain, so clarified as of
# 2009-05-17 by Arthur David Olson.
```

### Unicode CLDR

The names Almanac matches are those of the Unicode Common Locale Data Repository, which it reads through the `:localize` dependency. None of that data is included in this package. It is licensed under the [Unicode License v3](https://www.unicode.org/license.txt); see the [LICENSE.md of Localize](https://github.com/elixir-localize/localize/blob/main/LICENSE.md).
