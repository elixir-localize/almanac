defmodule Almanac.Places.Languages do
  @moduledoc """
  Which CLDR locale a name in one of Wikidata's languages is for, and which
  names a locale has without being told.

  """

  alias Almanac.Places.Store

  # The languages Wikidata names in its own way, or writes in a script the
  # locale's id does not say. Where two are for one locale, the first is taken.
  @languages [
    {"zh-hans", "zh"},
    {"zh-cn", "zh"},
    {"zh", "zh"},
    {"zh-hant", "zh-Hant"},
    {"zh-tw", "zh-Hant"},
    {"zh-hk", "zh-Hant-HK"},
    {"sr-ec", "sr"},
    {"sr", "sr"},
    {"sr-el", "sr-Latn"},
    {"nb", "no"},
    {"no", "no"},
    {"pt-br", "pt"},
    {"pt", "pt-PT"},
    {"en-gb", "en-GB"},
    {"en-ca", "en-CA"},
    {"es-419", "es-419"},
    {"fr-ca", "fr-CA"},
    {"uz-latn", "uz"},
    {"uz", "uz"},
    {"uz-cyrl", "uz-Cyrl"},
    {"kk-cyrl", "kk"},
    {"kk", "kk"},
    {"kk-arab", "kk-Arab"},
    {"yue-hant", "yue"},
    {"yue", "yue"},
    {"yue-hans", "yue-Hans"},
    {"ku-latn", "ku"},
    {"ku", "ku"},
    {"ks-arab", "ks"},
    {"ks", "ks"},
    {"ks-deva", "ks-Deva"},
    {"shi", "shi"},
    {"shi-latn", "shi-Latn"},
    {"pnb", "pa-Arab"},
    {"gom-deva", "kok"},
    {"gom", "kok"},
    {"gom-latn", "kok-Latn"},
    {"tl", "fil"},
    {"mul", "mul"}
  ]

  @locales Map.new(@languages)
  @preference @languages |> Enum.with_index() |> Map.new(fn {{from, _to}, at} -> {from, at} end)

  @doc """
  The names of one place by CLDR locale.

  ### Arguments

  * `names` is a list of `{name, language}`, the language as Wikidata has it.

  * `languages` is the set of the languages CLDR has a locale for.

  ### Returns

  * A map from a locale id to a name.

  ### Example

      iex> names = [{"Wien", "de"}, {"维也纳", "zh"}, {"Beč", "sh"}]
      iex> Almanac.Places.Languages.by_locale(names, MapSet.new(["de", "zh"]))
      %{"de" => "Wien", "zh" => "维也纳"}

  """
  @spec by_locale([{String.t(), String.t()}], MapSet.t(String.t())) :: %{String.t() => String.t()}
  def by_locale(names, languages) do
    by_locale =
      names
      |> Enum.sort_by(fn {name, language} -> {Map.get(@preference, language, 0), name} end)
      |> Enum.reduce(%{}, fn {name, language}, names ->
        put_name(names, locale(language, languages), name)
      end)

    brazilian(by_locale)
  end

  defp locale(language, languages) do
    if MapSet.member?(languages, language) do
      Map.get(@locales, language, language)
    else
      Map.get(@locales, language)
    end
  end

  defp put_name(names, nil, _name) do
    names
  end

  defp put_name(names, locale, name) do
    Map.put_new(names, locale, name)
  end

  # Wikidata's `pt` is for both countries, and few places have a `pt-br`.
  defp brazilian(%{"pt-PT" => name} = names) do
    Map.put_new(names, "pt", name)
  end

  defp brazilian(names) do
    names
  end

  @doc """
  Leaves out the names a lookup finds without them.

  A lookup reads a locale's own names and those of every locale it falls back
  to, as `Almanac.Places.Store.locales/1` lists them.

  ### Arguments

  * `names` is a map from a locale id to a name.

  ### Returns

  * A map with those names left out.

  ### Example

      iex> names = %{"en" => "Berlin", "de" => "Berlin", "fr" => "Berlin", "it" => "Berlino"}
      iex> Almanac.Places.Languages.without_repeats(names)
      %{"en" => "Berlin", "it" => "Berlino"}

  """
  @spec without_repeats(%{String.t() => String.t()}) :: %{String.t() => String.t()}
  def without_repeats(names) do
    Map.reject(names, fn {locale, name} ->
      locale
      |> Store.locales()
      |> Enum.drop_while(&(&1 != locale))
      |> Enum.drop(1)
      |> Enum.any?(&(Map.get(names, &1) == name))
    end)
  end

  @doc """
  The shorter names people use for a city whose name says that it is one.

  Osaka is `大阪市` in Wikidata and `大阪` to most who write of it.

  ### Arguments

  * `name` is a name of a city.

  * `locale` is the locale the name is in.

  * `territories` is a list of the codes of the countries the city is in.

  ### Returns

  * A list of the names, which is empty when the name says no such thing.

  ### Examples

      iex> Almanac.Places.Languages.shorter("大阪市", "ja", ["JP"])
      ["大阪"]

      iex> Almanac.Places.Languages.shorter("大阪", "ja", ["JP"])
      []

  """
  @spec shorter(String.t(), String.t(), [String.t()]) :: [String.t()]
  def shorter(name, locale, territories) do
    language = locale |> String.split("-") |> hd()

    for {languages, countries, pattern} <- shortened(),
        language in languages,
        countries == :any or Enum.any?(territories, &(&1 in countries)),
        short = String.replace(name, pattern, ""),
        short != name and String.length(short) > 1 do
      short
    end
  end

  # The languages, the countries whose cities are named so, and what is left out.
  # A Korean name that ends in `시` is a city's only in the countries that write
  # it, and elsewhere is as likely to be the end of the name.
  defp shortened do
    [
      {["ja"], :any, ~r/(特別市|市|区)$/u},
      {["zh", "yue"], :any, ~r/市$/u},
      {["ko"], ["CN", "JP", "KP", "KR", "TW"], ~r/ ?(특별자치시|특별시|직할시|광역시|시)$/u},
      {["ar"], :any, ~r/^مدينة /u},
      {["mn"], :any, ~r/ хот$/iu},
      {["en", "id", "ms", "mul"], ["ID"], ~r/^Kota /u},
      {["en", "mul"], :any, ~r/ (municipality|district|urban settlement)$/iu}
    ]
  end

  @doc """
  The languages CLDR has a locale for.

  ### Returns

  * A set of language codes.

  """
  @spec known() :: MapSet.t(String.t())
  def known do
    for locale <- Localize.all_locale_ids(), into: MapSet.new() do
      locale
      |> Atom.to_string()
      |> String.split("-")
      |> hd()
    end
  end
end
