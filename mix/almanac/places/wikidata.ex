defmodule Almanac.Places.Wikidata do
  @moduledoc """
  Asks Wikidata's query service what the places data needs.

  Every query is small and simple. One that follows a city's whole chain of
  areas times out, so a chain is climbed a level at a time.

  """

  @service "https://query.wikidata.org/sparql"

  # The service asks its users to run no more than five at a time.
  @at_once 4

  @entity "http://www.wikidata.org/entity/"

  @typedoc "One answer: the value of each variable that has one."
  @type row :: %{String.t() => String.t() | {String.t(), language :: String.t()}}

  @doc """
  Runs a query about each of many entries, some entries at a time.

  ### Arguments

  * `ids` is a list of entry ids.

  * `size` is how many to ask about at once.

  * `pattern` is the query. `%ids%` in it stands for the entries.

  ### Returns

  * A list of rows. It raises a `Mix.Error` when a query fails, since data with
    a hole in it is worse than none.

  """
  @spec about([String.t()], pos_integer(), String.t()) :: [row()]
  def about(ids, size, pattern) do
    ids
    |> Enum.uniq()
    |> Enum.sort()
    |> Enum.chunk_every(size)
    |> Enum.map(fn ids ->
      String.replace(pattern, "%ids%", Enum.map_join(ids, " ", &("wd:" <> &1)))
    end)
    |> all()
  end

  @doc """
  Runs several queries.

  ### Arguments

  * `queries` is a list of queries.

  ### Returns

  * A list of the rows of them all. It raises a `Mix.Error` when one fails.

  """
  @spec all([String.t()]) :: [row()]
  def all(queries) do
    queries
    |> Task.async_stream(&run/1, max_concurrency: @at_once, timeout: :infinity)
    |> Enum.flat_map(fn {:ok, rows} -> rows end)
  end

  defp run(query) do
    options = [
      form: [query: query],
      headers: [accept: "application/sparql-results+json", user_agent: "city-data/1.0"],
      retry: :transient,
      max_retries: 5,
      receive_timeout: 65_000,
      decode_body: false
    ]

    case Req.post(@service, options) do
      {:ok, %Req.Response{status: 200, body: body}} -> rows(body)
      {:ok, %Req.Response{status: status}} -> Mix.raise("Wikidata answered #{status}")
      {:error, exception} -> Mix.raise("Wikidata: #{Exception.message(exception)}")
    end
  end

  # A query that runs out of time part way is answered with 200 and a body that
  # stops, which does not parse.
  defp rows(body) do
    case JSON.decode(body) do
      {:ok, %{"results" => %{"bindings" => bindings}}} -> Enum.map(bindings, &row/1)
      _not_whole -> Mix.raise("Wikidata's answer was cut short. Run the task again")
    end
  end

  defp row(binding) do
    Map.new(binding, fn {name, %{"value" => value} = cell} -> {name, value(value, cell)} end)
  end

  defp value(@entity <> id, _cell) do
    id
  end

  defp value(value, %{"xml:lang" => language}) do
    {value, String.downcase(language)}
  end

  defp value(value, _cell) do
    value
  end
end
