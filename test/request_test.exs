defmodule PayrollCa.RequestTest do
  # The examples in the documentation, the options of a request, the editions, and the shape of a request.
  use ExUnit.Case, async: true

  alias PayrollCa.{Edition, Request}
  alias PayrollCa.Request.{Commission, Employer, Extras, LumpSum, Quebec, Varies}
  alias PayrollCa.Test.Vectors

  doctest PayrollCa
  doctest PayrollCa.Edition
  doctest PayrollCa.Request

  defp edition do
    {:ok, e} = Edition.named("2027-01")
    e
  end

  describe "options" do
    test "an unknown option raises ArgumentError with the key" do
      assert_raise ArgumentError, ~r/:union_due\b/, fn -> Request.salary(:on, 26, 250_000, union_due: 2_500) end
      assert_raise ArgumentError, ~r/:bonnus/, fn -> Request.commission(:on, 250_000, 9_000_000, 0, bonnus: 1) end
      assert_raise ArgumentError, ~r/:nope/, fn -> Request.salary(:on, 26, 250_000) |> Request.put(nope: 1) end
    end

    test "an unknown key in a group raises ArgumentError with the key and the group" do
      assert_raise ArgumentError, ~r/:claims in :quebec/, fn -> Request.salary(:qc, 52, 120_000, quebec: [claims: 1]) end
      assert_raise ArgumentError, ~r/:rate in :employer/, fn -> Request.salary(:qc, 52, 120_000, employer: [rate: 1]) end
      assert_raise ArgumentError, ~r/:period in :varies/, fn -> Request.salary(:on, 26, 1, varies: [period: 1]) end
      assert_raise ArgumentError, ~r/:__struct__ in :extras/, fn -> Request.salary(:on, 26, 1, extras: [__struct__: Quebec]) end
    end

    test "options that are not a keyword list raise ArgumentError" do
      assert_raise ArgumentError, fn -> Request.salary(:on, 26, 250_000, [:bonus]) end
      assert_raise ArgumentError, fn -> Request.salary(:on, 26, 250_000, quebec: [:claim]) end
    end

    test "a field is an option" do
      r = Request.salary(:on, 26, 250_000, union_dues: 2_500, cpp_ytd: 13_601, cpp_exempt: true, pay_periods: 52)
      assert %Request{place: :on, pay_periods: 52, pay: 250_000, union_dues: 2_500, cpp_ytd: 13_601, cpp_exempt: true} = r
    end

    test "a group is a struct or a keyword list, and a keyword list changes only its keys" do
      r = Request.salary(:qc, 52, 120_000, quebec: [claim: 1_954_900], employer: [workers_comp_rate: 1_300], extras: [dependants: 2])
      assert r.quebec == %Quebec{claim: 1_954_900}
      assert r.employer == %Employer{workers_comp_rate: 1_300}
      assert r.extras == %Extras{dependants: 2}

      r = Request.put(r, quebec: [fund_shares: 10], extras: %Extras{federal_credits: 5})
      assert r.quebec == %Quebec{claim: 1_954_900, fund_shares: 10}
      assert r.extras == %Extras{federal_credits: 5}
    end

    test "bonus, retroactive and lump_deductions" do
      assert Request.salary(:ab, 26, 250_000, bonus: 500_000).lump_sum == %LumpSum{amount: 500_000}
      assert Request.salary(:ab, 26, 250_000, retroactive: 500_000).lump_sum == %LumpSum{amount: 500_000}
      assert Request.salary(:ab, 26, 1, lump_deductions: 7, bonus: 9).lump_sum == %LumpSum{amount: 9, deductions: 7}
      assert Request.salary(:ab, 26, 1, bonus: 9, lump_deductions: 7).lump_sum == %LumpSum{amount: 9, deductions: 7}
      assert Request.salary(:ab, 26, 1, retroactive: 9, lump_sum: [retro_periods: 3]).lump_sum == %LumpSum{amount: 9, retro_periods: 3}
      assert Request.salary(:ab, 26, 1, lump_sum: [amount: 4]).lump_sum == %LumpSum{amount: 4}
    end

    test "earlier_lump_sums is the amount or all three" do
      assert Request.salary(:ab, 26, 1, earlier_lump_sums: 5).earlier_lump_sums == 5
      r = Request.salary(:ab, 26, 1, earlier_lump_sums: {5, 4, 3})
      assert {r.earlier_lump_sums, r.earlier_lump_deductions, r.earlier_lump_additional_cpp} == {5, 4, 3}
    end

    test "varies takes period_number with the fields" do
      r = Request.salary(:on, 26, 250_000, varies: [period_number: 3, pay_ytd: 500_000, tax_ytd: 70_000])
      assert r.period_number == 3
      assert r.varies == %Varies{pay_ytd: 500_000, tax_ytd: 70_000}
      r = Request.put(r, varies: [union_dues_ytd: 9])
      assert r.period_number == 3
      assert r.varies == %Varies{pay_ytd: 500_000, tax_ytd: 70_000, union_dues_ytd: 9}
      assert Request.salary(:on, 26, 1, varies: %Varies{pay_ytd: 2}).varies == %Varies{pay_ytd: 2}
    end

    test "moved is the flag or the amounts" do
      assert Request.salary(:on, 26, 1, moved: true).moved
      r = Request.salary(:on, 26, 1, moved: {100, 20, 3_000})
      assert {r.moved, r.other_plan_cpp_ytd, r.other_plan_cpp2_ytd, r.insurable_ytd} == {true, 100, 20, 3_000}
    end

    test "the options of the builder that set one field" do
      r =
        Request.salary(:qc, 26, 1,
          claims_by_formula: true,
          quebec_claim: 7,
          workers_comp_rate: 1_300,
          workers_comp_ytd: 8,
          ei_multiple: 12_000,
          health_fund: {100_000_000, :primary},
          health_fund_relief: :half
        )

      assert r.formula_claims
      assert r.quebec.claim == 7

      assert r.employer == %Employer{
               workers_comp_rate: 1_300,
               workers_comp_ytd: 8,
               ei_multiple: 12_000,
               health_fund: {100_000_000, :primary},
               health_fund_relief: :half
             }
    end

    test "a commission" do
      r = Request.commission(:qc, 800_000, 9_000_000, 1_200_000, days_since_last: 30, quebec_periods: {12, 3})
      assert r.commission == %Commission{annual_remuneration: 9_000_000, annual_expenses: 1_200_000, days_since_last: 30}
      assert {r.pay_periods, r.period_number, r.pay} == {12, 3, 800_000}
      r = Request.put(r, commission: [annual_pension_contributions: 5])
      assert r.commission.annual_pension_contributions == 5
      assert r.commission.annual_remuneration == 9_000_000
      # As in the Rust builder, the option starts a form, which is then refused for its remuneration of zero.
      r = Request.salary(:on, 26, 1, days_since_last: 3)
      assert r.commission == %Commission{days_since_last: 3}
      assert {:error, %PayrollCa.Error{code: :commission}} = PayrollCa.calculate(r, edition())
    end

    test "the options of the module's table are those of scripts/names/per_pay.json" do
      names = "../scripts/names/per_pay.json" |> Path.expand(__DIR__) |> File.read!() |> Jason.decode!()
      base = Request.salary(:on, 26, 1)

      for {option, fields} <- names["options"] do
        value =
          case option do
            o when o in ~w(earlier_lump_sums moved) -> {1, 2, 3}
            "varies" -> [period_number: 2, pay_ytd: 1]
            "quebec_periods" -> {12, 3}
            "health_fund" -> {5, :public}
            "health_fund_relief" -> :full
            "claims_by_formula" -> true
            _ -> 77
          end

        changed = Request.put(base, [{String.to_existing_atom(option), value}])

        for field <- fields do
          path = field |> String.split(".") |> Enum.map(&String.to_existing_atom/1)
          at = fn r -> Enum.reduce(path, r, fn k, acc -> acc && Map.fetch!(acc, k) end) end
          assert at.(changed) != at.(base), "#{option} does not set #{field}"
        end
      end
    end
  end

  describe "calculate" do
    test "calculate! raises the error" do
      error = assert_raise PayrollCa.Error, fn -> PayrollCa.calculate!(Request.salary(:on, 26, 250_000, pensionable_months: 13), edition()) end
      assert error.code == :pensionable_months
    end

    test "a negative amount has its field, with the struct's field in front" do
      assert {:error, %{code: :negative, field: :union_dues}} = PayrollCa.calculate(Request.salary(:on, 26, 1, union_dues: -1), edition())
      assert {:error, %{code: :negative, field: :"quebec.claim"}} = PayrollCa.calculate(Request.salary(:qc, 26, 1, quebec_claim: -1), edition())

      assert {:error, %{code: :negative, field: :"lump_sum.deductions"}} =
               PayrollCa.calculate(Request.salary(:on, 26, 1, lump_deductions: -1), edition())

      assert {:error, %{code: :negative, field: :"varies.pay_ytd"}} =
               PayrollCa.calculate(Request.salary(:on, 26, 1, varies: [pay_ytd: -1]), edition())

      assert {:error, %{code: :negative, field: :"extras.dependants"}} =
               PayrollCa.calculate(Request.salary(:on, 26, 1, extras: [dependants: -1]), edition())

      assert {:error, %{code: :negative, field: :"employer.health_fund"}} =
               PayrollCa.calculate(Request.salary(:qc, 26, 1, health_fund: {-1, :general}), edition())

      r = Request.commission(:on, 1, 1, -1)
      assert {:error, %{code: :negative, field: :"commission.annual_expenses", message: message}} = PayrollCa.calculate(r, edition())
      assert message == "commission.annual_expenses must not be negative"
    end

    # One request for each code of a per-pay refusal. The Rust crate has the same variants.
    for {code, place, opts} <- [
          {:negative, :on, [pay: -1]},
          {:pensionable_months, :on, [pensionable_months: 13]},
          {:ei_multiple, :on, [ei_multiple: 14_001]},
          {:commission_percent, :qc, [quebec: [commission_percent: 10_001]]},
          {:whole_pay, :on, [whole_pay: 1]},
          {:earlier_lump_deductions, :on, [bonus: 100, earlier_lump_sums: {1, 2, 0}]},
          {:quebec_commission, :on, [quebec: [commission: 1]]},
          {:pay_periods, :on, [pay_periods: 367]},
          {:period_number, :on, [varies: [period_number: 27]]},
          {:last_regular_pay, :on, [last_regular_pay: 100]},
          {:health_fund_relief, :qc, [health_fund: {1, :general}, health_fund_relief: :half]},
          {:workers_comp_maximum, :on, [workers_comp_rate: 1_300]},
          {:quebec_only, :on, [qpip_exempt: true]},
          {:insurable_ytd, :on, [moved: true]},
          {:commission, :on, [commission: [annual_remuneration: 0], pay_periods: nil]},
          {:formula_claims, :on, [formula_claims: true, bonus: 100]},
          {:lump_sum, :on, [pay: 0, bonus: 0, last_regular_pay: 0]},
          {:lump_deductions, :on, [bonus: 100, lump_deductions: 99]},
          {:periods_left, :qc, [bonus: 100, quebec: [periods_left: 27]]}
        ] do
      test "the code #{inspect(code)}" do
        # 2024 has no exemption from the health services fund. A year before 2024 has no maximum for workers'
        # compensation, and no edition either, so that test makes its own edition.
        {:ok, e} = Edition.named("2024-01")
        e = if unquote(code) == :workers_comp_maximum, do: %{e | effective: ~D[2023-01-01]}, else: e
        request = Request.salary(unquote(place), 26, 250_000, unquote(Macro.escape(opts)))
        assert {:error, %PayrollCa.Error{code: unquote(code), message: message}} = PayrollCa.calculate(request, e)
        assert is_binary(message)
      end
    end

    test "a request of the wrong shape raises ArgumentError" do
      e = edition()
      assert_raise ArgumentError, ~r/pay must be an integer/, fn -> PayrollCa.calculate(Request.salary(:on, 26, 2_500.5), e) end
      assert_raise ArgumentError, ~r/union_dues must be an integer/, fn -> PayrollCa.calculate(Request.salary(:on, 26, 1, union_dues: "1"), e) end
      assert_raise ArgumentError, ~r/place must be one of/, fn -> PayrollCa.calculate(Request.salary("ON", 26, 1), e) end
      assert_raise ArgumentError, ~r/cpp_exempt must be true or false/, fn -> PayrollCa.calculate(Request.salary(:on, 26, 1, cpp_exempt: 1), e) end
      assert_raise ArgumentError, ~r/quebec must be a/, fn -> PayrollCa.calculate(Request.salary(:on, 26, 1, quebec: %{}), e) end
      assert_raise ArgumentError, ~r/lump_sum must be a/, fn -> PayrollCa.calculate(Request.salary(:on, 26, 1, lump_sum: 5), e) end
      assert_raise ArgumentError, ~r/health_fund must be/, fn -> PayrollCa.calculate(Request.salary(:qc, 26, 1, health_fund: {1, :other}), e) end

      assert_raise ArgumentError, ~r/health_fund_relief must be/, fn ->
        PayrollCa.calculate(Request.salary(:qc, 26, 1, health_fund_relief: :all), e)
      end
    end

    test "a request built as a struct is the same as one from salary/4" do
      built = %Request{place: :bc, pay_periods: 26, pay: 400_000, union_dues: 2_500, lump_sum: %LumpSum{amount: 500_000}}
      assert built == Request.salary(:bc, 26, 400_000, union_dues: 2_500, bonus: 500_000)
      assert {:ok, %PayrollCa.Pay{tax: 75_816, lump_tax: 153_473, net_pay: 602_475}} = PayrollCa.calculate(built, edition())
    end

    test "a missing amount is nil" do
      {:ok, pay} = PayrollCa.calculate(Request.salary(:on, 26, 250_000), edition())
      assert {pay.lump_tax, pay.federal_lump_tax, pay.health_fund, pay.workers_comp, pay.territorial_tax} == {nil, nil, nil, nil, nil}
      # A commission in Quebec with no pay periods: Quebec income tax cannot be worked out.
      {:ok, pay} = PayrollCa.calculate(Request.commission(:qc, 800_000, 9_000_000, 0), edition())
      assert {pay.tax, pay.provincial_tax, pay.net_pay} == {nil, nil, nil}
      assert is_integer(pay.federal_tax)
    end
  end

  describe "editions" do
    test "every date in editions.json" do
      v = Vectors.read_json("editions.json")
      assert v["specVersion"] == PayrollCa.spec_version()
      assert v["dates"] != []

      for %{"date" => [y, m, d], "edition" => name} <- v["dates"] do
        got =
          case Edition.for_date(Date.new!(y, m, d)) do
            {:ok, e} -> e.id
            :error -> nil
          end

        assert got == name, "#{y}-#{m}-#{d}"
      end
    end

    test "every edition has a name" do
      for e <- Edition.all(), do: assert(Edition.named(e.id) == {:ok, e})
    end
  end

  describe "scripts/names/per_pay.json" do
    @structs [Request, LumpSum, Varies, Commission, Extras, Quebec, Employer, PayrollCa.Pay, PayrollCa.Pay.HealthFund, PayrollCa.Pay.WorkersComp]
             |> Map.new(&{inspect(&1), &1})

    setup do
      %{names: "../scripts/names/per_pay.json" |> Path.expand(__DIR__) |> File.read!() |> Jason.decode!()}
    end

    test "has every field of every public struct, and each field's documentation ends with its name in the spec", %{names: names} do
      assert Enum.sort(Map.keys(names)) == Enum.sort(["options", "elsewhere" | Map.keys(@structs)])

      for {name, module} <- @structs do
        listed = Enum.map(names[name], fn [field, _keys, _kind] -> field end)
        fields = module |> struct() |> Map.from_struct() |> Map.keys() |> Enum.map(&Atom.to_string/1)
        assert Enum.sort(listed) == Enum.sort(fields), "#{name}: the fields of the struct are not those of per_pay.json"

        {:docs_v1, _, _, _, %{"en" => doc}, _, _} = Code.fetch_docs(module)
        [doc | _] = String.split(doc, "## Options")

        for [field, keys, kind] <- names[name] do
          assert kind in ["request", "result"]
          [row] = for line <- String.split(doc, "\n"), String.starts_with?(line, "| `#{field}` |"), do: line

          if keys != [] do
            spec = row |> String.split("Spec: ") |> List.last()
            assert String.contains?(row, "Spec: "), "#{name}.#{field} has no Spec:"
            for k <- keys, do: assert(String.contains?(spec, "`#{k}`"), "#{name}.#{field} does not end with Spec: `#{k}`")
          end
        end
      end
    end

    test "has every option, and each option's documentation ends with a name in the spec", %{names: names} do
      {:docs_v1, _, _, _, %{"en" => doc}, _, _} = Code.fetch_docs(Request)
      [_fields, doc] = String.split(doc, "## Options")
      rows = for line <- String.split(doc, "\n"), String.starts_with?(line, "| `"), do: line
      documented = Enum.map(rows, fn row -> row |> String.split("`") |> Enum.at(1) end)
      assert Enum.sort(documented) == Enum.sort(Map.keys(names["options"]))
      for row <- rows, do: assert(row =~ ~r/Spec: `\w+`( and `\w+`|, `\w+`)* \|$/, row)
    end

    test "has every request key and every result key of the schemas", %{names: names} do
      used = fn kind -> Enum.uniq(for {_struct, fields} <- names, is_list(fields), [_f, keys, ^kind] <- fields, k <- keys, do: k) end
      schema = fn name -> Vectors.dir() |> Path.join("../schema/#{name}.schema.json") |> File.read!() |> Jason.decode!() end
      # `edition` and `date` are `PayrollCa.Edition`, and `rules` is not in this library.
      assert Enum.sort(Map.keys(names["elsewhere"])) == ~w(date edition rules)
      assert Enum.sort(used.("request") ++ Map.keys(names["elsewhere"])) == Enum.sort(Map.keys(schema.("request")["properties"]))

      # A result is every key of the schema but the steps that the oracle also reports.
      result = schema.("result")["oneOf"] |> hd() |> Map.fetch!("properties") |> Map.keys()
      steps = PayrollCa.Test.PerPay.factors()
      assert steps -- result == []
      assert Enum.sort(used.("result")) == Enum.sort(result -- steps)
    end
  end
end
