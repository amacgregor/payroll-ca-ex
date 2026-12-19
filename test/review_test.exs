defmodule PayrollCa.ReviewTest do
  # Every case of `pier.jsonl`: the CRA's yearly review of a T4 slip must match `expected`, and the requests of
  # `pier-errors.jsonl` must be refused.
  use ExUnit.Case, async: true

  alias PayrollCa.Review
  alias PayrollCa.Review.Slip
  alias PayrollCa.Rules.Pier
  alias PayrollCa.Test.{Vectors, YearEnd}

  doctest PayrollCa.Review
  doctest PayrollCa.Review.Slip

  test "pier.jsonl" do
    assert YearEnd.check("pier.jsonl", &YearEnd.pier/1) == 546
  end

  test "pier-errors.jsonl" do
    # The adapter refuses only what the types rule out: a missing year or province, a province that is not one,
    # a number that is not whole, and a field that the request does not have.
    assert YearEnd.check_refused("pier-errors.jsonl", &YearEnd.pier/1) == {10, 6}
  end

  test "the request keys are those of the schema" do
    assert Enum.sort(YearEnd.pier_keys()) == schema("pier-request.schema.json")["properties"] |> Map.keys() |> Enum.sort()
  end

  test "scripts/names/review.json has every field and every spec name" do
    keys = YearEnd.result_keys(["pier.jsonl"], & &1)
    assert Enum.sort(keys) == schema("pier-result.schema.json")["oneOf"] |> hd() |> Map.fetch!("properties") |> Map.keys() |> Enum.sort()
    assert YearEnd.check_names("review.json", [Slip, Review.Result], YearEnd.pier_keys(), [{Review.Result, keys}]) == :ok
  end

  defp schema(name), do: Vectors.dir() |> Path.join("../schema/#{name}") |> File.read!() |> Jason.decode!()

  describe "the examples of the Lean source" do
    defp slip(year, pm, p, n, box16, box16a, box26) do
      %{year: year, quebec: false, pm: pm, p: p, n: n, box16: box16, box16a: box16a, box18: 0, box24: 0, box26: box26, er: 14_000}
    end

    defp line(required, short, over), do: %{required: required, short: short, over: over}

    test "T4001's examples for 2025" do
      # The guide deducts pay by pay, so the first and third are one cent short.
      # Turned 18 in June: 6 months, 13 pays.
      assert {:ok, %{cpp: cpp}} = Pier.check(slip(2025, 6, 26, 13, 66_937, 0, 1_300_000))
      assert cpp == {line(66_938, 1, 0), line(0, 0, 0)}
      # Turned 70 in February: at the maximum for 2 months, with CPP2.
      assert {:ok, %{cpp: cpp}} = Pier.check(slip(2025, 2, 52, 9, 67_235, 3_005, 1_263_465))
      assert cpp == {line(67_235, 0, 0), line(3_005, 0, 0)}
      # Stopped paying CPP in July: 7 months, 15 pays.
      assert {:ok, %{cpp: cpp}} = Pier.check(slip(2025, 7, 26, 15, 77_235, 0, 1_500_000))
      assert cpp == {line(77_236, 1, 0), line(0, 0, 0)}
    end

    test "the examples on CRA's pages for 2026" do
      e = Pier.edition_of(2026)
      assert Pier.cpp(e, 12, Pier.exemption(e, 27, 15), 3_500_000) == 196_681
      assert Pier.cpp(e, 12, Pier.exemption(e, 12, 12), 3_500_000) == 187_425
      assert Pier.cpp2(e, 12, 9_000_000) == 41_600
    end

    test "with nothing paid in Quebec, the check for both is the usual check" do
      e = Pier.edition_of(2027)

      for box26 <- [0, 100_000, 5_000_000, 7_500_000, 9_000_000], pm <- [1, 6, 12] do
        ex = Pier.exemption(e, 26, 20)
        assert Pier.cpp_with(e, pm, ex, box26, 0) == Pier.cpp(e, pm, ex, box26)
        assert Pier.cpp2_with(e, pm, box26 - PayrollCa.Rules.Deduction.prorate(e.cpp.ympe, pm), 0) == Pier.cpp2(e, pm, box26)
      end
    end

    test "both editions of a year give the same result" do
      amounts = fn e ->
        [e.cpp.ympe, e.cpp.exemption, e.cpp.rate, e.cpp.max_total, e.cpp.rate2, e.cpp.max2, e.ei.rate, e.ei.max_premium] ++
          [e.quebec.ei_rate, e.quebec.ei_max_premium, e.cpp.yampe, e.ei.max_insurable, e.quebec.qpip_max_insurable]
      end

      for e <- PayrollCa.Edition.all(), do: assert(amounts.(e) == amounts.(Pier.edition_of(e.effective.year)))
    end
  end

  describe "the API" do
    test "an unknown option raises" do
      assert_raise ArgumentError, ~r/:cpp3/, fn -> Slip.new(2027, :on, cpp3: 1) end
    end

    test "structs can be built directly" do
      slip = %Slip{year: 2027, place: :on, cpp: 5, pensionable_earnings: 100_000}
      assert slip == Slip.new(2027, :on, cpp: 5, pensionable_earnings: 100_000)
      assert {:ok, %Review.Result{}} = Review.review(slip)
    end

    test "every refusal has its code" do
      code = fn slip -> Review.review(slip) |> elem(1) |> Map.take([:code, :field]) end
      assert code.(Slip.new(2023, :on)) == %{code: :no_edition, field: nil}
      assert code.(Slip.new(2027, :on, pensionable_months: 13)) == %{code: :pensionable_months, field: nil}

      assert code.(Slip.new(2027, :on, pensionable_months: 0, pay_periods: 26, pensionable_pays: 1, pensionable_earnings: 100)) ==
               %{code: :pensionable_earnings, field: nil}

      assert code.(Slip.new(2027, :on, pay_periods: 26, pensionable_pays: 0, pensionable_earnings: 100)) == %{code: :pensionable_earnings, field: nil}
      assert code.(Slip.new(2027, :on, pensionable_months: 6, pensionable_earnings: 100)) == %{code: :pensionable_pays, field: nil}
      assert code.(Slip.new(2027, :on, pay_periods: 26)) == %{code: :pensionable_pays, field: nil}
      assert code.(Slip.new(2027, :on, pay_periods: 0, pensionable_pays: 0)) == %{code: :pay_periods, field: nil}
      assert code.(Slip.new(2027, :on, insurable_earnings: -1)) == %{code: :negative, field: :insurable_earnings}
      assert code.(Slip.new(2027, :qc, pensionable_earnings: 100)) == %{code: :not_in_quebec, field: :pensionable_earnings}
      assert code.(Slip.new(2027, :qc, pensionable_months: 6)) == %{code: :not_in_quebec, field: :pensionable_months}
      assert code.(Slip.new(2027, :qc, pay_periods: 26, pensionable_pays: 26)) == %{code: :not_in_quebec, field: :pay_periods}
    end

    test "review! raises the error" do
      assert_raise PayrollCa.Error, "no edition on file for that year", fn -> Review.review!(Slip.new(2023, :on)) end
    end

    test "a value of the wrong type raises" do
      assert_raise ArgumentError, fn -> Review.review(Slip.new(2027, :on, cpp: 1.5)) end
      assert_raise ArgumentError, fn -> Review.review(Slip.new(2027, "ON")) end
      assert_raise ArgumentError, fn -> Review.review(Slip.new(2027, :us)) end
      assert_raise ArgumentError, fn -> Review.review(Slip.new(2027, :on, pensionable_months: nil)) end
    end

    test "a slip for Quebec is checked for EI only, at Quebec's rate" do
      r = Review.review!(Slip.new(2026, :qc, ei: 32_637, insurable_earnings: 2_510_490))
      assert {r.cpp_required, r.cpp_short, r.cpp_over, r.cpp2_required, r.cpp2_short, r.cpp2_over} == {nil, nil, nil, nil, nil, nil}
      assert {r.ei_required, r.ei_short, r.ei_over, r.owed} == {32_636, 0, 1, 0}
    end

    test "the employer owes both shares: twice the CPP, and the EI with its multiple" do
      r = Review.review!(Slip.new(2027, :on, pensionable_earnings: 1_000_000, insurable_earnings: 1_000_000, ei_multiple: 12_000))
      assert 0 < r.cpp_short and 0 < r.ei_short
      assert r.owed == 2 * r.cpp_short + r.ei_short + PayrollCa.Arith.round_div(12_000 * r.ei_short, 10_000)
    end
  end
end
