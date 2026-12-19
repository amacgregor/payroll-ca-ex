defmodule PayrollCa.PayrollTaxTest do
  # Every yearly payroll tax case of lean-payroll-ca: the result must match `expected`, and the requests of the
  # `-errors` files must be refused.
  use ExUnit.Case, async: true

  alias PayrollCa.PayrollTax
  alias PayrollCa.PayrollTax.{Employer, Group, TerritorialYear, TerritoryDays}
  alias PayrollCa.Rules.PayrollTax, as: Rules
  alias PayrollCa.Rules.TerritorialYear, as: Territorial
  alias PayrollCa.Test.{Vectors, Yearly}

  doctest PayrollCa.PayrollTax
  doctest PayrollCa.PayrollTax.Employer
  doctest PayrollCa.PayrollTax.TerritorialYear

  # `calculator` beside a case is what British Columbia's calculator returned for the tax. The spec says to match
  # `expected` always, so the test only checks that `summary.json` counts those cases, and says how many agree.
  test "payroll-tax.jsonl" do
    file = "payroll-tax.jsonl"
    cases = Yearly.check(file, &Yearly.payroll_tax/1, ["calculator"])
    checked = Enum.filter(cases, &Map.has_key?(&1, "calculator"))
    assert length(checked) == Vectors.read_json("summary.json")["files"][file]["checked"]
    assert Enum.all?(checked, &is_integer(&1["calculator"]))
    agree = Enum.count(checked, &(&1["calculator"] == &1["expected"]["tax"]))
    IO.puts("#{file}: British Columbia's calculator gave the expected tax in #{agree} of #{length(checked)} cases")
  end

  test "payroll-tax-errors.jsonl" do
    {library, adapter} = Yearly.check_refused("payroll-tax-errors.jsonl", &Yearly.payroll_tax/1)
    assert library + adapter == Vectors.count("payroll-tax-errors.jsonl")
  end

  test "territorial.jsonl" do
    Yearly.check("territorial.jsonl", &Yearly.territorial/1)
  end

  test "territorial-errors.jsonl" do
    {library, adapter} = Yearly.check_refused("territorial-errors.jsonl", &Yearly.territorial/1)
    assert library + adapter == Vectors.count("territorial-errors.jsonl")
  end

  test "the request keys are those of the schemas" do
    assert Enum.sort(Yearly.payroll_tax_keys()) == schema_keys("payroll-tax-request.schema.json")
    assert Enum.sort(Yearly.territorial_keys()) == schema_keys("territorial-request.schema.json")
  end

  test "scripts/names/payroll_tax.json has every field and every spec name" do
    structs = [Employer, Group, PayrollTax.Tax, TerritorialYear, TerritoryDays, PayrollTax.TerritorialTax]
    keys = Yearly.payroll_tax_keys() ++ Yearly.territorial_keys()
    assert Yearly.check_names("payroll_tax.json", structs, keys, ["payroll-tax.jsonl", "territorial.jsonl"]) == :ok
  end

  defp schema_keys(name) do
    Vectors.dir() |> Path.join("../schema/#{name}") |> File.read!() |> Jason.decode!() |> Map.fetch!("properties") |> Map.keys() |> Enum.sort()
  end

  describe "the examples that the governments publish, as in the Lean source" do
    test "one employer alone" do
      a = Rules.years()[2026]
      assert Rules.ontario_alone(a.on, 130_000_000).tax == 585_000
      assert Rules.ontario_calc(a.on, false, 17_500_000, 0, 17_500_000).tax == 171_500
      assert Rules.notch_alone(a.bc, 155_000_000).tax == 3_022_500
      assert Rules.notch_alone(a.bccharity, 250_000_000).tax == 2_925_000
      assert Rules.notch_alone(a.mb, 265_000_000).tax == 645_000
      assert Rules.notch_alone(a.mb, 550_000_000).tax == 11_825_000
      part = Rules.notch_prorate(a.mb, 100, 365)
      assert Rules.notch_alone(part, 30_000_000).tax == 0
      assert PayrollCa.Arith.round_div(Rules.notch_alone(part, 70_000_000).tax, 100) == 648
      assert Rules.notch_alone(part, 140_000_000).tax == 3_010_000
      assert Rules.notch_alone(a.mb, 340_000_000).tax == 3_870_000
      assert Rules.notch_alone(a.mb, 670_000_000).tax == 7_095_000 + 7_310_000
      assert Rules.notch_alone(a.mb, 290_000_000).tax == 1_720_000
    end

    test "associated employers for part of a year" do
      a = Rules.years()[2026]
      assert {Rules.notch_prorate(a.bc, 306, 365).exemption, Rules.notch_prorate(a.bc, 306, 365).top} == {83_835_616, 125_753_425}
      assert Rules.notch_prorate(a.bc, 184, 365).exemption == 50_410_959

      group = fn province, total, share, days, group_days ->
        Employer.new(2026, province, 60_000_000, group: [payroll: total, exemption_share: share], days_in_province: days, group_days: group_days)
        |> PayrollTax.calculate!()
      end

      assert group.(:bc, 120_000_000, 40_000_000, 184, 306).tax == 1_170_000
      assert group.(:bc, 120_000_000, 60_000_000, 184, 306).exemption == 50_410_959
      assert group.(:on, 120_000_000, 54_794_521, 100, 200).exemption == 27_397_260
      assert group.(:on, 280_000_000, 54_794_521, 100, 200).exemption == 0
    end

    test "Ontario's tax jumps where the exemption ends" do
      on = Rules.years()[2026].on
      assert Rules.ontario_alone(on, 500_000_000).tax == 7_800_000
      assert Rules.ontario_alone(on, 500_000_001).tax == 9_750_000
    end

    test "British Columbia's and Manitoba's do not" do
      for {_, a} <- Rules.years(), x <- [a.bc, a.bccharity, a.mb] do
        assert x.notch_rate * (x.top - x.exemption) == x.rate * x.top
      end
    end

    test "the amounts are those of the Lean source" do
      assert Rules.years() |> Map.keys() |> Enum.sort() == [2024, 2025, 2026, 2027]
      assert Rules.years()[2025].mb == %{exemption: 225_000_000, top: 450_000_000, notch_rate: 4_300, rate: 2_150}
      assert Rules.years()[2027].mb == %{exemption: 250_000_000, top: 500_000_000, notch_rate: 4_300, rate: 2_150}
      assert Rules.years()[2027].nl == %{exemption: 200_000_000, rate: 2_000}
      assert Rules.days_in_year(2024) == 366 and Rules.days_in_year(2027) == 365
    end

    test "the territorial threshold" do
      assert Territorial.rate() == 200
      assert Territorial.year(%{remuneration: 4_000_000, days: 30, employed: 240, outside: true}) == %{share: 500_000, tax: 0}
      assert Territorial.year(%{remuneration: 4_000_800, days: 30, employed: 240, outside: true}) == %{share: 500_100, tax: 10_002}
    end
  end

  describe "the API" do
    test "an unknown option raises" do
      assert_raise ArgumentError, ~r/:charty/, fn -> Employer.new(2027, :on, 1, charty: true) end
      assert_raise ArgumentError, ~r/:share/, fn -> Employer.new(2027, :on, 1, group: [payroll: 1, share: 0]) end
      assert_raise ArgumentError, ~r/:inside/, fn -> TerritorialYear.new(1, inside: true) end
      assert_raise ArgumentError, ~r/:work/, fn -> TerritorialYear.new(1, days: [work: 1, employed: 2]) end
    end

    test "structs can be built directly" do
      employer = %Employer{year: 2026, province: :bc, payroll: 60_000_000, group: %Group{payroll: 120_000_000, exemption_share: 40_000_000}}
      assert employer == Employer.new(2026, :bc, 60_000_000, group: [payroll: 120_000_000, exemption_share: 40_000_000])
      assert {:ok, %PayrollTax.Tax{}} = PayrollTax.calculate(employer)
      year = %TerritorialYear{remuneration: 9_000_000, days: %TerritoryDays{worked: 60, employed: 240}}
      assert year == TerritorialYear.new(9_000_000, days: [worked: 60, employed: 240])
      assert PayrollTax.calculate!(year) == %PayrollTax.TerritorialTax{taxable: 2_250_000, tax: 45_000}
    end

    test "every refusal has its code" do
      code = fn request -> PayrollTax.calculate(request) |> elem(1) |> Map.take([:code, :field]) end
      group = [payroll: 5, exemption_share: 0]
      assert code.(Employer.new(2023, :on, 1)) == %{code: :payroll_tax_year, field: nil}
      assert code.(Employer.new(2027, :ab, 1)) == %{code: :no_payroll_tax, field: nil}
      assert code.(Employer.new(2027, :qc, 1)) == %{code: :no_payroll_tax, field: nil}
      assert code.(Employer.new(2027, :on, -1)) == %{code: :negative, field: :payroll}
      assert code.(Employer.new(2027, :on, 1, days_in_province: 366)) == %{code: :payroll_tax_days, field: nil}
      assert code.(Employer.new(2027, :on, 1, group: [payroll: -1, exemption_share: 0])) == %{code: :negative, field: :"group.payroll"}
      assert code.(Employer.new(2027, :on, 6, group: group)) == %{code: :group_payroll, field: nil}
      assert code.(Employer.new(2027, :on, 1, group: [payroll: 5, exemption_share: -1])) == %{code: :negative, field: :"group.exemption_share"}
      assert code.(Employer.new(2027, :on, 1, group: [payroll: 5, exemption_share: 100_000_001])) == %{code: :exemption_share, field: nil}
      assert code.(Employer.new(2027, :on, 1, group: group, charity: true)) == %{code: :charity_in_group, field: nil}
      assert code.(Employer.new(2027, :on, 1, group_days: 5)) == %{code: :group_days, field: nil}
      assert code.(Employer.new(2027, :bc, 1, exemption_eligible: false)) == %{code: :ineligible_outside_ontario, field: nil}
      assert code.(Employer.new(2027, :mb, 1, charity: true)) == %{code: :payroll_tax_charity, field: nil}
      assert code.(Employer.new(2027, :mb, 1, group: group)) == %{code: :manitoba_group, field: nil}
      assert code.(Employer.new(2027, :nl, 1, days_in_province: 5)) == %{code: :newfoundland_days, field: nil}
      assert code.(TerritorialYear.new(-1)) == %{code: :negative, field: :remuneration}
      assert code.(TerritorialYear.new(1, days: [worked: 3, employed: 2])) == %{code: :territory_days, field: nil}
      assert code.(TerritorialYear.new(1, outside: true)) == %{code: :outside_needs_days, field: nil}
    end

    test "calculate! raises the error" do
      assert_raise PayrollCa.Error, "no payroll tax on employers in that province", fn -> PayrollTax.calculate!(Employer.new(2027, :sk, 1)) end
      assert_raise PayrollCa.Error, fn -> PayrollTax.calculate!(TerritorialYear.new(-1)) end
    end

    test "a value of the wrong type raises" do
      assert_raise ArgumentError, fn -> PayrollTax.calculate(Employer.new(2027, :on, 1.5)) end
      assert_raise ArgumentError, fn -> PayrollTax.calculate(Employer.new(2027, "ON", 1)) end
      assert_raise ArgumentError, fn -> PayrollTax.calculate(Employer.new(2027, :on, 1, charity: 1)) end
      assert_raise ArgumentError, fn -> PayrollTax.calculate(TerritorialYear.new(1.5)) end
    end
  end
end
