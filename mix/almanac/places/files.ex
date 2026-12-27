defmodule Almanac.Places.Files do
  @moduledoc """
  The text files the places data is kept in, one row to a line and its fields
  parted by tabs.

  They are committed, so that a build needs no network and a change to them can
  be read. `mix almanac.download_places` writes them and `mix
  almanac.build_places` reads them.

  """

  @doc """
  The path of one of the files.

  ### Arguments

  * `name` is a file name, such as `"cities.tsv"`.

  ### Returns

  * A path.

  """
  @spec path(String.t()) :: Path.t()
  def path(name) do
    # `data/` is not part of the application, only of its source, which is where
    # the project file is.
    Path.join([Path.dirname(Mix.Project.project_file()), "data", "places", name])
  end

  @doc """
  The rows of one of the files, without its comments.

  ### Arguments

  * `name` is a file name.

  ### Returns

  * A list of rows, each a list of strings. It is empty when there is no such
    file.

  """
  @spec read(String.t()) :: [[String.t()]]
  def read(name) do
    case File.read(path(name)) do
      {:ok, text} -> parse(text)
      {:error, _reason} -> []
    end
  end

  @doc """
  The rows of a text, without its comments.

  ### Arguments

  * `text` is the content of a file.

  ### Returns

  * A list of rows, each a list of strings.

  ### Example

      iex> Almanac.Places.Files.parse("# id\\tname\\nQ64\\tBerlin\\n")
      [["Q64", "Berlin"]]

  """
  @spec parse(String.t()) :: [[String.t()]]
  def parse(text) do
    text
    |> String.split("\n", trim: true)
    |> Enum.reject(&String.starts_with?(&1, "#"))
    |> Enum.map(&String.split(&1, "\t"))
  end

  @doc """
  Writes one of the files.

  ### Arguments

  * `name` is a file name.

  * `heading` is the text that says what the file is, without its `#`.

  * `rows` is a list of rows, each a list of values.

  ### Returns

  * `:ok`.

  """
  @spec write(String.t(), String.t(), [[String.Chars.t()]]) :: :ok
  def write(name, heading, rows) do
    write_to(path(name), heading, rows)
  end

  @doc """
  Writes a file of rows anywhere.

  ### Arguments

  * `path` is where to write it.

  * `heading` is the text that says what the file is, without its `#`.

  * `rows` is a list of rows, each a list of values.

  ### Returns

  * `:ok`.

  """
  @spec write_to(Path.t(), String.t(), [[String.Chars.t()]]) :: :ok
  def write_to(path, heading, rows) do
    comment =
      heading
      |> String.trim()
      |> String.split("\n")
      |> Enum.map(&[String.trim_trailing("# " <> &1), "\n"])

    File.write!(path, [comment, Enum.map(rows, &line/1)])
  end

  # A tab or a line break inside a value would make two of it.
  defp line(values) do
    [Enum.map_intersperse(values, "\t", &clean/1), "\n"]
  end

  defp clean(value) do
    value
    |> to_string()
    |> String.replace(~r/[\t\r\n]+/, " ")
  end
end
