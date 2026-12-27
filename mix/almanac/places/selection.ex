defmodule Almanac.Places.Selection do
  @moduledoc """
  Which entries of Wikidata are cities.

  Wikidata has no list of cities. It has classes, and an entry is often in
  several: Lagos is a city and a metropolitan area, and so is the area around New
  York. `decide/2` reads them in the order `plans/places.md` gives, against the
  classes written down in `data/places/classes.tsv`.

  """

  # A bare "human settlement" is a city when people elsewhere have a name for it.
  # The class is as often a region or a quarter.
  @languages_of_a_known_place 20

  # Two entries of one name this near are one city, in kilometres.
  @same_city 40

  @earth_radius 6371

  # What an entry's English name may add to the name of its city.
  @qualifiers ~r/\b(city of|municipality of|greater|metropolitan|municipality|city|district|town|urban area|urban settlement|department|kota|proper)\b/u

  @typedoc "Sets of class ids, by the part each plays in the rule."
  @type classes :: %{atom() => MapSet.t(String.t())}

  @typedoc "What the rule asks of an entry."
  @type entry :: %{
          required(:classes) => [String.t()],
          required(:abolished) => boolean(),
          required(:languages) => non_neg_integer(),
          optional(atom()) => term()
        }

  @typedoc "Why an entry is a city, or why it is not."
  @type verdict ::
          {:city, :city | :abolished_city | :municipality | :settlement | :known_settlement}
          | {:not_a_city, :part | :abolished | :unknown_settlement | :other}

  @doc """
  The sets of classes the rule reads.

  ### Arguments

  * `rows` are the rows of `classes.tsv`.

  * `below` is a map from a class to every class below it, itself included, for
    those the file marks `below`.

  ### Returns

  * A map of sets.

  """
  @spec classes([[String.t()]], %{String.t() => [String.t()]}) :: classes()
  def classes(rows, below) do
    named = &named(&1, rows, below)

    part = MapSet.difference(named.("part"), named.("not_part"))
    description = named.("description")
    settlement = MapSet.difference(named.("settlement"), part)

    %{
      city:
        named.("city")
        |> MapSet.difference(part)
        |> MapSet.difference(description),
      part: part,
      abolished_city: named.("abolished_city"),
      municipality: named.("municipality"),
      settlement: MapSet.difference(settlement, named.("bare")),
      bare: MapSet.intersection(settlement, named.("bare"))
    }
  end

  defp named(kind, rows, below) do
    for [^kind, scope, id | _name] <- rows,
        class <- in_scope(scope, id, below),
        into: MapSet.new() do
      class
    end
  end

  defp in_scope("below", id, below) do
    Map.fetch!(below, id)
  end

  defp in_scope("only", id, _below) do
    [id]
  end

  @doc """
  Whether an entry is a city, and by which line of the rule.

  ### Arguments

  * `entry` is a map with the entry's `:classes`, whether it is `:abolished`, and
    the number of `:languages` it has a name in.

  * `classes` is what `classes/2` answers.

  ### Returns

  * `{:city, reason}`, or

  * `{:not_a_city, reason}`.

  """
  @spec decide(entry(), classes()) :: verdict()
  def decide(entry, classes) do
    cond do
      in?(entry, classes.city) -> {:city, :city}
      in?(entry, classes.part) -> {:not_a_city, :part}
      in?(entry, classes.abolished_city) -> {:city, :abolished_city}
      entry.abolished -> {:not_a_city, :abolished}
      in?(entry, classes.municipality) -> {:city, :municipality}
      in?(entry, classes.settlement) -> {:city, :settlement}
      true -> bare(entry, classes)
    end
  end

  defp bare(entry, classes) do
    if in?(entry, classes.bare) do
      known(entry.languages)
    else
      {:not_a_city, :other}
    end
  end

  defp known(languages) when languages >= @languages_of_a_known_place do
    {:city, :known_settlement}
  end

  defp known(_languages) do
    {:not_a_city, :unknown_settlement}
  end

  defp in?(entry, set) do
    Enum.any?(entry.classes, &MapSet.member?(set, &1))
  end

  @doc """
  Merges the entries that are second entries for one city.

  Two are when their English names agree once words such as "City" are taken
  off, and they are near each other. The one with a name in more languages stays.

  ### Arguments

  * `entries` is a list of maps with an `:id`, an `:english` name or `nil`, the
    number of `:languages`, and `:coordinates` as `{latitude, longitude}`.

  * `distinct` is a list of the ids that are never merged into another.

  ### Returns

  * `{entries, merged}`, where `merged` is a list of `{id, into}`.

  """
  @spec merge([map()], [String.t()]) :: {[map()], [{String.t(), String.t()}]}
  def merge(entries, distinct) do
    {kept, merged} =
      entries
      |> Enum.sort_by(&{-&1.languages, &1.id})
      |> Enum.reduce({%{}, []}, &merge_entry(&1, &2, distinct))

    {kept |> Map.values() |> List.flatten(), merged}
  end

  defp merge_entry(entry, {kept, merged}, distinct) do
    key = plain_name(entry)
    neighbours = Map.get(kept, key, [])
    same = Enum.find(neighbours, &same_city?(entry, &1, distinct))

    if is_nil(same) do
      {Map.put(kept, key, [entry | neighbours]), merged}
    else
      {kept, [{entry.id, same.id} | merged]}
    end
  end

  defp same_city?(entry, other, distinct) do
    entry.id not in distinct and distance(entry.coordinates, other.coordinates) < @same_city
  end

  # An entry with no English name is like no other.
  defp plain_name(%{english: nil, id: id}) do
    id
  end

  defp plain_name(%{english: english, id: id}) do
    plain =
      english
      |> String.downcase()
      |> String.replace(@qualifiers, "")
      |> String.replace(~r/[^\p{L}\p{N}]+/u, "")

    if plain == "" do
      id
    else
      plain
    end
  end

  @doc """
  The distance between two points on the Earth.

  ### Arguments

  * `from` and `to` are each `{latitude, longitude}`, in degrees.

  ### Returns

  * The distance in kilometres.

  ### Example

      iex> round(Almanac.Places.Selection.distance({52.52, 13.41}, {48.86, 2.35}))
      878

  """
  @spec distance({number(), number()}, {number(), number()}) :: float()
  def distance({from_latitude, from_longitude}, {to_latitude, to_longitude}) do
    from = radians(from_latitude)
    to = radians(to_latitude)
    half_latitude = :math.sin((to - from) / 2)
    half_longitude = :math.sin(radians(to_longitude - from_longitude) / 2)

    square =
      half_latitude * half_latitude +
        :math.cos(from) * :math.cos(to) * half_longitude * half_longitude

    2 * @earth_radius * :math.asin(min(1.0, :math.sqrt(square)))
  end

  defp radians(degrees) do
    degrees * :math.pi() / 180
  end
end
