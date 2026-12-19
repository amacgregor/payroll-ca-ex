defmodule PayrollCa.YearEndDifferentialTest do
  # Random year-end requests, sent to the oracle of lean-payroll-ca and to this library: the CRA's review of a
  # slip (`oracle pier`), the slips of a year (`oracle t4`), and the two summaries (`oracle t4-summary` and
  # `oracle rl1-summary`). The two must agree on every amount, and on what to refuse.
  #
  # It runs only if `PAYROLL_ORACLE` names the oracle binary (`.lake/build/bin/oracle`). `PAYROLL_DIFF_CASES` is
  # the number of requests for each command (20,000 if not set) and `PAYROLL_DIFF_SEED` the seed.
  use ExUnit.Case, async: false

  import Bitwise

  alias PayrollCa.Test.{Oracle, YearEnd}

  @moduletag :oracle
  @moduletag timeout: :infinity

  # SplitMix64: small, and the same on every machine. The state is in the process dictionary.
  @mask 0xFFFF_FFFF_FFFF_FFFF

  defp next do
    s = Process.get(:rng) + 0x9E37_79B9_7F4A_7C15 &&& @mask
    Process.put(:rng, s)
    z = bxor(s, s >>> 30) * 0xBF58_476D_1CE4_E5B9 &&& @mask
    z = bxor(z, z >>> 27) * 0x94D0_49BB_1331_11EB &&& @mask
    bxor(z, z >>> 31)
  end

  defp below(n), do: rem(next(), max(n, 1))
  # A chance in a thousand.
  defp chance(per_mille), do: below(1000) < per_mille
  defp pick(xs), do: Enum.at(xs, below(length(xs)))
  # An amount of money: often small, sometimes zero, sometimes large.
  defp money, do: below(pick([1, 2_000, 100_000, 400_000, 2_000_000, 30_000_000]) + 1)
  # The year: nearly always one that has an edition.
  defp year, do: if(chance(970), do: pick([2024, 2025, 2026, 2027]), else: pick([2023, 2028, 0, 1999]))

  defp put_if(j, true, k, v), do: Map.put(j, k, v.())
  defp put_if(j, false, _k, _v), do: j

  @provinces ~w(AB BC MB NB NL NS NT NU ON PE QC SK YT)

  # Now and then, something that neither side accepts: a negative amount, an amount that is not whole, a field
  # that does not exist, or a field with the wrong type.
  defp spoil(j, numbers) do
    j =
      if chance(15) do
        k = pick(numbers)

        v =
          case below(4) do
            0 -> -money() - 1
            1 -> 1.5
            2 -> "5"
            _ -> money()
          end

        Map.put(j, k, v)
      else
        j
      end

    if chance(5), do: Map.put(j, pick(["box17", "tax", "G", "extra"]), 5), else: j
  end

  defp set(j, k, v), do: Map.put(j, k, v)

  defp pier do
    j = put_if(%{}, not chance(5), "year", &year/0)
    province = pick(@provinces)
    qc = province == "QC"

    j =
      case below(200) do
        0 -> set(j, "province", "XX")
        1 -> set(j, "province", 5)
        2 -> j
        _ -> set(j, "province", province)
      end

    # In Quebec the fields for CPP are refused, so they are rare there.
    here = fn per_mille -> chance(if(qc, do: div(per_mille, 40), else: per_mille)) end
    j = put_if(j, here.(350), "PM", fn -> if(chance(900), do: below(13), else: 12 + below(3)) end)
    p = pick([12, 24, 26, 27, 52, 53, 1, 366, 0])

    j =
      case if(qc, do: below(400), else: below(10)) do
        x when x <= 5 -> j |> set("P", p) |> set("n", if(chance(700), do: below(p + 1), else: below(p + 4)))
        6 -> set(j, pick(["P", "n"]), p)
        _ -> j
      end

    earnings = money() * pick([1, 1, 5, 26])
    j = put_if(j, here.(800), "box26", fn -> earnings end)
    # Near what the earnings require, or anything.
    j = put_if(j, here.(700), "box16", fn -> if(chance(600), do: div(earnings * 595, 10_000) + below(5), else: div(money(), 10)) end)
    j = put_if(j, here.(250), "box16A", fn -> div(money(), 50) end)
    insurable = if chance(500), do: earnings, else: money() * pick([1, 5, 26])
    j = put_if(j, chance(800), "box24", fn -> insurable end)

    j =
      put_if(j, chance(700), "box18", fn ->
        if(chance(600), do: div(insurable * pick([166, 164, 163, 132, 130]), 10_000) + below(3), else: div(money(), 30))
      end)

    j = put_if(j, chance(200), "ER", fn -> pick([14_000, 12_340, 10_000, 0, 14_001, 20_000]) end)
    spoil(j, ~w(year box18 box24 ER PM P n box16 box16A box26))
  end

  # Codes under "Other information" for an employee, and the codes for workers who are not employees.
  @codes [30, 31, 32, 33, 34, 36, 38, 39, 40, 41, 42, 43, 66, 67, 69, 71, 74, 75, 77, 85, 86, 87, 90, 91, 92, 94, 95, 96]
  @work_codes [78, 79, 80, 81, 82, 83, 88]
  @boxes ~w(J K L M P Q R S T V W)
  @kinds ~w(CA CB CC CD RA RB RC RD RG RH RI RJ RK RL RM RN RO RP RQ RR RS RT RU RV RX)
  @rl1_codes ~w(A-1 A-2 A-3 A-4 A-5 A-7 A-9 A-10 A-11 A-12 A-13 D-1 D-2 D-3 G-1 G-3 K-1 L-2 L-3 L-4 L-7 L-8 L-9 L-10 O-2 O-3 O-4 R-1 V-1 201 211 235)
  @pay_numbers ~w(I PI IE IP fedTax provTax C C2 EI QPIP RPP U1 DONATIONS QI)

  # One pay. `extras` is the chance of codes, boxes and the like, in a thousand.
  defp pay(province, work, income, extras) do
    qc = province == "QC"
    not_employee = work in [11, 12, 13, 17]
    self_employed = work in [12, 13, 17]

    j =
      case below(400) do
        0 -> %{}
        1 -> %{"province" => 7}
        _ -> %{"province" => province}
      end

    i =
      cond do
        not_employee and not chance(15) -> 0
        chance(700) -> income + below(1000)
        true -> money()
      end

    j = put_if(j, not chance(3), "I", fn -> i end)
    # The amounts that the pay is on, for a worker who has no income in box 14.
    base = if not_employee, do: income, else: i
    j = put_if(j, chance(if(self_employed, do: 10, else: 150)), "PI", fn -> if(chance(500), do: below(base + 1), else: money()) end)
    j = put_if(j, chance(if(not_employee, do: 400, else: 150)), "IE", fn -> if(chance(500), do: below(base + 1), else: money()) end)
    j = put_if(j, chance(if(qc, do: 120, else: 4)), "IP", fn -> below(base + 1) end)
    j = put_if(j, chance(600), "fedTax", fn -> div(base, 8) + below(100) end)
    j = put_if(j, chance(600), "provTax", fn -> div(base, 12) + below(100) end)

    j =
      put_if(j, chance(if(self_employed, do: 8, else: 700)), "C", fn ->
        if(chance(700), do: max(div(base * 595, 10_000) - below(900), 0), else: div(money(), 20))
      end)

    j = put_if(j, chance(if(self_employed, do: 8, else: 100)), "C2", fn -> div(money(), 50) end)

    j =
      put_if(j, chance(700), "EI", fn ->
        if(chance(700), do: div(base * pick([166, 164, 163, 132, 130]), 10_000), else: div(money(), 30))
      end)

    j = put_if(j, chance(if(qc, do: 600, else: 4)), "QPIP", fn -> if(chance(900), do: div(base * 494, 100_000), else: 0) end)

    j =
      Enum.reduce([{"RPP", 200, 20}, {"U1", 150, 100}, {"DONATIONS", 50, 100}], j, fn {k, per_mille, scale}, j ->
        put_if(j, chance(per_mille), k, fn -> div(base, scale) + below(50) end)
      end)

    j = put_if(j, chance(if(qc, do: 100, else: 3)), "QI", fn -> if(chance(700), do: i + below(5000), else: below(i + 1)) end)
    j = put_if(j, chance(40), "alone", fn -> if(chance(970), do: chance(700), else: 1) end)

    j =
      put_if(j, chance(extras), "codes", fn ->
        own =
          case work do
            11 -> [81]
            12 -> [82, 88]
            13 -> [83, 88]
            17 -> [78, 79, 80, 88]
            _ -> @codes
          end

        codes =
          for _ <- 1..(1 + below(3)), into: %{} do
            code =
              case below(100) do
                0 -> "99"
                1 -> "040"
                2 -> "x"
                x when x <= 5 -> Integer.to_string(pick(@work_codes))
                x when x <= 25 -> Integer.to_string(pick(@codes))
                _ -> Integer.to_string(pick(own))
              end

            amount =
              case below(20) do
                0 -> money()
                1 -> -5
                2 -> 0
                3 -> 100_000 + below(3)
                _ -> below(div(base, 6) + 2)
              end

            {code, amount}
          end

        if chance(990), do: codes, else: 5
      end)

    j = put_if(j, chance(if(work in [12, 13], do: 400, else: 3)), "days", fn -> if(chance(950), do: below(8), else: 8 + below(2)) end)

    j =
      put_if(j, chance(if(work == 17, do: 600, else: 3)), "catch", fn ->
        kind = if chance(980), do: 1 + below(2), else: below(4)
        c = put_if(%{}, not chance(10), "type", fn -> kind end)
        c = put_if(c, not chance(10), "gross", &money/0)
        c = Enum.reduce(~w(crew wages), c, fn k, c -> put_if(c, chance(if(kind == 1, do: 350, else: 15)), k, fn -> div(money(), 4) end) end)
        put_if(c, chance(500), "share", fn -> if(chance(950), do: below(10_001), else: 10_001 + below(5)) end)
      end)

    j =
      Enum.reduce([{"boxes", @boxes, 12}, {"O", @kinds, 1}, {"rl1Codes", @rl1_codes, 12}], j, fn {field, names, scale}, j ->
        put_if(j, chance(if(qc, do: extras, else: 3)), field, fn ->
          o =
            for _ <- List.duplicate(nil, below(4)), into: %{} do
              name = if chance(990), do: pick(names), else: pick(~w(A CE B-1 RZ))
              {name, if(chance(980), do: below(div(base, scale) + 2), else: -1)}
            end

          # With Quebec tax, a worker who is not an employee has fees or commissions.
          if field == "O" and not_employee and chance(800), do: %{pick(~w(RD RM)) => money()}, else: o
        end)
      end)

    spoil(j, @pay_numbers)
  end

  defp plan do
    kind = pick(~w(MP DPSP DB DB))
    j = %{"type" => if(chance(990), do: kind, else: "RRSP")}

    fields =
      case kind do
        "MP" -> ~w(contributions forfeitures surplus)
        "DPSP" -> ~w(contributions forfeitures paidOut)
        _ -> ~w(benefit offset)
      end

    j =
      Enum.reduce(fields, j, fn k, j ->
        cond do
          k == "benefit" and chance(990) -> Map.put(j, k, below(600_000))
          k == "offset" -> if(chance(700), do: j, else: Map.put(j, k, pick([60_000, 30_000, 20_000, 0, 60_001])))
          chance(600) -> Map.put(j, k, div(money(), 4))
          true -> j
        end
      end)

    spoil(j, fields)
  end

  defp t4 do
    j = put_if(%{}, not chance(3), "year", &year/0)
    j = put_if(j, not chance(3), "P", fn -> if(chance(990), do: pick([12, 24, 26, 52, 53, 1]), else: 0) end)
    work = if chance(300), do: if(chance(985), do: 11 + below(7), else: pick([10, 18, 0]))
    j = put_if(j, work != nil, "work", fn -> if(chance(995), do: work, else: "12") end)
    # The employee works in one province, or moves between a few.
    abroad = pick(~w(US ZZ))
    homes = for _ <- 1..pick([1, 1, 1, 2, 2, 3]), do: if(chance(300), do: "QC", else: pick(@provinces))
    income = money()
    extras = pick([0, 0, 0, 30, 150, 600])
    count = max(pick([0, 1, 1, 1, 2, 3, 5, 12, 26, 30]), if(chance(10), do: 0, else: 1))

    pays =
      for _ <- List.duplicate(nil, count) do
        province =
          cond do
            work == 16 -> if(chance(985), do: abroad, else: pick(~w(US ZZ ON)))
            chance(3) -> pick(~w(US ZZ XX))
            true -> pick(homes)
          end

        if chance(2), do: 5, else: pay(province, work, income, extras)
      end

    j =
      case below(300) do
        0 -> j
        1 -> set(j, "pays", 5)
        _ -> set(j, "pays", pays)
      end

    j = put_if(j, chance(80), "PM", fn -> if(chance(900), do: below(13), else: 13) end)
    j = put_if(j, chance(80), "ER", fn -> pick([14_000, 12_340, 10_000, 0, 20_000]) end)
    plans = chance(200)

    j =
      put_if(j, plans, "plans", fn ->
        list = for _ <- List.duplicate(nil, pick([1, 1, 2, 3, 0])), do: if(chance(995), do: plan(), else: 5)
        if chance(995), do: list, else: 5
      end)

    j = put_if(j, chance(if(plans, do: 300, else: 5)), "compensation", fn -> money() * 26 end)

    j =
      Enum.reduce([{"died", 50}, {"CPT30", 100}], j, fn {k, per_mille}, j ->
        put_if(j, chance(per_mille), k, fn -> if(chance(990), do: chance(700), else: "yes") end)
      end)

    j =
      put_if(j, chance(300), "dental", fn ->
        if(chance(990), do: if(chance(970), do: 1 + below(5), else: pick([0, 6, 7])), else: "2")
      end)

    spoil(j, ~w(year P PM ER compensation))
  end

  defp t4_summary do
    j = put_if(%{}, not chance(5), "year", &year/0)

    amount = fn j, k, per_mille, scale ->
      v = if chance(per_mille), do: money() * scale, else: 0
      {if(v != 0 or chance(300), do: Map.put(j, k, v), else: j), v}
    end

    {j, _} = amount.(j, "box14", 800, 400)
    {j, cpp} = amount.(j, "box16", 800, 20)
    {j, cpp2} = amount.(j, "box16A", 500, 4)
    {j, ei} = amount.(j, "box18", 800, 8)
    {j, _} = amount.(j, "box20", 500, 20)
    {j, tax} = amount.(j, "box22", 800, 80)
    er = if chance(300), do: pick([14_000, 12_340, 10_000, 0, 14_001]), else: 14_000
    j = put_if(j, er != 14_000 or chance(100), "ER", fn -> er end)
    j = put_if(j, chance(500), "box52", fn -> if(chance(960), do: money() * 100, else: money() * 100 + 1 + below(99)) end)
    # What was sent is often the total, a little more or a little less.
    due = 2 * cpp + 2 * cpp2 + ei + div(2 * er * ei + 10_000, 20_000) + tax

    j =
      case below(5) do
        0 -> j
        1 -> set(j, "paid", due)
        2 -> set(j, "paid", due + below(3))
        3 -> set(j, "paid", max(due - below(3), 0))
        _ -> set(j, "paid", money() * 100)
      end

    spoil(j, ~w(year box14 box16 box16A box18 box20 box22 box52 ER paid))
  end

  # Around the thresholds: $1,000,000 and $7,500,000 or so for the rate of the fund, $2,000,000 for training.
  defp payroll do
    case below(8) do
      0 -> pick([100_000_000, 200_000_000, 200_000_001, 199_999_999, 720_000_000, 750_000_000, 780_000_000, 800_000_000])
      1 -> below(100_000_000)
      x when x in [2, 3] -> 100_000_000 + below(700_000_000)
      4 -> below(20_000_000_000)
      _ -> money() * 40
    end
  end

  defp rl1_summary do
    year = if chance(930), do: pick([2024, 2025, 2026]), else: pick([2023, 2027, 2028])
    j = put_if(%{}, not chance(5), "year", fn -> year end)
    a = payroll()
    j = put_if(j, not chance(5), "A", fn -> a end)
    j = put_if(j, not chance(5), "HSFPAYROLL", fn -> if(chance(600), do: a, else: payroll()) end)
    fund_pay = if chance(200), do: payroll(), else: a
    j = put_if(j, fund_pay != a or chance(50), "HSFPAY", fn -> fund_pay end)

    amounts = [
      {"BA", 600, 20},
      {"BB", 300, 200},
      {"H", 600, 200},
      {"I", 600, 1},
      {"E", 600, 8},
      {"tax25", 100, 50},
      {"tax2", 100, 50},
      {"paidQPP", 500, 10},
      {"paidQPIP", 500, 80},
      {"paidTax", 500, 8},
      {"paidHSF", 500, 30},
      {"paidLabour", 300, 1500},
      {"training", 400, 100},
      {"trainingCarried", 200, 200}
    ]

    j = Enum.reduce(amounts, j, fn {k, per_mille, scale}, j -> put_if(j, chance(per_mille), k, fn -> div(a, scale) + below(1000) end) end)
    j = put_if(j, chance(150), "trainingPay", &payroll/0)
    j = put_if(j, chance(300), "HSFSECTOR", fn -> if(chance(990), do: pick(~w(general primary public)), else: "x") end)
    j = put_if(j, chance(if(year >= 2026, do: 300, else: 30)), "HSFEXEMPT", fn -> if(chance(990), do: pick(~w(none half full)), else: 1) end)
    j = put_if(j, chance(120), "project", fn -> if(chance(900), do: below(fund_pay + 1), else: fund_pay + 1 + below(5)) end)

    j =
      case below(100) do
        0 ->
          j

        1 ->
          set(j, "labour", "5")

        2 ->
          set(j, "labour", [5, -1])

        3 ->
          set(j, "labour", [1.5])

        x when x <= 40 ->
          pays =
            for _ <- List.duplicate(nil, below(12)) do
              {small, large} = {money(), money() * 4}
              pick([small, large, 9_400_000, 9_800_000, 10_300_000, 10_300_001])
            end

          set(j, "labour", pays)

        _ ->
          set(j, "labour", if(chance(800), do: a, else: money() * 40))
      end

    j = put_if(j, chance(if(year == 2024, do: 300, else: 20)), "labourType", fn -> if(chance(960), do: 1 + below(4), else: pick([0, 5, 6])) end)
    j = put_if(j, chance(120), "certificate", fn -> if(chance(990), do: chance(700), else: 1) end)

    spoil(
      j,
      ~w(year A BA BB H I E tax25 tax2 paidQPP paidQPIP paidTax paidHSF paidLabour HSFPAYROLL HSFPAY project trainingPay training trainingCarried labourType)
    )
  end

  # Counts the fields of a result, by name. The slips of a list count once for each.
  defp fields(path, v, seen) when is_map(v), do: Enum.reduce(v, seen, fn {k, v}, seen -> fields("#{path}#{k}.", v, seen) end)

  defp fields(path, v, seen) when is_list(v) do
    if Enum.any?(v, &is_map/1), do: Enum.reduce(v, seen, &fields(path, &1, &2)), else: Map.update(seen, String.trim_trailing(path, "."), 1, &(&1 + 1))
  end

  defp fields(path, _v, seen), do: Map.update(seen, String.trim_trailing(path, "."), 1, &(&1 + 1))

  # Sends requests to `oracle <command>` and to the library, and checks that the two agree.
  defp agree(command, request, run) do
    {cases, seed} = {Oracle.cases(), Oracle.seed()}
    Process.put(:rng, seed)
    requests = for _ <- 1..cases, do: request.()
    answers = Oracle.run(command, requests)
    assert length(answers) == length(requests), "the oracle did not answer every request"

    n =
      Enum.zip(requests, answers)
      |> Enum.reduce(%{accepted: 0, library: 0, adapter: 0, bad: [], seen: %{}, reasons: %{}}, fn {request, answer}, n ->
        refused = if is_map(answer), do: Map.get(answer, "error")
        bad = fn why -> %{n | bad: ["#{why}\n  #{Jason.encode!(request)}" | n.bad]} end

        case {run.(request), refused} do
          {{:library, _}, why} when why != nil ->
            %{n | library: n.library + 1}

          {{:adapter, reason}, why} when why != nil ->
            %{n | adapter: n.adapter + 1, reasons: Map.update(n.reasons, reason, 1, &(&1 + 1))}

          {{who, why}, nil} when who in [:library, :adapter] ->
            bad.("refused by the #{who} (#{inspect(why)}), but the oracle accepts")

          {{:ok, _}, why} when why != nil ->
            bad.("accepted, but the oracle refuses: #{why}")

          {{:ok, got}, nil} ->
            n = %{n | accepted: n.accepted + 1, seen: fields("", answer, n.seen)}

            if((diff = YearEnd.differences(answer, got)) == [],
              do: n,
              else: %{n | bad: ["#{Enum.join(diff, "; ")}\n  #{Jason.encode!(request)}" | n.bad]}
            )
        end
      end)

    IO.puts(
      "#{command}: #{cases} requests with seed #{seed}: #{n.accepted} accepted, #{n.library} refused by the library, " <>
        "#{n.adapter} refused by the adapter, #{length(n.bad)} differ"
    )

    # Why the adapter refused, if `PAYROLL_DIFF_REASONS` is set: it must be only what the types rule out.
    if System.get_env("PAYROLL_DIFF_REASONS"),
      do: for({why, count} <- Enum.sort(n.reasons), do: IO.puts("#{command}: the adapter refused #{count}: #{why}"))

    # How many accepted results have each field, so that a field that the requests never reach shows.
    rarest = n.seen |> Enum.sort_by(&elem(&1, 1)) |> Enum.take(12) |> Enum.map_join(", ", fn {k, count} -> "#{k} #{count}" end)
    IO.puts("#{command}: #{map_size(n.seen)} result fields seen; the rarest: #{rarest}")
    assert n.bad == [], "#{command}: #{length(n.bad)} of #{cases} requests differ\n#{n.bad |> Enum.reverse() |> Enum.take(15) |> Enum.join("\n")}"
    assert n.accepted * 5 > cases, "#{command}: too few requests were accepted to test much: #{n.accepted} of #{cases}"
    assert n.library * 50 > cases, "#{command}: too few requests were refused by the library to test much: #{n.library} of #{cases}"
  end

  @tag :pier
  test "the review agrees with the oracle", do: agree("pier", &pier/0, &YearEnd.pier/1)
  @tag :t4
  test "the slips agree with the oracle", do: agree("t4", &t4/0, &YearEnd.t4/1)
  @tag :t4_summary
  test "the T4 Summary agrees with the oracle", do: agree("t4-summary", &t4_summary/0, &YearEnd.t4_summary/1)
  @tag :rl1_summary
  test "the RL-1 summary agrees with the oracle", do: agree("rl1-summary", &rl1_summary/0, &YearEnd.rl1_summary/1)
end
