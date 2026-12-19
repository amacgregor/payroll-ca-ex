defmodule PayrollCa.ArithTest do
  use ExUnit.Case, async: true
  import PayrollCa.Arith

  test "the table in the guide" do
    for {n, want} <- [{5, 1}, {15, 2}, {-5, 0}, {-6, -1}, {-15, -1}, {-16, -2}] do
      assert round_div(n, 10) == want
    end
  end

  test "a division by zero is zero, as in Lean" do
    assert round_div(7, 0) == 0
    assert fdiv(7, 0) == 0
  end

  test "cent_up keeps a positive amount" do
    assert cent_up(1, 10_000) == 1
    assert cent_up(0, 10_000) == 0
    assert cent_up(-1, 10_000) == 0
  end

  test "the amounts are those of the pinned spec" do
    lock = "spec-lock.json" |> File.read!() |> Jason.decode!()
    assert PayrollCa.Data.Amounts.spec_version() == lock["specVersion"]
    assert length(PayrollCa.Data.Amounts.editions()) == 6
    on = hd(PayrollCa.Data.Amounts.editions()).provinces.on
    assert is_integer(on.basic_amount)
  end
end
