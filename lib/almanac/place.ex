defmodule Almanac.Place do
  @moduledoc """
  A place a name can mean: a city, a country, a state or other part of one, or an
  airport.

  `Almanac.Places.resolve/2` answers with these.

  ### Fields

  * `:kind` is `:city`, `:territory`, `:subdivision` or `:airport`.

  * `:id` is what names the place wherever it is written: a city's Wikidata id,
    such as `"Q64"`, a territory's code, such as `:DE`, a subdivision's CLDR code,
    such as `:usca`, or an airport's IATA code, such as `"LHR"`.

  * `:name` is the name that was matched, as it is properly written.

  * `:coordinates` is `{longitude, latitude}`, in the order Astro takes them. It
    is `nil` for a territory or a subdivision.

  * `:population` is an integer, or `nil` where it is not known. It is known only
    for cities.

  * `:territories` is a list of territory codes. A city has more than one where
    Wikidata places it in more than one, and none where it has no code for it.

  * `:subdivision` is the CLDR code of the state or province a city is in, or
    `nil`. For a subdivision it is its own code, and for an airport it is `nil`.

  * `:zone` is an IANA time zone identifier, or `nil` for a territory or a
    subdivision that has several, or is not known to have one.

  """

  @enforce_keys [:kind, :id, :name]
  defstruct [
    :kind,
    :id,
    :name,
    :coordinates,
    :population,
    :subdivision,
    :zone,
    territories: []
  ]

  @type t :: %__MODULE__{
          kind: :city | :territory | :subdivision | :airport,
          id: String.t() | atom(),
          name: String.t(),
          coordinates: {longitude :: float(), latitude :: float()} | nil,
          population: non_neg_integer() | nil,
          territories: [atom()],
          subdivision: atom() | nil,
          zone: String.t() | nil
        }
end
