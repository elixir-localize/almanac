import Config

# For Almanac's own development and tests. The configuration of a dependency is
# not read, so none of this reaches an application that uses Almanac.
config :localize,
  default_locale: :en,
  supported_locales: [:en, :"en-AU", :"en-GB", :de, :fr, :es, :it, :ja],
  allow_runtime_locale_download: true

if config_env() in [:dev, :test] do
  config :elixir, :time_zone_database, Tz.TimeZoneDatabase
end
