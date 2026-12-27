defmodule Almanac.Supervisor do
  @moduledoc """
  Supervises the two processes Almanac needs: `Almanac.Table`, which owns the
  table its names are kept in, and `Almanac.Places.Store`, which reads the cities
  of `Almanac.Places` from their file. The second starts without a file to read
  where the optional `:exqlite` dependency is not there.

  The `:almanac` application starts this supervisor, so most applications need
  do nothing.

  ## Supervising Almanac yourself

  Mark the dependency `runtime: false`, so that the `:almanac` application is
  not started, and load it in the release:

      # mix.exs
      def project do
        [
          app: :my_app,
          deps: [{:almanac, "~> 0.1", runtime: false}],
          releases: [my_app: [applications: [almanac: :load]]]
        ]
      end

  Then list the supervisor among your application's children:

      # lib/my_app/application.ex
      children = [
        Almanac.Supervisor,
        MyApp.Worker
      ]

  Almanac's own dependencies are then not started for you either. Names are
  read through Localize, so `:localize` must be started before the first
  lookup: make it a dependency of your application, or list
  `Localize.Supervisor` before this one.

  A lookup made when neither is running exits, as a call to any process that
  is not there does.

  """

  use Supervisor

  @doc """
  Starts the supervisor.

  ### Arguments

  * `options` is a keyword list of options. There are none at present.

  ### Returns

  * `{:ok, pid}`, or

  * `{:error, {:already_started, pid}}` when Almanac is already running.

  """
  @spec start_link(Keyword.t()) :: Supervisor.on_start()
  def start_link(options \\ []) do
    Supervisor.start_link(__MODULE__, options, name: __MODULE__)
  end

  @impl Supervisor
  def init(_options) do
    Supervisor.init([Almanac.Table, Almanac.Places.Store], strategy: :one_for_one)
  end
end
