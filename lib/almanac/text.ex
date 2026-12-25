defmodule Almanac.Text do
  @moduledoc """
  Makes text safe to match names in.

  The patterns and functions that work with Unicode raise on bytes that are not
  valid UTF-8 rather than failing. The lookups here step around that, but a
  program that splits a text into words before it looks any of them up may not,
  so it can scrub the text once where it arrives.

  """

  # The character Unicode reserves for a byte that cannot be represented, and
  # what a browser or an editor shows in the same situation.
  @replacement "�"

  @doc """
  Replaces each byte that is not valid UTF-8 with U+FFFD.

  ### Arguments

  * `text` is a string. Anything else is no text at all.

  ### Returns

  * A valid string, which is `text` itself when it was valid already and `""`
    when it was not a string.

  ### Example

      iex> Almanac.Text.scrub(<<"Z", 0xFF, "rich">>)
      "Z\uFFFDrich"

  """
  @spec scrub(String.t() | term()) :: String.t()
  def scrub(text) when is_binary(text) do
    # Nearly every text is already valid, so the common case is one scan and
    # the original binary back — not a copy.
    if String.valid?(text) do
      text
    else
      text
      |> scrubbed()
      |> IO.iodata_to_binary()
    end
  end

  def scrub(_not_text) do
    ""
  end

  # One replacement character per bad byte, rather than one per maximal
  # ill-formed subsequence as the Unicode recommendation has it. The text is
  # already damaged and this only governs how it looks; what matters is that
  # the result is text.
  defp scrubbed(text) do
    case :unicode.characters_to_binary(text) do
      valid when is_binary(valid) -> valid
      {:error, valid, <<_byte, rest::binary>>} -> [valid, @replacement, scrubbed(rest)]
      {:error, valid, <<>>} -> [valid, @replacement]
      {:incomplete, valid, _rest} -> [valid, @replacement]
    end
  end
end
