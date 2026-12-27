defmodule Almanac.Places.UnavailableError do
  @moduledoc """
  Why the cities of `Almanac.Places` cannot be read.

  Its `:reason` is one of:

  * `:no_exqlite` when the `:exqlite` dependency is not there.

  * `:no_data` when the data files are not, as when Almanac is taken from git and
    not from hex.

  * `:not_started` when `Almanac.Supervisor` is not running.

  * `{:sqlite, message}` when SQLite refuses the files.

  """

  defexception [:reason]

  @type t :: %__MODULE__{
          reason: :no_exqlite | :no_data | :not_started | {:sqlite, String.t()}
        }

  @impl Exception
  def message(%__MODULE__{reason: :no_exqlite}) do
    "Almanac.Places needs SQLite. Add {:exqlite, \"~> 0.44\"} to your dependencies"
  end

  def message(%__MODULE__{reason: :no_data}) do
    "Almanac.Places has no data. It comes with the hex package, and from the source " <>
      "`mix almanac.build_places` builds it"
  end

  def message(%__MODULE__{reason: :not_started}) do
    "Almanac.Places is not running. Start the :almanac application or Almanac.Supervisor"
  end

  def message(%__MODULE__{reason: {:sqlite, message}}) do
    "Almanac.Places could not read its data: #{message}"
  end
end
