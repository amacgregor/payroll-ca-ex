defmodule PayrollCa.PerPayDifferentialTest do
  # Random requests, sent to the oracle of lean-payroll-ca and to this library. The two must agree on every
  # amount, and on what to refuse.
  #
  # It runs only if `PAYROLL_ORACLE` names the oracle binary (`.lake/build/bin/oracle`). `PAYROLL_DIFF_CASES` is
  # the number of requests (20,000 if not set) and `PAYROLL_DIFF_SEED` the seed.
  use ExUnit.Case, async: false
  import Bitwise

  alias PayrollCa.Test.{Oracle, PerPay}

  @moduletag :oracle
  @moduletag timeout: :infinity

  @mask 0xFFFFFFFFFFFFFFFF

  # SplitMix64: small, and the same on every machine. The state is in the process dictionary, so that the
  # generator reads as the one of payroll-ca-rs (`tests/differential.rs`).
  defp next do
    state = Process.get(:rng) + 0x9E3779B97F4A7C15 &&& @mask
    Process.put(:rng, state)
    z = bxor(state, state >>> 30) * 0xBF58476D1CE4E5B9 &&& @mask
    z = bxor(z, z >>> 27) * 0x94D049BB133111EB &&& @mask
    bxor(z, z >>> 31)
  end

  defp below(n), do: rem(next(), n)
  defp chance(percent), do: below(100) < percent
  defp pick(xs), do: Enum.at(xs, below(length(xs)))

  # An amount of money: often small, sometimes zero, sometimes large.
  defp money do
    top = pick([1, 2_000, 100_000, 400_000, 2_000_000, 30_000_000])
    below(top + 1)
  end

  @provinces ~w(AB BC MB NB NL NS NT NU ON PE QC SK YT)
  @editions ~w(2024-01 2025-01 2025-07 2026-01 2026-07 2027-01)

  # Fields that any request can have.
  @any ~w(TC TCP F U1 F2 L HD F1 K3 K3P FUND FUNDP PIYTD D D2 D1 IEYTD PI IE CASH GROSS PTPAY DT D2T WCBPAY WCBYTD WCBMAX HSFPAY)
  # Fields for Quebec.
  @quebec ~w(QE QF QQ QL QJ QK1 QPIPYTD IP QI)
  @lump ~w(F3 B1 F4 F5BYTD G1 QF1 H1 CSA1)
  @varies ~w(FYTD F2YTD F5AYTD U1YTD M M1 PEYTD IPYTD QM QIYTD QFYTD CSAYTD)
  @form ~w(E FA PI1 IE1 IP1 GROSS1)

  # Fields in their own place are common. Out of place they are rare, and the two sides must both refuse.
  defp some(j, names, here, scale) do
    Enum.reduce(names, j, fn k, j -> if chance(if(here, do: 12, else: 1)), do: Map.put(j, k, div(money(), scale)), else: j end)
  end

  defp maybe(j, percent, fun), do: if(chance(percent), do: fun.(j), else: j)

  defp request do
    province = pick(@provinces)
    qc = province == "QC"
    j = %{"edition" => pick(@editions), "province" => province}
    p = pick([52, 26, 24, 12, 53, 27, 13, 1, 366])
    kind = below(10)
    lump = kind in [1, 2, 5, 7]
    varies = kind in [3, 7]
    form = kind == 4

    j =
      if form do
        j = Map.put(j, "G", money())
        j = Map.put(j, "I1", money() * 12 + below(2))
        j = maybe(j, 50, &Map.put(&1, "N", below(370)))

        if qc and chance(50) do
          j |> Map.put("P", p) |> Map.put("n", below(p + 1) + below(2))
        else
          j
        end
      else
        j |> Map.put("P", p) |> Map.put("I", if(kind == 5, do: 0, else: money()))
      end

    j = if kind == 5 and chance(90), do: Map.put(j, "LASTI", money()), else: j

    j =
      if lump do
        j =
          if kind == 2 do
            j = Map.put(j, "RETRO", money())
            maybe(j, 50, &Map.put(&1, "RETRON", below(30)))
          else
            Map.put(j, "B", money())
          end

        maybe(j, 20, &Map.put(&1, "PR", below(p + 2)))
      else
        j
      end

    j =
      if varies do
        j = Map.put(j, "option2", true)
        j = Map.put(j, "n", below(p + 1) + below(2))
        j = Map.put(j, "IYTD", money() * below(12))
        maybe(j, 15, &Map.put(&1, "NTOTAL", below(p + 3)))
      else
        j
      end

    j = some(j, @any, true, 1)
    j = some(j, @quebec, qc, 1)
    j = some(j, @lump, lump, 4)
    j = some(j, @varies, varies, 1)
    j = some(j, @form, form, 1)

    j =
      Enum.reduce([{"formulaClaims", 12}, {"CPPX", 5}, {"EIX", 5}, {"PENSION", 3}, {"QPIPX", if(qc, do: 5, else: 1)}], j, fn {k, percent}, j ->
        maybe(j, percent, &Map.put(&1, k, true))
      end)

    j = maybe(j, 10, &Map.put(&1, "PM", below(14)))
    j = maybe(j, 8, &Map.put(&1, "DEPENDANTS", below(6)))
    j = maybe(j, 8, &Map.put(&1, "ER", pick([14_000, 12_000, 10_000, 0, 14_001])))
    j = maybe(j, 15, &Map.put(&1, "WCBRATE", below(9000)))

    j =
      maybe(j, if(qc, do: 20, else: 1), fn j ->
        j = Map.put(j, "HSFPAYROLL", below(900_000_000_000))
        j = maybe(j, 50, &Map.put(&1, "HSFSECTOR", pick(~w(general primary public))))
        maybe(j, 30, &Map.put(&1, "HSFEXEMPT", pick(~w(none half full))))
      end)

    j = maybe(j, if(qc, do: 8, else: 1), &Map.put(&1, "QPIPRYTD", div(money(), 10)))

    maybe(j, if(qc and (varies or form), do: 20, else: 1), fn j ->
      j = Map.put(j, "COM", money())
      maybe(j, 50, &Map.put(&1, "COMPCT", below(10_002)))
    end)
  end

  test "SplitMix64 gives the numbers of the reference implementation" do
    Process.put(:rng, 1_234_567)
    assert [next(), next(), next()] == [6_457_827_717_110_365_317, 3_203_168_211_198_807_973, 9_817_491_932_198_370_423]
  end

  test "agrees with the oracle" do
    cases = Oracle.cases()
    seed = Oracle.seed()
    Process.put(:rng, seed)
    requests = for _ <- 1..cases, do: request()
    answers = Oracle.run(nil, requests)
    assert length(answers) == length(requests), "the oracle did not answer every request"

    {accepted, by_library, by_adapter, bad} =
      requests
      |> Enum.zip(answers)
      |> Enum.reduce({0, 0, 0, []}, fn {request, answer}, {accepted, by_library, by_adapter, bad} ->
        text = fn -> Jason.encode!(request) end

        case {PerPay.run(request), answer} do
          {{:library, _}, %{"error" => _}} ->
            {accepted, by_library + 1, by_adapter, bad}

          {{:adapter, _}, %{"error" => _}} ->
            {accepted, by_library, by_adapter + 1, bad}

          {{who, why}, _} when who in [:library, :adapter] ->
            {accepted, by_library, by_adapter, ["refused by the #{who}, but the oracle accepts: #{inspect(why)}\n  #{text.()}" | bad]}

          {{:ok, _, _}, %{"error" => why}} ->
            {accepted, by_library, by_adapter, ["accepted, but the oracle refuses: #{why}\n  #{text.()}" | bad]}

          {{:ok, r, x}, _} ->
            case PerPay.differences(answer, r, x) do
              [] -> {accepted + 1, by_library, by_adapter, bad}
              diff -> {accepted + 1, by_library, by_adapter, ["#{Enum.join(diff, "; ")}\n  #{text.()}" | bad]}
            end
        end
      end)

    IO.puts(
      "#{cases} requests with seed #{seed}: #{accepted} accepted, #{by_library + by_adapter} refused by both " <>
        "(#{by_library} by the library, #{by_adapter} by the adapter), #{length(bad)} differ"
    )

    assert bad == [], "#{length(bad)} of #{cases} requests differ\n#{bad |> Enum.reverse() |> Enum.take(15) |> Enum.join("\n")}"
    assert accepted * 5 > cases, "too few requests were accepted to test much: #{accepted} of #{cases}"
  end
end
