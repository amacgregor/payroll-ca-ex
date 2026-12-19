defmodule PayrollCa.PensionTest do
  # Every past service pension adjustment case of lean-payroll-ca: the result must match `expected`, and
  # `pspa-errors.jsonl` must be refused.
  use ExUnit.Case, async: true

  alias PayrollCa.Pension
  alias PayrollCa.Pension.{PastService, PastYear, Plan}
  alias PayrollCa.Rules.Pension, as: Rules
  alias PayrollCa.Rules.Pspa
  alias PayrollCa.Test.{Vectors, Yearly}

  doctest PayrollCa.Pension
  doctest PayrollCa.Pension.PastService
  doctest PayrollCa.Pension.Plan

  test "pspa.jsonl" do
    Yearly.check("pspa.jsonl", &Yearly.pspa/1)
  end

  test "pspa-errors.jsonl" do
    {library, adapter} = Yearly.check_refused("pspa-errors.jsonl", &Yearly.pspa/1)
    assert library + adapter == Vectors.count("pspa-errors.jsonl")
  end

  test "the request keys are those of the schema" do
    schema = Vectors.dir() |> Path.join("../schema/pspa-request.schema.json") |> File.read!() |> Jason.decode!()
    assert Enum.sort(Yearly.pspa_keys()) == schema["properties"] |> Map.keys() |> Enum.sort()
    assert Enum.sort(Yearly.pspa_year_keys()) == schema["properties"]["years"]["items"]["properties"] |> Map.keys() |> Enum.sort()
  end

  test "scripts/names/pension.json has every field and every spec name" do
    structs = [PastService, PastYear, Pension.PastServiceAdjustment, Pension.Certification, Plan]
    # A plan is not part of a past service request. Its names are those of `readPlan` in `Oracle.lean`.
    keys = Yearly.pspa_keys() ++ Yearly.pspa_year_keys() ++ ~w(type contributions forfeitures surplus paidOut benefit offset)
    assert Yearly.check_names("pension.json", structs, keys, ["pspa.jsonl"]) == :ok
  end

  defp past(year, before, after_), do: %{year: year, before: before, after: after_}
  defp room(unused, accumulated), do: %{unused: unused, accumulated: accumulated, withdrawals: 0, reversal: 0}

  test "the examples of guide T4104, as in the Lean source" do
    # Example 7: two years bought in 2021 by an employee over the limit.
    assert Pspa.credits(324_556, & &1.after, [past(2004, 0, 330_000), past(2005, 0, 330_000)]) == 5_722_000
    # Example 13: from 1% to 1.5% of earnings.
    xs = [past(2018, 35_000, 52_500), past(2019, 36_000, 54_000), past(2020, 37_000, 55_500)]
    assert {Pspa.credits(309_222, & &1.after, xs), Pspa.credits(309_222, & &1.before, xs)} == {1_278_000, 792_000}
    assert Pspa.basic(1_278_000, 792_000, 0, 0) == 486_000
    # Example 14: past service is recognized, with $2,000 from an RRSP.
    xs = [past(2017, 0, 48_100), past(2018, 0, 49_400), past(2019, 0, 50_700), past(2020, 0, 52_000)]
    assert Pspa.basic(Pspa.credits(324_556, & &1.after, xs), 0, 200_000, 0) == 1_361_800
    # Example 17: a flat rate for each month, with $3.30 that isn't counted.
    xs = for y <- 2017..2020, do: past(y, 72_000, 80_040)
    assert Pspa.basic(Pspa.credits(324_556, & &1.after, xs), Pspa.credits(324_556, & &1.before, xs), 0, 0) == 289_600
    # Examples 18 and 19: new memberships, the second with an excess transfer.
    assert Pspa.basic(1_000_000, 0, 600_000, 0) == 400_000
    assert Pspa.basic(6_000_000, 0, 3_600_000, 0) == 2_400_000
    assert Pspa.basic(6_490_000, 0, 5_000_000, 2_530_000) == 4_020_000
    # Examples 20 and 21: the modified method.
    assert Pspa.modified(5_620_000, 5_620_000, 0, 0, 0) == 0
    assert Pspa.modified(1_800_000, 1_980_000, 350_000, 850_000, 0) == 1_020_000
    # Example 22: an individual pension plan from 1996 to 2019.
    xs = for i <- 0..23, do: past(1996 + i, 0, 400_000)
    assert Pspa.credits(309_222, & &1.after, xs) == 65_312_000
    plan = %{assets: 90_000_000, years: 24, age: 59, liability: 92_938_700}
    assert Pspa.individual(65_312_000, plan, room(2_000_000, 0)) == {62_512_000, 2_800_000}
    # Examples 24 and 25: what CRA can certify.
    assert {Pspa.most(room(250_000, 100_000)), Pspa.most(room(50_000, 0))} == {950_000, 850_000}
  end

  test "the examples of guide T4084, as in the Lean source" do
    # Example 1: deferred profit sharing. Example 3: money purchase. Example 5: $25 a month for 12 months.
    assert Rules.credit(302_556, {:profit_sharing, 900_000, 11_000, 0}) == 911_000
    assert Rules.credit(302_556, {:money_purchase, 400_000, 10_000, 0}) == 410_000
    assert Rules.credit(302_556, {:defined_benefit, 30_000, 60_000}) == 210_000
    # Examples 8, 10 and 11: rounding down, up and down.
    assert Enum.map([105_560, 96_950, 81_975], &Rules.credit(302_556, {:defined_benefit, &1, 60_000})) == [890_000, 812_600, 677_800]
    # Example 12: two plans that share the $600.
    assert Rules.adjustment(302_556, [{:defined_benefit, 36_000, 30_000}, {:defined_benefit, 39_000, 30_000}]) == 615_000
    # Example 14: a defined benefit reduced by a money purchase plan.
    assert Rules.adjustment(302_556, [{:money_purchase, 200_000, 0, 0}, {:defined_benefit, 47_778, 60_000}]) == 570_000
    # Example 19: high earnings, so the benefit is at the limit.
    assert Rules.credit(302_556, {:defined_benefit, 315_000, 60_000}) == 2_663_000
    # Examples 1 and 3: the limits.
    assert Rules.limits(2_723_000, 302_556, 10_000_000, [{:profit_sharing, 900_000, 11_000, 0}]).profit_sharing_most == 1_361_500

    assert Rules.limits(2_723_000, 302_556, 4_000_000, [{:money_purchase, 400_000, 10_000, 0}]) ==
             %{most: 720_000, over: 0, profit_sharing_most: 720_000, profit_sharing_over: 0}

    # Examples 22 and 23: part of a year.
    assert Enum.map([36_062, 176_491], &Rules.credit(302_556, {:defined_benefit, &1, 60_000})) == [264_600, 1_528_400]
  end

  test "the limits are those of the Lean source, and the benefit limit is a ninth of the money purchase limit" do
    assert Enum.map(2023..2028, &Rules.benefit_limit/1) == [nil, 361_000, 375_667, 393_222, 404_333, nil]
    assert Enum.map(2023..2028, &Rules.money_purchase_limit/1) == [nil, 3_249_000, 3_381_000, 3_539_000, 3_639_000, nil]
    for y <- 2024..2027, do: assert(PayrollCa.Arith.round_div(Rules.money_purchase_limit(y), 9) == Rules.benefit_limit(y))
  end

  test "the limits say how far over an adjustment is" do
    plans = [{:profit_sharing, 2_000_050, 0, 0}, {:money_purchase, 2_000_000, 0, 0}]
    # 18% of $150,005.03 is $27,000.9054, which is $27,000.91.
    assert Rules.eighteen(15_000_503) == 2_700_091

    assert Rules.limits(3_639_001, 404_333, 15_000_503, plans) == %{
             most: 2_700_091,
             over: 1_300_009,
             profit_sharing_most: 1_819_500,
             profit_sharing_over: 180_600
           }
  end

  test "the shares add up to the adjustment" do
    assert Rules.shares(1_000_000, 3, [1, 1, 1]) == [333_300, 333_400, 333_300]
    assert Rules.shares(1_000_000, 3, 0, [1, 1, 1]) == [333_300, 333_400, 333_300]
    assert Rules.shares(1_000_000, 3, 1, [1, 1]) == [333_400, 333_300]
    assert Rules.shares(700_000, 26, [7, 6, 13]) |> Enum.sum() == 700_000
    assert Rules.shares(700_000, 26, []) == []
  end

  test "a plan as the rules have it" do
    assert Plan.to_rule(Plan.money_purchase(400_000, forfeitures: 10_000, surplus: 5)) == {:money_purchase, 400_000, 10_000, 5}
    assert Plan.to_rule(Plan.profit_sharing(900_000, forfeitures: 11_000, paid_out: 7)) == {:profit_sharing, 900_000, 11_000, 7}
    assert Plan.to_rule(Plan.defined_benefit(36_000, offset: 30_000)) == {:defined_benefit, 36_000, 30_000}
    assert Plan.to_rule(%Plan{type: :defined_benefit, benefit: 30_000}) == {:defined_benefit, 30_000, 60_000}
  end

  test "an unknown option raises" do
    assert_raise ArgumentError, ~r/:room/, fn -> PastService.new(2027, room: 5) end
    assert_raise ArgumentError, ~r/:paid_out/, fn -> Plan.money_purchase(1, paid_out: 5) end
    assert_raise ArgumentError, ~r/:surplus/, fn -> Plan.profit_sharing(1, surplus: 5) end
    assert_raise ArgumentError, ~r/:surplus/, fn -> Plan.defined_benefit(1, surplus: 5) end
  end

  test "a struct can be built directly" do
    event = %PastService{year: 2027, years: [%PastYear{year: 2023, benefit_before: 42_000, benefit_after: 62_000}]}
    assert event == PastService.new(2027, years: [{2023, 42_000, 62_000}])
    assert {:ok, %Pension.PastServiceAdjustment{adjustment: 180_000, required_transfer: nil, certification: nil}} = Pension.calculate(event)
    # Tuples are taken in the struct too.
    assert Pension.calculate!(%PastService{year: 2027, years: [{2023, 42_000, 62_000}]}).adjustment == 180_000
  end

  test "every refusal has its code" do
    code = fn year, options -> PastService.new(year, options) |> Pension.calculate() |> elem(1) |> Map.take([:code, :field]) end
    years = [{2023, 0, 100_000}]
    individual = [years: years, method: :individual, other_assets: 1, service_years: 1, age: 40, liability: 1, unused_room: 0]
    assert code.(2027, years: years, transfers: -1) == %{code: :negative, field: :transfers}
    assert code.(2027, years: years, unused_room: 0, adjustment_reversal: -1) == %{code: :negative, field: :adjustment_reversal}
    assert code.(2027, years: [{2023, -1, 0}]) == %{code: :negative, field: :"years.benefit_before"}
    assert code.(2027, years: [{2023, 0, -1}]) == %{code: :negative, field: :"years.benefit_after"}
    assert code.(2023, years: years) == %{code: :pension_limit_year, field: nil}
    assert code.(2027, []) == %{code: :no_past_years, field: nil}
    assert code.(2027, years: [{1994, 0, 1}]) == %{code: :past_year, field: nil}
    assert code.(2027, years: [{2028, 0, 1}]) == %{code: :past_year, field: nil}
    assert code.(2027, years: years ++ years) == %{code: :past_year_twice, field: nil}
    assert code.(2027, years: years, benefits_paid: 0) == %{code: :not_for_method, field: :benefits_paid}
    assert code.(2027, years: years, method: :modified, excess_transfers: 0) == %{code: :not_for_method, field: :excess_transfers}
    assert code.(2027, years: years, qualifying_withdrawals: 0) == %{code: :needs_unused_room, field: :qualifying_withdrawals}
    assert code.(2027, Keyword.delete(individual, :unused_room)) == %{code: :individual_plan_needs, field: :unused_room}
    assert code.(2027, Keyword.delete(individual, :liability)) == %{code: :individual_plan_needs, field: :liability}
    assert code.(2027, Keyword.put(individual, :age, 18)) == %{code: :individual_plan_age, field: nil}
    assert_raise PayrollCa.Error, "years must not be empty", fn -> Pension.calculate!(PastService.new(2027)) end
  end

  test "a value of the wrong type raises" do
    assert_raise ArgumentError, fn -> Pension.calculate(PastService.new(2027, years: [{2023, 0, 1.5}])) end
    assert_raise ArgumentError, fn -> Pension.calculate(PastService.new(2027, years: [{2023, 0, 1}], method: :foreign)) end
    assert_raise ArgumentError, fn -> Pension.calculate(PastService.new(2027, years: [{2023, 0, 1}], transfers: 1.5)) end
  end
end
