defmodule Almanac.SupervisorTest do
  # Not async: it stops the application every other test looks names up in.
  use ExUnit.Case, async: false

  alias Almanac.{Places, Table, Zones}

  test "an application can supervise Almanac itself" do
    ExUnit.CaptureLog.capture_log(fn -> Application.stop(:almanac) end)
    on_exit(fn -> {:ok, _started} = Application.ensure_all_started(:almanac) end)

    assert is_nil(Process.whereis(Table))

    owner = start_supervised!(Almanac.Supervisor)

    assert owner == Process.whereis(Almanac.Supervisor)
    assert Zones.resolve("Tokio", :de) == {:ok, "Asia/Tokyo"}
    assert {:ok, [_vienna | _others]} = Places.resolve("Wien", :de)

    # So that the application can have the name back.
    stop_supervised!(Almanac.Supervisor)
  end

  test "a table that is lost is built again" do
    assert Zones.resolve("Tokio", :de) == {:ok, "Asia/Tokyo"}

    lost = Process.whereis(Table)
    monitor = Process.monitor(lost)
    Process.exit(lost, :kill)
    assert_receive {:DOWN, ^monitor, :process, ^lost, :killed}

    assert restarted?()
    assert Zones.resolve("Tokio", :de) == {:ok, "Asia/Tokyo"}
  end

  defp restarted? do
    Enum.any?(1..100, fn _attempt ->
      Process.sleep(10)
      :ets.whereis(Table) != :undefined
    end)
  end
end
