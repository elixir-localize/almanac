defmodule Almanac.Regions do
  @moduledoc """
  The countries, and their states and provinces, that a name can mean.

  `Almanac.Places` answers with these beside its cities. Their names are CLDR's,
  read through Localize, and kept in `Almanac.Table` as every other dataset's
  are. A name can mean several, so its row is a list.

  ## Which time zone a state keeps

  That of its country, where the country has one. For the countries that have
  several, the states that keep one time throughout are written here by hand. A
  state that has no zone keeps more than one time, as Texas does, or is an
  uninhabited island that IANA has no zone for, as Jarvis Island is.

  """

  @behaviour Almanac.Table

  alias Almanac.{Cities, Locales, Name, Place, Table}
  alias Localize.DateTime.Timezone
  alias Localize.Territory
  alias Localize.Territory.Subdivision

  # The zones are those of IANA's own table, `priv/iana/zone.tab`, which says in
  # words what each is for. They are not worked out from where the cities are: that
  # comes from OpenStreetMap, whose license this module is to be free of.
  #
  # A state goes in only when the same clock serves all of it, whether by one zone
  # or by two that agree. Florida, Kansas and Texas are among those that do not, and
  # Arizona's Navajo Nation changes its clocks where the rest of Arizona does not.
  # Pernambuco and Valparaíso each have far islands on another time.
  @zones %{
    # United States.
    "America/New_York" => ~w(
      usct usdc usde usga usma usmd usme usnc usnh usnj usny usoh uspa usri ussc usva
      usvt uswv
    )a,
    "America/Chicago" => ~w(usal usar usia usil usla usmn usmo usms usok uswi)a,
    "America/Denver" => ~w(usco usmt usnm usut uswy)a,
    "America/Los_Angeles" => ~w(usca uswa)a,
    "Pacific/Honolulu" => ~w(ushi)a,
    "Pacific/Midway" => ~w(um71)a,
    "Pacific/Wake" => ~w(um79)a,
    # Canada.
    "America/Edmonton" => ~w(caab cant)a,
    "America/Winnipeg" => ~w(camb)a,
    "America/Moncton" => ~w(canb)a,
    "America/Halifax" => ~w(cans cape)a,
    "America/Regina" => ~w(cask)a,
    "America/Whitehorse" => ~w(cayt)a,
    # Mexico.
    "America/Mexico_City" => ~w(
      mxagu mxchp mxcmx mxcol mxgro mxgua mxhid mxjal mxmex mxmic mxmor mxoax mxpue
      mxque mxslp mxtab mxtla mxver mxzac
    )a,
    "America/Cancun" => ~w(mxroo)a,
    "America/Merida" => ~w(mxcam mxyuc)a,
    "America/Monterrey" => ~w(mxdur)a,
    "America/Mazatlan" => ~w(mxbcs mxsin)a,
    "America/Hermosillo" => ~w(mxson)a,
    "America/Tijuana" => ~w(mxbcn)a,
    # Brazil.
    "America/Sao_Paulo" => ~w(brdf bres brgo brmg brpr brrj brrs brsc brsp)a,
    "America/Bahia" => ~w(brba)a,
    "America/Fortaleza" => ~w(brce brma brpb brpi brrn)a,
    "America/Maceio" => ~w(bral brse)a,
    "America/Belem" => ~w(brap brpa)a,
    "America/Araguaina" => ~w(brto)a,
    "America/Campo_Grande" => ~w(brms)a,
    "America/Cuiaba" => ~w(brmt)a,
    "America/Porto_Velho" => ~w(brro)a,
    "America/Boa_Vista" => ~w(brrr)a,
    "America/Rio_Branco" => ~w(brac)a,
    # Argentina.
    "America/Argentina/Buenos_Aires" => ~w(arb arc)a,
    "America/Argentina/Cordoba" => ~w(are arg arh arn arp ars arw arx)a,
    "America/Argentina/Salta" => ~w(ara arl arq arr)a,
    "America/Argentina/Jujuy" => ~w(ary)a,
    "America/Argentina/Tucuman" => ~w(art)a,
    "America/Argentina/Catamarca" => ~w(ark aru)a,
    "America/Argentina/La_Rioja" => ~w(arf)a,
    "America/Argentina/San_Juan" => ~w(arj)a,
    "America/Argentina/Mendoza" => ~w(arm)a,
    "America/Argentina/San_Luis" => ~w(ard)a,
    "America/Argentina/Rio_Gallegos" => ~w(arz)a,
    "America/Argentina/Ushuaia" => ~w(arv)a,
    # Chile, Ecuador and Greenland.
    "America/Coyhaique" => ~w(clai)a,
    "America/Punta_Arenas" => ~w(clma)a,
    "Pacific/Galapagos" => ~w(ecw)a,
    "America/Nuuk" => ~w(glku glqe glqt glsm)a,
    # Russia.
    "Europe/Kaliningrad" => ~w(rukgd)a,
    "Europe/Moscow" => ~w(
      ruad ruark rubel rubry ruce rucu ruda ruin ruiva rukb rukc rukda rukl ruklu ruko
      rukos rukr rukrs rulen rulip rume rumo rumos rumow rumur runen rungr runiz ruorl
      rupnz rupsk ruros rurya ruse rusmo ruspe rusta ruta rutam rutul rutve ruvla ruvlg
      ruvor ruyar
    )a,
    "Europe/Kirov" => ~w(rukir)a,
    "Europe/Volgograd" => ~w(ruvgg)a,
    "Europe/Astrakhan" => ~w(ruast)a,
    "Europe/Saratov" => ~w(rusar)a,
    "Europe/Ulyanovsk" => ~w(ruuly)a,
    "Europe/Samara" => ~w(rusam ruud)a,
    "Asia/Yekaterinburg" => ~w(ruba ruche rukgn rukhm ruore ruper rusve rutyu ruyan)a,
    "Asia/Omsk" => ~w(ruoms)a,
    "Asia/Novosibirsk" => ~w(runvs)a,
    "Asia/Barnaul" => ~w(rual rualt)a,
    "Asia/Tomsk" => ~w(rutom)a,
    "Asia/Novokuznetsk" => ~w(rukem)a,
    "Asia/Krasnoyarsk" => ~w(rukk rukya ruty)a,
    "Asia/Irkutsk" => ~w(rubu ruirk)a,
    "Asia/Chita" => ~w(ruzab)a,
    "Asia/Yakutsk" => ~w(ruamu)a,
    "Asia/Vladivostok" => ~w(rukha rupri ruyev)a,
    "Asia/Magadan" => ~w(rumag)a,
    "Asia/Sakhalin" => ~w(rusak)a,
    "Asia/Kamchatka" => ~w(rukam)a,
    "Asia/Anadyr" => ~w(ruchu)a,
    # The rest of Europe.
    "Europe/Simferopol" => ~w(ua40 ua43)a,
    "Atlantic/Canary" => ~w(escn esgc estf)a,
    "Atlantic/Azores" => ~w(pt20)a,
    "Atlantic/Madeira" => ~w(pt30)a,
    "Asia/Famagusta" => ~w(cy04 cy06)a,
    # The rest of Asia.
    "Asia/Jakarta" => ~w(idjw idsm)a,
    "Asia/Pontianak" => ~w(idkb idkt)a,
    "Asia/Makassar" => ~w(idki idks idku idnu idsl)a,
    "Asia/Jayapura" => ~w(idml idpp)a,
    "Asia/Kuching" => ~w(my12 my13 my15)a,
    "Asia/Qyzylorda" => ~w(kz43)a,
    "Asia/Qostanay" => ~w(kz39)a,
    "Asia/Aqtobe" => ~w(kz15)a,
    "Asia/Aqtau" => ~w(kz47)a,
    "Asia/Atyrau" => ~w(kz23)a,
    "Asia/Oral" => ~w(kz27)a,
    "Asia/Hovd" => ~w(mn043 mn046 mn071)a,
    "Asia/Gaza" => ~w(psdeb psgza pskys psngz psrfh)a,
    "Asia/Samarkand" => ~w(uzbu uznw uzqa uzqr uzsa uzsu uzxo)a,
    # The Democratic Republic of the Congo.
    "Africa/Kinshasa" => ~w(cdbc cdeq cdkg cdkl cdkn cdmn cdmo cdnu cdsu cdtu)a,
    "Africa/Lubumbashi" => ~w(
      cdbu cdhk cdhl cdhu cdit cdkc cdke cdks cdlo cdlu cdma cdnk cdsa cdsk cdta cdto
    )a,
    # Australia and the Pacific.
    "Australia/Sydney" => ~w(auact)a,
    "Australia/Darwin" => ~w(aunt)a,
    "Australia/Adelaide" => ~w(ausa)a,
    "Australia/Hobart" => ~w(autas)a,
    "Australia/Melbourne" => ~w(auvic)a,
    "Australia/Perth" => ~w(auwa)a,
    "Australia/Brisbane" => ~w(auqld)a,
    "Pacific/Chatham" => ~w(nzcit)a,
    "Pacific/Bougainville" => ~w(pgnsb)a,
    "Pacific/Chuuk" => ~w(fmtrk fmyap)a,
    "Pacific/Pohnpei" => ~w(fmpni)a,
    "Pacific/Kosrae" => ~w(fmksa)a,
    "Pacific/Tarawa" => ~w(kig)a,
    "Pacific/Kanton" => ~w(kip)a,
    "Pacific/Kiritimati" => ~w(kil)a,
    "Pacific/Majuro" => ~w(mht)a,
    "Pacific/Kwajalein" => ~w(mhl)a
  }

  # Countries most of whose states keep one zone, and the states that have none.
  # Those that keep another are in `@zones`, which is read first.
  @mostly_one_zone %{
    CL: {"America/Santiago", [:clvs]},
    CN: {"Asia/Shanghai", [:cnxj]},
    CY: {"Asia/Nicosia", []},
    DE: {"Europe/Berlin", []},
    EC: {"America/Guayaquil", []},
    ES: {"Europe/Madrid", []},
    KZ: {"Asia/Almaty", []},
    MN: {"Asia/Ulaanbaatar", []},
    MY: {"Asia/Kuala_Lumpur", []},
    NZ: {"Pacific/Auckland", []},
    PG: {"Pacific/Port_Moresby", []},
    PS: {"Asia/Hebron", []},
    PT: {"Europe/Lisbon", []},
    UA: {"Europe/Kyiv", []},
    UZ: {"Asia/Tashkent", []}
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

  # What CLDR calls a country: its name, the one for where there is little room,
  # as `UK` is, and another it goes by, as Turkey is. Most have the first alone.
  @styles [:standard, :short, :variant]

  # Short names CLDR has not, or writes without the stops. Read in every locale.
  @abbreviations [{"USA", :US}, {"U.S.", :US}, {"U.S.A.", :US}, {"U.K.", :GB}]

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
  def zone(subdivision) do
    zone(subdivision, above())
  end

  defp zone(subdivision, _above) when is_map_key(@state_zones, subdivision) do
    Map.fetch(@state_zones, subdivision)
  end

  # A state within another has the other's zone, as Bali has that of the islands
  # CLDR lists it under.
  defp zone(subdivision, above) do
    higher = Map.get(above, subdivision)

    if is_map_key(above, higher) do
      zone(higher, above)
    else
      zone_within(subdivision, territory(subdivision, above))
    end
  end

  defp zone_within(_state, nil) do
    :error
  end

  defp zone_within(state, country) when is_map_key(@mostly_one_zone, country) do
    {zone, without} = Map.fetch!(@mostly_one_zone, country)

    if state in without do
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
    names = Enum.uniq(territories(locale_id) ++ territories(:en) ++ abbreviations())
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
        style <- @styles,
        {:ok, name} <- [Territory.display_name(territory, locale: locale_id, style: style)] do
      country(territory, name)
    end
  end

  defp abbreviations do
    for {name, territory} <- @abbreviations do
      country(territory, name)
    end
  end

  defp subdivisions(locale_id) do
    names = state_names(locale_id)

    above = above()

    for state <- Map.keys(above), name = Map.get(names, state), not is_nil(name) do
      state_place(state, Map.get(@countries_too, state), name, above)
    end
  end

  defp state_place(state, nil, name, above) do
    %Place{
      kind: :subdivision,
      id: state,
      name: name,
      subdivision: state,
      territories: [territory(state, above)],
      zone: value(zone(state, above))
    }
  end

  # A place with both codes is here once, as the country, by either of its names:
  # CLDR has "Hong Kong SAR China" for the one and "Hong Kong" for the other.
  defp state_place(_state, territory, name, _above) do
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
