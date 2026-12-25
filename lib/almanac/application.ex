defmodule Almanac.Application do
  @moduledoc false

  use Application

  @impl Application
  def start(_type, _arguments) do
    Almanac.Supervisor.start_link()
  end
end
