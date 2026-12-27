defmodule Almanac.Regions do
  @moduledoc """
  The countries, and their states and provinces, that a name can mean.

  `Almanac.Places` answers with these beside its cities. Their names are CLDR's,
  read through Localize, and kept in `Almanac.Table` as every other dataset's
  are. A name can mean several, so its row is a list.

  ## Which time zone a state keeps

  That of its country, where the country has one. For the countries that have
  several, the states that keep one zone throughout are written here by hand. A
  state that is not among them has no zone, either because it keeps two, as
  Texas does, or because nobody has yet written it down.

  """

  @behaviour Almanac.Table

  alias Almanac.{Cities, Locales, Name, Place, Table}
  alias Localize.DateTime.Timezone
  alias Localize.Territory
  alias Localize.Territory.Subdivision

  # A state goes in only when all of it keeps the one zone. Florida, Kansas and
  # Texas are among those that do not, and Arizona's Navajo Nation changes its
  # clocks where the rest of Arizona does not.
  @zones %{
    "America/New_York" => [
      :usct,
      :usdc,
      :usde,
      :usga,
      :usma,
      :usmd,
      :usme,
      :usnc,
      :usnh,
      :usnj,
      :usny,
      :usoh,
      :uspa,
      :usri,
      :ussc,
      :usva,
      :usvt,
      :uswv
    ],
    "America/Chicago" => [
      :usal,
      :usar,
      :usia,
      :usil,
      :usla,
      :usmn,
      :usmo,
      :usms,
      :usok,
      :uswi
    ],
    "America/Denver" => [:usco, :usmt, :usnm, :usut, :uswy],
    "America/Los_Angeles" => [:usca, :uswa],
    "Pacific/Honolulu" => [:ushi],
    "America/Edmonton" => [:caab],
    "America/Winnipeg" => [:camb],
    "America/Moncton" => [:canb],
    "America/Halifax" => [:cans, :cape],
    "Australia/Sydney" => [:auact],
    "Australia/Darwin" => [:aunt],
    "Australia/Adelaide" => [:ausa],
    "Australia/Hobart" => [:autas],
    "Australia/Melbourne" => [:auvic],
    "Australia/Perth" => [:auwa],
    "Australia/Brisbane" => [:auqld],
    "America/Sao_Paulo" => [:brdf, :bres, :brgo, :brmg, :brpr, :brrj, :brrs, :brsc, :brsp],
    "America/Bahia" => [:brba]
  }

  # Countries that have a second zone in a few places alone, and those places.
  @mostly_one_zone %{
    CN: {"Asia/Shanghai", [:cnxj]},
    DE: {"Europe/Berlin", []},
    ES: {"Europe/Madrid", [:escn, :esgc, :estf]},
    NZ: {"Pacific/Auckland", [:nzcit]},
    PT: {"Europe/Lisbon", [:pt20, :pt30]}
  }

  # Places ISO gives a code as a country, and another as a part of one.
  @countries_too %{
    cnhk: :HK,
    cnmo: :MO,
    cntw: :TW,
    fi01: :AX,
    fr971: :GP,
    fr972: :MQ,
    fr973: :GF,
    fr974: :RE,
    fr976: :YT,
    frbl: :BL,
    frmf: :MF,
    frnc: :NC,
    frpf: :PF,
    frpm: :PM,
    frtf: :TF,
    frwf: :WF,
    nlaw: :AW,
    nlcw: :CW,
    nlsx: :SX,
    usas: :AS,
    usgu: :GU,
    usmp: :MP,
    uspr: :PR,
    usum: :UM,
    usvi: :VI
  }

  # Parts of a country ISO has together under a code of their own.
  @within %{nlbq1: :BQ, nlbq2: :BQ, nlbq3: :BQ, no21: :SJ, no22: :SJ}

  @territories Map.merge(@countries_too, @within)

  @state_zones for {zone, states} <- @zones, state <- states, into: %{}, do: {state, zone}

  @doc """
  The countries and states a name can mean.

  ### Arguments

  * `name` is a name as somebody typed it.

  * `locale` is the locale it is written in. English names are read in every
    locale.

  ### Returns

  * A list of `t:Almanac.Place.t/0`, countries before states.

  ### Example

      iex> for place <- Almanac.Regions.find("Georgia", :en), do: place.id
      [:GE, :usga]

  """
  @spec find(String.t(), Locales.locale()) :: [Place.t()]
  def find(name, locale) do
    case Table.fetch(__MODULE__, locale, {:folded, Name.fold(name)}) do
      {:ok, places} -> places
      :error -> []
    end
  end

  @doc """
  The length of the longest name in a locale, in characters.

  ### Arguments

  * `locale` is the locale the name is written in.

  ### Returns

  * An integer.

  """
  @spec maximum_length(Locales.locale()) :: non_neg_integer()
  def maximum_length(locale) do
    {:ok, length} = Table.fetch(__MODULE__, locale, :maximum_length)
    length
  end

  @doc """
  The time zone all of a state keeps.

  ### Arguments

  * `subdivision` is a CLDR subdivision code, such as `:usca`.

  ### Returns

  * `{:ok, identifier}` where `identifier` is an IANA zone identifier, or

  * `:error` when the state has several, or is not known to have one.

  ### Examples

      iex> Almanac.Regions.zone(:usca)
      {:ok, "America/Los_Angeles"}

      iex> Almanac.Regions.zone(:ustx)
      :error

  """
  @spec zone(atom()) :: {:ok, String.t()} | :error
  def zone(subdivision) when is_map_key(@state_zones, subdivision) do
    Map.fetch(@state_zones, subdivision)
  end

  def zone(subdivision) do
    case territory(subdivision) do
      nil -> :error
      country -> zone_within(subdivision, country)
    end
  end

  defp zone_within(state, _country) when is_map_key(@state_zones, state) do
    Map.fetch(@state_zones, state)
  end

  defp zone_within(state, country) when is_map_key(@mostly_one_zone, country) do
    {zone, elsewhere} = Map.fetch!(@mostly_one_zone, country)

    if state in elsewhere do
      :error
    else
      {:ok, zone}
    end
  end

  defp zone_within(_state, country) do
    country_zone(country)
  end

  # The one zone a country has. CLDR lists a zone's older names with it, and
  # IANA's own table has the current one.
  defp country_zone(country) do
    case Timezone.timezones_for_territory(country) do
      {:ok, [%{aliases: names}]} -> current(names)
      _none_or_several -> :error
    end
  end

  defp current(names) do
    case Enum.find(names, &(&1 in Cities.zones())) do
      nil -> :error
      zone -> {:ok, zone}
    end
  end

  @doc """
  The country a state is in.

  ### Arguments

  * `subdivision` is a CLDR subdivision code, such as `:usca`.

  ### Returns

  * A territory code, or

  * `nil` when the state is not known.

  ### Examples

      iex> Almanac.Regions.territory(:usca)
      :US

      iex> Almanac.Regions.territory(:esb)
      :ES

      iex> Almanac.Regions.territory(:cnhk)
      :HK

  """
  @spec territory(atom()) :: atom() | nil
  def territory(subdivision) when is_map_key(@territories, subdivision) do
    Map.fetch!(@territories, subdivision)
  end

  def territory(subdivision) do
    territory(subdivision, above())
  end

  defp territory(subdivision, _above) when is_map_key(@territories, subdivision) do
    Map.fetch!(@territories, subdivision)
  end

  defp territory(subdivision, above) do
    case Map.fetch(above, subdivision) do
      {:ok, code} -> top(code, above)
      :error -> written_country(subdivision)
    end
  end

  # What each state is listed under. That can be another state: Barcelona is under
  # Catalonia, and Catalonia under Spain.
  defp above do
    for {above, states} <- Localize.SupplementalData.territory_subdivisions(),
        state <- states,
        into: %{} do
      {state, above}
    end
  end

  defp top(code, above) do
    case Map.fetch(above, code) do
      {:ok, higher} -> top(higher, above)
      :error -> code
    end
  end

  # CLDR names some states ISO has replaced, and puts them in no country. The
  # first two letters of a code are its country's.
  defp written_country(code) do
    if match?({:ok, _name}, Subdivision.display_name(code, locale: :en)) do
      prefix = code |> Atom.to_string() |> String.slice(0, 2) |> String.upcase()
      Enum.find(Territory.individual_territories(), &(Atom.to_string(&1) == prefix))
    end
  end

  @doc """
  The code of a country or a state that is written in a file as text.

  It makes no atom of the text, but looks for the one CLDR has.

  ### Arguments

  * `text` is the code as a string.

  ### Returns

  * `{:ok, code}`, or

  * `:error` when CLDR has no such country or state.

  ### Examples

      iex> Almanac.Regions.code("usca")
      {:ok, :usca}

      iex> Almanac.Regions.code("nowhere")
      :error

  """
  @spec code(String.t()) :: {:ok, atom()} | :error
  def code(text) do
    Table.fetch(__MODULE__, :en, {:code, text})
  end

  @doc false
  @impl Table
  def rows(locale_id) do
    names = Enum.uniq(territories(locale_id) ++ territories(:en))
    states = Enum.uniq(subdivisions(locale_id) ++ subdivisions(:en))

    found =
      (names ++ states)
      |> Enum.group_by(&Name.fold(&1.name))
      |> Map.new(fn {folded, places} -> {folded, Enum.uniq_by(places, & &1.id)} end)

    longest =
      found
      |> Enum.flat_map(fn {folded, places} -> [folded | Enum.map(places, & &1.name)] end)
      |> Enum.map(&String.length/1)
      |> Enum.max(fn -> 0 end)

    rows = for {folded, places} <- found, do: {{:folded, folded}, places}
    [{:maximum_length, longest} | codes(locale_id)] ++ rows
  end

  # They are the same in every locale, so they are kept with one.
  defp codes(:en) do
    for code <- Territory.individual_territories() ++ Map.keys(state_names(:en)) do
      {{:code, Atom.to_string(code)}, code}
    end
  end

  defp codes(_locale_id) do
    []
  end

  defp territories(locale_id) do
    for territory <- Territory.individual_territories(),
        {:ok, name} <- [Territory.display_name(territory, locale: locale_id)] do
      country(territory, name)
    end
  end

  defp subdivisions(locale_id) do
    names = state_names(locale_id)

    above = above()

    for state <- Map.keys(above), name = Map.get(names, state), not is_nil(name) do
      state_place(state, Map.get(@countries_too, state), territory(state, above), name)
    end
  end

  defp state_place(state, nil, country, name) do
    %Place{
      kind: :subdivision,
      id: state,
      name: name,
      subdivision: state,
      territories: [country],
      zone: value(zone_within(state, country))
    }
  end

  # A place with both codes is here once, as the country, by either of its names:
  # CLDR has "Hong Kong SAR China" for the one and "Hong Kong" for the other.
  defp state_place(_state, territory, _country, name) do
    country(territory, name)
  end

  defp country(territory, name) do
    %Place{
      kind: :territory,
      id: territory,
      name: name,
      territories: [territory],
      zone: value(country_zone(territory))
    }
  end

  defp state_names(locale_id) do
    case Subdivision.subdivision_names_for(locale: locale_id) do
      {:ok, names} -> names
      {:error, _reason} -> %{}
    end
  end

  defp value({:ok, value}) do
    value
  end

  defp value(:error) do
    nil
  end
end
