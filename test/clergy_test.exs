defmodule PayrollCa.ClergyTest do
  # Every clergy residence case of lean-payroll-ca: the result must match `expected`, and `clergy-errors.jsonl`
  # must be refused.
  use ExUnit.Case, async: true

  alias PayrollCa.Clergy
  alias PayrollCa.Clergy.Residence
  alias PayrollCa.Test.{Vectors, Yearly}

  doctest PayrollCa.Clergy
  doctest PayrollCa.Clergy.Residence

  test "clergy.jsonl" do
    Yearly.check("clergy.jsonl", &Yearly.clergy/1)
  end

  test "clergy-errors.jsonl" do
    {library, adapter} = Yearly.check_refused("clergy-errors.jsonl", &Yearly.clergy/1)
    assert library + adapter == Vectors.count("clergy-errors.jsonl")
  end

  test "the request keys are those of the schema" do
    schema = Vectors.dir() |> Path.join("../schema/clergy-request.schema.json") |> File.read!() |> Jason.decode!()
    assert Enum.sort(Yearly.clergy_keys()) == schema["properties"] |> Map.keys() |> Enum.sort()
  end

  test "scripts/names/clergy.json has every field and every spec name" do
    assert Yearly.check_names("clergy.json", [Residence, Clergy.Deduction], Yearly.clergy_keys(), ["clergy.jsonl"]) == :ok
  end

  test "CRA's examples, as in the Lean source" do
    year = fn income, cost, provided ->
      PayrollCa.Rules.Clergy.calculate(%{income: income, months: 12, cost: cost, claimed: 0, provided: provided})
    end

    assert year.(5_450_000, 0, 1_950_000).taxable == 3_500_000
    assert year.(5_300_000, 1_700_000, 0).taxable == 3_600_000
    assert year.(3_500_000, 1_000_000, 0).taxable == 2_500_000
  end

  test "an unknown option raises" do
    assert_raise ArgumentError, ~r/:rent/, fn -> Residence.new(5_300_000, 12, rent: 1_800_000) end
  end

  test "a struct can be built directly" do
    residence = %Residence{income: 5_300_000, months: 12, home_cost: 1_800_000}
    assert residence == Residence.new(5_300_000, 12, home_cost: 1_800_000)
    assert Clergy.calculate!(residence).deduction == 1_766_667
  end

  test "every refusal has its code" do
    code = fn request -> Clergy.calculate(request) |> elem(1) |> Map.take([:code, :field]) end
    assert code.(Residence.new(-1, 12)) == %{code: :negative, field: :income}
    assert code.(Residence.new(1, -1)) == %{code: :negative, field: :months}
    assert code.(Residence.new(1, 12, home_cost: -1)) == %{code: :negative, field: :home_cost}
    assert code.(Residence.new(1, 12, other_claims: -1)) == %{code: :negative, field: :other_claims}
    assert code.(Residence.new(1, 12, provided_benefit: -1)) == %{code: :negative, field: :provided_benefit}
    assert code.(Residence.new(1, 13)) == %{code: :residence_months, field: nil}
    assert code.(Residence.new(1, 12, provided_benefit: 2)) == %{code: :provided_benefit, field: nil}
    assert_raise PayrollCa.Error, "months must be from 0 to 12", fn -> Clergy.calculate!(Residence.new(1, 13)) end
  end

  test "a value of the wrong type raises" do
    assert_raise ArgumentError, fn -> Clergy.calculate(Residence.new(1.5, 12)) end
    assert_raise ArgumentError, fn -> Clergy.calculate(Residence.new(nil, 12)) end
  end
end
