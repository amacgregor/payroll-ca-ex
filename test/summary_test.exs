defmodule PayrollCa.SummaryTest do
  # Every case of `t4-summary.jsonl` and `rl1-summary.jsonl` must match `expected`, and the requests of
  # `t4-summary-errors.jsonl` and `rl1-summary-errors.jsonl` must be refused.
  use ExUnit.Case, async: true

  alias PayrollCa.Rules.Rl1, as: Rules
  alias PayrollCa.Summary
  alias PayrollCa.Summary.{Rl1Summary, Rl1SummaryResult, T4Summary, T4SummaryResult}
  alias PayrollCa.Test.{Vectors, YearEnd}

  doctest PayrollCa.Summary
  doctest PayrollCa.Summary.T4Summary
  doctest PayrollCa.Summary.Rl1Summary

  test "t4-summary.jsonl" do
    assert YearEnd.check("t4-summary.jsonl", &YearEnd.t4_summary/1) == 45
  end

  test "t4-summary-errors.jsonl" do
    # The adapter refuses a missing year, a number that is not whole, and a field that the request does not have.
    assert YearEnd.check_refused("t4-summary-errors.jsonl", &YearEnd.t4_summary/1) == {3, 3}
  end

  test "rl1-summary.jsonl" do
    assert YearEnd.check("rl1-summary.jsonl", &YearEnd.rl1_summary/1) == 248
  end

  test "rl1-summary-errors.jsonl" do
    # The adapter refuses a missing argument of `Rl1Summary.new/4`, a value of the wrong type, a sector or an
    # exemption that is not one, and a field that the request does not have.
    assert YearEnd.check_refused("rl1-summary-errors.jsonl", &YearEnd.rl1_summary/1) == {12, 10}
  end

  test "the request keys are those of the schemas" do
    assert Enum.sort(YearEnd.t4_summary_keys()) == schema_keys(schema("t4-summary-request.schema.json"))
    assert Enum.sort(YearEnd.rl1_summary_keys()) == schema_keys(schema("rl1-summary-request.schema.json"))
  end

  test "scripts/names/summary.json has every field and every spec name" do
    t4 = YearEnd.result_keys(["t4-summary.jsonl"], & &1)
    rl1 = YearEnd.result_keys(["rl1-summary.jsonl"], & &1)
    assert Enum.sort(t4) == schema_keys(hd(schema("t4-summary-result.schema.json")["oneOf"]))
    assert Enum.sort(rl1) == schema_keys(hd(schema("rl1-summary-result.schema.json")["oneOf"]))
    structs = [T4Summary, T4SummaryResult, Rl1Summary, Rl1SummaryResult]
    keys = YearEnd.t4_summary_keys() ++ YearEnd.rl1_summary_keys()
    assert YearEnd.check_names("summary.json", structs, keys, [{T4SummaryResult, t4}, {Rl1SummaryResult, rl1}]) == :ok
  end

  defp schema(name), do: Vectors.dir() |> Path.join("../schema/#{name}") |> File.read!() |> Jason.decode!()
  defp schema_keys(schema), do: schema |> Map.fetch!("properties") |> Map.keys() |> Enum.sort()

  describe "the examples of the Lean source" do
    test "the guides' example of the training contribution: $2,000" do
      t = Rules.training(250_000_000, 2_000_000, 300_000)
      assert {t.required - t.used, t.left} == {200_000, 0}
    end

    test "line 33 is the same by the form's steps" do
      for top <- [9_400_000, 10_300_000], pays <- [[], [1], [top, top + 1, 5], [20_000_000, 3, top - 1, 30_000_000]] do
        assert Rules.labour_form(top, pays) == Rules.labour_pay(top, pays)
      end
    end

    test "the labour standards maximum is the one for workers' compensation" do
      for year <- [2024, 2025, 2026, 2027] do
        assert Rules.labour_max(year) == PayrollCa.Rules.Employer.wcb_maximum(year, :qc)
      end

      assert Rules.labour_max(2028) == nil
    end
  end

  describe "the API" do
    test "an unknown option raises" do
      assert_raise ArgumentError, ~r/:cpp3/, fn -> T4Summary.new(2027, cpp3: 1) end
      assert_raise ArgumentError, ~r/:labour/, fn -> Rl1Summary.new(2026, 1, 1, labour: 1) end
    end

    test "structs can be built directly" do
      assert %T4Summary{year: 2027, cpp: 5} == T4Summary.new(2027, cpp: 5)
      assert {:ok, %T4SummaryResult{}} = Summary.calculate(%T4Summary{year: 2027, cpp: 5})
      q = %Rl1Summary{year: 2026, employment_income: 100, total_payroll: 100, labour_standards_pay: 0}
      assert q == Rl1Summary.new(2026, 100, 100, labour_standards_pay: 0)
      assert {:ok, %Rl1SummaryResult{}} = Summary.calculate(q)
    end

    test "every refusal has its code" do
      code = fn request -> Summary.calculate(request) |> elem(1) |> Map.take([:code, :field]) end
      assert code.(T4Summary.new(2023)) == %{code: :no_edition, field: nil}
      assert code.(T4Summary.new(2027, cpp: -5)) == %{code: :negative, field: :cpp}
      assert code.(T4Summary.new(2027, pension_adjustment: 150)) == %{code: :pension_adjustment, field: nil}

      q = fn year, options -> Rl1Summary.new(year, 100, 100, [labour_standards_pay: 0] ++ options) end
      assert code.(Rl1Summary.new(2026, 100, 100)) == %{code: :labour_standards_pay, field: nil}
      assert code.(q.(2027, [])) == %{code: :rl1_summary_year, field: nil}
      assert code.(q.(2023, [])) == %{code: :rl1_summary_year, field: nil}
      assert code.(q.(2026, income_tax: -5)) == %{code: :negative, field: :income_tax}
      assert code.(q.(2025, health_fund_relief: :full)) == %{code: :health_fund_relief, field: nil}
      assert code.(q.(2026, health_fund_relief: :half, investment_project_pay: 5)) == %{code: :investment_project, field: nil}
      assert code.(q.(2026, investment_project_pay: 101)) == %{code: :investment_project, field: nil}
      assert code.(q.(2025, labour_standards_type: 1)) == %{code: :labour_standards_type, field: nil}
      assert code.(q.(2024, labour_standards_type: 5)) == %{code: :labour_standards_type, field: nil}
      assert code.(Rl1Summary.new(2026, 100, 100, labour_standards_pay: [5, -1])) == %{code: :negative, field: :labour_standards_pay}
      assert code.(Rl1Summary.new(2026, 100, 100, labour_standards_pay: -5)) == %{code: :negative, field: :labour_standards_pay}
    end

    test "calculate! raises the error" do
      assert_raise PayrollCa.Error, "the RL-1 summary is for 2024 to 2026 only", fn ->
        Summary.calculate!(Rl1Summary.new(2027, 1, 1, labour_standards_pay: 0))
      end

      assert_raise PayrollCa.Error, fn -> Summary.calculate!(T4Summary.new(2023)) end
    end

    test "a value of the wrong type raises" do
      assert_raise ArgumentError, fn -> Summary.calculate(T4Summary.new(2027, cpp: 1.5)) end
      assert_raise ArgumentError, fn -> Summary.calculate(Rl1Summary.new(2026, 1, 1, labour_standards_pay: [1.5])) end
      assert_raise ArgumentError, fn -> Summary.calculate(Rl1Summary.new(2026, 1, 1, labour_standards_pay: 0, sector: :private)) end
      assert_raise ArgumentError, fn -> Summary.calculate(Rl1Summary.new(2026, 1, 1, labour_standards_pay: 0, health_fund_relief: :all)) end
      assert_raise ArgumentError, fn -> Summary.calculate(Rl1Summary.new(2026, 1, 1, labour_standards_pay: 0, training_certificate: 1)) end
    end

    test "what was paid, with the balance or less the overpayment, is line 80" do
      for paid <- [0, 1_220_000, 2_000_000] do
        s = Summary.calculate!(T4Summary.new(2027, cpp: 100_000, ei: 50_000, income_tax: 900_000, paid: paid))
        assert s.total_due == 2 * 100_000 + 50_000 + 70_000 + 900_000
        assert s.paid + (s.balance || 0) - (s.overpayment || 0) == s.total_due
        assert s.balance == nil or s.overpayment == nil
      end
    end

    test "the pay of each employee is cut at the year's maximum: $103,000 in 2026" do
      by_employee = Summary.calculate!(Rl1Summary.new(2026, 30_000_000, 30_000_000, labour_standards_pay: [5_000_000, 10_300_000, 14_700_000]))
      total = Summary.calculate!(Rl1Summary.new(2026, 30_000_000, 30_000_000, labour_standards_pay: 5_000_000 + 2 * 10_300_000))
      assert by_employee == total
      assert total.labour_standards == 15_360
    end

    test "the balance of the RL-1 summary is the four balances together" do
      q =
        Rl1Summary.new(2026, 250_000_000, 250_000_000,
          qpp: 6_000_000,
          qpp2: 100_000,
          qpip: 1_200_000,
          qpip_insurable_earnings: 240_000_000,
          income_tax: 30_000_000,
          qpp_paid: 12_000_000,
          health_fund_paid: 5_000_000,
          labour_standards_pay: 240_000_000,
          labour_standards_paid: 100_000,
          training_spent: 2_000_000
        )
        |> Summary.calculate!()

      assert q.qpp_total == 2 * q.qpp + 2 * q.qpp2
      assert q.qpip_total == q.qpip + q.employer_qpip
      assert q.deductions_total == q.qpp_total + q.qpip_total + q.income_tax_total
      assert q.deductions_balance == q.deductions_total - q.deductions_paid
      assert q.health_fund_subject_pay == q.health_fund_pay - q.health_fund_exempt_pay
      assert q.skills_fund == q.skills_fund_required - q.skills_fund_training
      assert q.balance == q.deductions_balance + q.health_fund_balance + q.labour_standards_balance + q.skills_fund
    end
  end
end
