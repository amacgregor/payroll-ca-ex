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
  @periods [52, 26, 24, 12, 53, 27, 13, 1, 366]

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

  # A request. Most are put in order, so that the oracle accepts them and there are amounts to compare. One in ten
  # stays as it came, which is mostly a request that both sides must refuse.
  defp request(amounts) do
    j = draft()

    if chance(10) do
      j
    else
      j = if chance(8), do: aim(j, amounts), else: j
      put_in_order(j)
    end
  end

  # `top`, or a little less.
  defp near(top) do
    less = if chance(50), do: below(3), else: below(30_000)
    max(top - less, 0)
  end

  # A request within a cent or so of a place where the rules change. Random amounts almost never get there.
  defp aim(j, amounts) do
    %{"edition" => edition, "province" => province} = j
    a = Enum.find(amounts["editions"], &(&1["edition"] == edition))
    qc = province == "QC"
    p = pick(@periods)

    case below(6) do
      # Quebec's flat 7% on a lump sum: the year's pay and the lump sum together, at the basic amount.
      kind when kind in [0, 1] ->
        basic = a["quebec"]["basicAmount"]
        year = below(div(basic * 9, 10))
        off = pick([0, 1, 2, 2])
        new = %{"edition" => edition, "province" => "QC", "P" => p}

        if kind == 0 do
          # The projected year is P × G / n, rounded half up.
          n = 1 + below(p)
          so_far = div(year * n, p)
          projected = div(2 * p * so_far + n, 2 * n)
          now = below(so_far + 1)
          before = so_far - now
          Map.merge(new, %{"option2" => true, "n" => n, "I" => now, "IYTD" => before, "PIYTD" => before, "B" => basic - 1 + off - projected})
        else
          Map.merge(new, %{"I" => div(year, p), "B" => basic - 1 + off - div(year, p) * p})
        end

      # The yearly maximum of CPP or QPP.
      2 ->
        Map.put(j, "D", near(if(qc, do: a["quebec"]["qppMaxTotal"], else: a["cpp"]["maxTotal"])))

      # The second contribution: its maximum, and the earnings where it starts.
      3 ->
        d2 = near(a["cpp"]["max2"])
        start = a["cpp"]["ympe"] + below(3)
        pay = j["I"] || j["G"] || 0
        j = Map.delete(j, "PI")
        j = if chance(50), do: Map.put(j, "D2", d2), else: j
        Map.put(j, "PIYTD", max(start - pay - 1, 0))

      # The yearly maximums of EI and QPIP.
      4 ->
        j = Map.put(j, "D1", near(if(qc, do: a["quebec"]["eiMaxPremium"], else: a["ei"]["maxPremium"])))
        if qc, do: Map.put(j, "QPIPYTD", near(a["quebec"]["qpipMaxPremium"])), else: j

      # The edge of a tax bracket. With no CPP, the annual income is P × I, less the annual deductions.
      5 ->
        own = if qc, do: a["quebec"]["brackets"], else: a["provinces"][province]["brackets"]
        brackets = if chance(50), do: a["fed"]["brackets"], else: own
        edge = Enum.at(brackets, 1 + below(length(brackets) - 1))["threshold"]
        pay = div(edge, p) + 2 + below(1_000)
        less = p * pay - edge + 1 - below(3)
        new = %{"edition" => edition, "province" => province, "P" => p, "I" => pay, "CPPX" => true, "HD" => less}
        if qc, do: Map.put(new, "QJ", less), else: new
    end
  end

  defp cap(j, k, top), do: if(j[k], do: Map.put(j, k, min(j[k], top)), else: j)
  defp at_least(j, k, low), do: if(j[k], do: Map.put(j, k, max(j[k], low)), else: j)
  defp out(j, true, ks), do: Map.drop(j, ks)
  defp out(j, false, _ks), do: j

  # Adds `k` if it is needed and not there.
  defp need(j, needed, k, value), do: if(needed and not Map.has_key?(j, k), do: Map.put(j, k, value.()), else: j)

  # Adds what a field needs and takes out what has no place, by the rules that the oracle refuses a request by.
  defp put_in_order(j) do
    qc = j["province"] == "QC"
    form = Map.has_key?(j, "G")
    varies = Map.has_key?(j, "option2")
    lump = Enum.find(["B", "RETRO"], &Map.has_key?(j, &1))
    pay = j["I"] || j["G"] || 0
    {only_varies, varies_or_form} = Enum.split(@varies, 8)

    j = if form, do: j |> at_least("I1", 1) |> cap("N", 366), else: Map.drop(j, @form)
    j = at_least(j, "GROSS1", j["PI1"] || j["I1"] || 0)
    j = j |> out(not varies, only_varies) |> out(not varies and not form, varies_or_form ++ ["COM", "COMPCT"])
    j = if j["P"], do: j |> at_least("n", 1) |> cap("n", j["P"]) |> at_least("PR", 1) |> cap("PR", j["P"]), else: j
    j = at_least(j, "NTOTAL", j["n"] || 0)

    j =
      if lump do
        j = j |> at_least(lump, 100) |> at_least("RETRON", 1)
        cap(j, "F3", div(j[lump], 4))
      else
        j |> Map.drop(~w(F3 PR G1 QF1 H1 CSA1)) |> out(not varies, ~w(B1 F4 F5BYTD))
      end

    j = cap(j, "F4", j["B1"] || 0)
    alone = lump != nil and pay + (j["PI"] || 0) + (j["IE"] || 0) == 0 and not varies
    j = j |> need(alone, "LASTI", &money/0) |> out(not alone, ["LASTI"])
    j = j |> out(lump != nil or varies, ["formulaClaims"]) |> out(not qc, ~w(IP QI QPIPX COM COMPCT))
    j = j |> cap("COM", j["QI"] || pay) |> cap("COMPCT", 10_000) |> cap("PM", 12) |> cap("ER", 14_000)

    j
    |> at_least("GROSS", j["PI"] || pay)
    |> need(Map.has_key?(j, "DT") or Map.has_key?(j, "D2T"), "IEYTD", &money/0)
    |> need(Enum.any?(~w(WCBPAY WCBYTD WCBMAX), &Map.has_key?(j, &1)), "WCBRATE", fn -> below(9_000) end)
    |> need(Map.has_key?(j, "HSFPAY"), "HSFPAYROLL", fn -> below(900_000_000_000) end)
    |> out(String.slice(j["edition"], 0, 4) not in ["2026", "2027"], ["HSFEXEMPT"])
  end

  defp draft do
    # One request in four is for Quebec, which has the most rules of its own.
    province = if chance(20), do: "QC", else: pick(@provinces)
    qc = province == "QC"
    j = %{"edition" => pick(@editions), "province" => province}
    p = pick(@periods)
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
    amounts = PayrollCa.Test.Vectors.read_json("amounts.json")
    requests = for _ <- 1..cases, do: request(amounts)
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

    quebec =
      Enum.count(Enum.zip(requests, answers), fn {r, a} -> r["province"] == "QC" and Map.has_key?(r, "option2") and not Map.has_key?(a, "error") end)

    IO.puts(
      "#{cases} requests with seed #{seed}: #{accepted} accepted (#{quebec} in Quebec for pay that varies), #{by_library + by_adapter} refused by both " <>
        "(#{by_library} by the library, #{by_adapter} by the adapter), #{length(bad)} differ"
    )

    assert bad == [], "#{length(bad)} of #{cases} requests differ\n#{bad |> Enum.reverse() |> Enum.take(15) |> Enum.join("\n")}"
    assert accepted * 10 > cases * 7, "too few requests were accepted to test much: #{accepted} of #{cases}"
  end
end
