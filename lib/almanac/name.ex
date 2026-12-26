defmodule Almanac.Name do
  @moduledoc """
  How a name a reader types is matched against a name CLDR wrote.

  Every table that is keyed by a name and every lookup into one goes through
  here, so that a key and the name looked up cannot disagree.

  `normalize/1` is what a name is stored and looked up as. `fold/1` is the
  second chance, tried only after the exact name has missed, so no name that
  matched before can stop matching.

  ## How accents are folded

  With CLDR's `Latin-ASCII` transform, and not by decomposing a name and
  dropping its combining marks. That recipe removes marks from every script, and
  the mark that makes `タ` into `ダ` is one, so Amsterdam in Japanese would
  become a different word. It also cannot reach a letter that does not
  decompose, such as `ł`, `ø` or `ß`. The transform is for the Latin script
  alone and has a rule for each of those.

  Two more are folded here, because people who write them leave them out. Greek
  is written without its accents in capitals and often in haste, so `ΑΘΗΝΑ` is
  `Αθήνα`. Russian `ё` is usually typed `е`.

  """

  @doc """
  A name as it is stored and looked up: in lower case, without the spaces
  around it or the characters nobody types.

  ### Arguments

  * `name` is a string, which need not be valid UTF-8. Anything else is no name
    at all.

  ### Returns

  * A string, which is `""` when `name` is not one.

  ### Example

      iex> Almanac.Name.normalize("  Port Moresby ")
      "port moresby"

  """
  @spec normalize(String.t() | term()) :: String.t()
  def normalize(name) when is_binary(name) do
    name
    |> drop_format_characters()
    |> String.trim()
    |> String.downcase()
  end

  def normalize(_not_a_name) do
    ""
  end

  # A caller may offer every word of a text, so this is a hot path and an ASCII
  # name takes the short way: no code point below U+0080 is a format character,
  # so there is nothing to drop. Text that is not valid UTF-8 takes it too,
  # because a Unicode pattern raises on it rather than failing.
  defp drop_format_characters(name) do
    if ascii?(name) or not String.valid?(name) do
      name
    else
      # CLDR's names carry typesetting hints a reader never types: the German
      # exemplar city for `Atlantic/Reykjavik` is `Reykja­vík`, with a soft
      # hyphen where the word may break.
      String.replace(name, ~r/\p{Cf}/u, "")
    end
  end

  @doc """
  A normalized name with its accents folded away.

  ### Arguments

  * `name` is a string, which need not be valid UTF-8. Anything else is no name
    at all.

  ### Returns

  * A string, which is `""` when `name` is not one.

  ### Examples

      iex> Almanac.Name.fold("Łódź")
      "lodz"

      iex> Almanac.Name.fold("ΑΘΗΝΑ") == Almanac.Name.fold("Αθήνα")
      true

      iex> Almanac.Name.fold("アムステルダム")
      "アムステルダム"

  """
  @spec fold(String.t() | term()) :: String.t()
  def fold(name) do
    normalized = normalize(name)

    # CLDR's `Latin-ASCII` is the identity on every printable ASCII character,
    # so a name that is already ASCII — nearly every word of an English text,
    # and this may run on each of them — skips the transform rather than paying
    # for a result equal to its input. The transform also raises rather than
    # failing on bytes that are not text, which `normalize/1` passes through.
    if ascii?(normalized) or not String.valid?(normalized) do
      normalized
    else
      normalized
      |> without_optional_marks()
      |> transformed()
    end
  end

  # The marks that writers of Greek and Russian leave out, and no others: `й` is
  # `и` and a mark, and is a different letter. A capital sigma is lowered to `σ`
  # wherever it stands, where a word written in small letters ends in `ς`.
  defp without_optional_marks(normalized) do
    normalized
    |> String.normalize(:nfd)
    |> String.replace(~r/(?<=\p{Greek})\p{Mn}+|(?<=е)\x{0308}/u, "")
    |> String.replace("ς", "σ")
    |> String.normalize(:nfc)
  end

  # CLDR's own rule for writing a Latin name in ASCII, rather than the recipe
  # everybody reaches for. `NFD; [:Nonspacing Mark:] Remove; NFC` removes a
  # mark wherever it sits, and dakuten, handakuten, Devanagari nukta, Arabic
  # shadda and Hebrew dagesh are all nonspacing marks — so `アムステルダム`
  # becomes a word that is not Amsterdam. `Latin-ASCII` is for Latin alone,
  # and it also folds the letters a decomposition cannot reach: `ł`, `ø`, `ß`,
  # `æ`, and the curly apostrophe CLDR writes in 26 of our city names.
  #
  # `Unicode.Transform.transform/2` resolves the transform by name on each
  # call, which costs about 6 µs against 1 µs for the generated module behind
  # it. The ASCII test above keeps it off the hot path, so the supported API is
  # worth the difference.
  defp transformed(normalized) do
    case Unicode.Transform.transform(normalized, from: :latin, to: :ascii) do
      {:ok, folded} -> folded
      {:error, _reason} -> normalized
    end
  end

  @doc """
  A table of names, keyed instead by each name with its accents folded away.

  ### Arguments

  * `table` is a map from a normalized name to its value.

  ### Returns

  * A map from a folded name to its value. Of two names that fold to one, the
    first in sort order has it. `Almanac.Names.collisions/2` lists them.

  ### Example

      iex> Almanac.Name.folded_index(%{"bogotá" => "America/Bogota"})
      %{"bogota" => "America/Bogota"}

  """
  @spec folded_index(%{optional(String.t()) => value}) :: %{optional(String.t()) => value}
        when value: term()
  def folded_index(table) do
    # Built from a table of exact names, and read only after the exact name
    # has missed. Few names fold to one: Slovak's `st` and `št`, Wednesday and
    # Thursday, are two. The first by name wins, and both exact spellings still
    # reach their own.
    table
    |> Enum.sort()
    |> Enum.reduce(%{}, fn {name, value}, index ->
      Map.put_new(index, fold(name), value)
    end)
  end

  defp ascii?(name) do
    byte_size(name) == String.length(name)
  end
end
