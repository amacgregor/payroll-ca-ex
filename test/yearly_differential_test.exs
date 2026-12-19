defmodule PayrollCa.YearlyDifferentialTest do
  # Random requests for the yearly calculations, sent to the oracle of lean-payroll-ca and to this library. The
  # two must agree on every amount, and on what to refuse.
  #
  # It runs only if `PAYROLL_ORACLE` names the oracle binary (`.lake/build/bin/oracle`). `PAYROLL_DIFF_CASES` is
  # the number of requests for each command (20,000 if not set) and `PAYROLL_DIFF_SEED` the seed.
  use ExUnit.Case, async: false

  import Bitwise

  alias PayrollCa.Test.{Oracle, Yearly}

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

  defp below(n), do: rem(next(), n)
  defp chance(percent), do: rem(next(), 100) < percent
  # One time in `n`.
  defp rarely(n), do: rem(next(), n) == 0
  defp pick(xs), do: Enum.at(xs, rem(next(), length(xs)))
  # An amount of money up to one of `tops`: often small, sometimes zero, sometimes large.
  defp money(tops), do: below(pick(tops) + 1)
  # An amount at one of `edges`, or a few cents to either side of it.
  defp near(edges), do: max(pick(edges) + below(5) - 2, 0)

  defp put_if(j, true, k, v), do: Map.put(j, k, v.())
  defp put_if(j, false, _k, _v), do: j

  # What both sides must refuse, now and then: a negative amount, a fraction, or a field that does not exist.
  defp spoil(j, numbers) do
    j = if rarely(100), do: Map.put(j, pick(numbers), -1 - below(5)), else: j
    j = if rarely(300), do: Map.put(j, pick(numbers), 1.5), else: j
    if rarely(300), do: Map.put(j, "rent", 5), else: j
  end

  @provinces ~w(AB BC MB NB NL NS NT NU ON PE QC SK YT)

  # Payrolls and exemptions where a rule changes: Ontario's tiers and limit, and every exemption and band end.
  @payroll_edges [
    0,
    20_000_000,
    23_000_000,
    26_000_000,
    29_000_000,
    32_000_000,
    35_000_000,
    38_000_000,
    40_000_000,
    100_000_000,
    150_000_000,
    200_000_000,
    225_000_000,
    250_000_000,
    500_000_000
  ]

  defp payroll_tax_request do
    year = if chance(95), do: pick([2024, 2025, 2026, 2027]), else: pick([2023, 2028, 0, 1900])
    province = if chance(92), do: pick(~w(ON BC MB NL)), else: pick(@provinces)
    payroll = if chance(40), do: near(@payroll_edges), else: money([1_000_000, 50_000_000, 300_000_000, 1_000_000_000, 100_000_000_000])
    j = %{"year" => year, "province" => province, "payroll" => payroll}
    j = put_if(j, chance(if(province in ["ON", "BC"], do: 15, else: 2)), "charity", fn -> chance(90) end)
    j = put_if(j, chance(if(province == "ON", do: 20, else: 2)), "eligible", fn -> chance(30) end)
    days = if chance(if(province == "NL", do: 3, else: 30)), do: if(chance(96), do: 1 + below(366), else: pick([0, 366, 367]))
    j = put_if(j, days != nil, "days", fn -> days end)
    group = chance(if(province == "MB", do: 3, else: 35))

    j =
      if group do
        more = if chance(30), do: 0, else: money([5, 50_000_000, 500_000_000])
        j = Map.put(j, "groupPayroll", if(rarely(40), do: max(payroll - 1, 0), else: payroll + more))

        share =
          if chance(30),
            do: near([0, 27_397_260, 50_410_959, 54_794_521, 100_000_000, 150_000_000, 200_000_000]),
            else: money([0, 30_000_000, 100_000_000])

        j = Map.put(j, "exemptionShare", share)
        if rarely(50), do: Map.delete(j, if(chance(50), do: "groupPayroll", else: "exemptionShare")), else: j
      else
        j
      end

    j =
      if chance(if(group and province != "NL", do: 45, else: 2)) do
        least = (days || 1) |> max(1) |> min(366)
        Map.put(j, "groupDays", if(chance(92), do: least + below(367 - least), else: below(369)))
      else
        j
      end

    # For part of a year an exemption, a band end or Ontario's limit is divided by days and rounded to the cent.
    # Aim the payroll that it is compared with at the rounded amount now and then.
    theirs = if group, do: j["groupDays"], else: days
    aim = chance(30)

    j =
      if aim and theirs != nil and theirs in 1..366 do
        whole = pick([100_000_000, 150_000_000, 225_000_000, 250_000_000, 450_000_000, 500_000_000])
        base = if year == 2024 and province != "BC", do: 366, else: 365
        edge = max(div(2 * whole * theirs + base, 2 * base) + below(5) - 2, 0)

        if group and Map.has_key?(j, "groupPayroll") do
          j |> Map.put("groupPayroll", edge) |> Map.put("payroll", min(payroll, edge))
        else
          Map.put(j, "payroll", edge)
        end
      else
        j
      end

    j = spoil(j, ~w(year payroll groupPayroll exemptionShare days groupDays))
    if rarely(300), do: Map.put(j, "charity", 1), else: j
  end

  defp territorial_request do
    # The share is at the $5,000.00 threshold when a fifth of $25,000.00 is worked in the territory.
    remuneration = if chance(30), do: near([0, 500_000, 2_500_000, 1_000_000]), else: money([10, 500_000, 9_000_000, 40_000_000])
    j = %{"remuneration" => if(chance(97), do: remuneration, else: -1 - below(3))}

    j =
      if chance(75) do
        employed = if chance(95), do: 1 + below(366), else: below(2) - 1
        days = if chance(93), do: below(max(employed, 0) + 1), else: employed + 1 + below(3)
        j = put_if(j, chance(96), "days", fn -> days end)
        put_if(j, chance(96), "employed", fn -> employed end)
      else
        j
      end

    put_if(j, chance(45), "outside", fn -> chance(50) end)
  end

  defp clergy_request do
    # A third of $30,000.00 is the $10,000.00 of ten months.
    income = if chance(25), do: near([0, 3, 300_000, 1_500_000, 3_000_000, 3_600_000]), else: money([10, 2_000_000, 6_000_000, 30_000_000])
    j = %{"income" => income, "months" => if(chance(96), do: below(13), else: pick([13, 14, 100]))}

    j =
      put_if(j, chance(85), "cost", fn ->
        if chance(30), do: near([div(income, 3), 1_000_000, income]), else: money([1_000, 1_500_000, 4_000_000])
      end)

    j = put_if(j, chance(40), "claimed", fn -> money([0, 1_000, 500_000, 3_000_000]) end)
    j = put_if(j, chance(40), "provided", fn -> if chance(94), do: below(income + 1), else: income + 1 + below(3) end)
    j = if rarely(100), do: Map.delete(j, if(chance(50), do: "income", else: "months")), else: j
    spoil(j, ~w(income months cost claimed provided))
  end

  # Benefits where a credit changes: the offsets of $600 and $1,000 are 9 times these, and the others are the
  # defined benefit limits of 2024 to 2027.
  @benefit_edges [0, 6_667, 11_111, 361_000, 375_667, 393_222, 404_333]

  defp benefit, do: if(chance(25), do: near(@benefit_edges), else: money([1_000, 60_000, 150_000, 400_000, 600_000]))

  defp past_years(year) do
    count = if rarely(60), do: 0, else: 1 + below(6)

    {years, _used} =
      Enum.reduce(List.duplicate(nil, count), {[], []}, fn _, {years, used} ->
        n = if chance(97), do: 1995 + below(max(year, 1995) - 1994), else: pick([1994, year + 1, 1995, 1996, 1997])

        if n in used and not rarely(30) do
          {years, used}
        else
          y = %{"year" => n}
          y = put_if(y, chance(85), "before", &benefit/0)
          y = put_if(y, chance(95), "after", &benefit/0)
          y = put_if(y, rarely(200), "before", fn -> -1 end)
          y = put_if(y, rarely(300), "x", fn -> 1 end)
          y = if rarely(300), do: Map.delete(y, "year"), else: y
          {[y | years], [n | used]}
        end
      end)

    Enum.reverse(years)
  end

  defp pspa_request do
    year = if chance(96), do: pick([2024, 2025, 2026, 2027]), else: pick([2023, 2028, 0])
    j = %{"year" => year}
    years = past_years(year)
    j = if not rarely(100), do: Map.put(j, "years", if(rarely(200), do: 5, else: years)), else: j
    method = pick(~w(basic basic modified individual))
    j = if method != "basic" or chance(30), do: Map.put(j, "method", if(rarely(100), do: "foreign", else: method)), else: j
    # Each method's own amounts are common. Another method's are rare, and the two sides must both refuse.
    j =
      Enum.reduce([{"transfers", ~w(basic modified)}, {"excess", ~w(basic)}, {"nonVested", ~w(modified)}, {"paid", ~w(modified)}], j, fn {k, methods},
                                                                                                                                         j ->
        put_if(j, chance(if(method in methods, do: 50, else: 1)), k, fn -> money([0, 5, 100_000, 3_000_000, 40_000_000]) end)
      end)

    individual = method == "individual"

    j =
      Enum.reduce(~w(assets service age liability), j, fn k, j ->
        put_if(j, chance(if(individual, do: 98, else: 1)), k, fn ->
          case k do
            "service" -> below(45)
            "age" -> if chance(95), do: 19 + below(60), else: pick([0, 18, 19, 52, 53, 54])
            _ -> money([0, 1_000_000, 50_000_000, 400_000_000])
          end
        end)
      end)

    # The savings of an individual plan are rounded to the cent and then to the dollar. The first rounding shows
    # only if the quotient is within half a cent under 50 cents, so aim there now and then.
    aim = individual and chance(30)
    {service, age} = {j["service"], j["age"]}

    j =
      if aim and service != nil and age != nil and 0 < service and 18 < age do
        dollars = money([1_000, 300_000, 4_000_000])
        assets = div((200 * dollars + 99) * min(35, age - 18) + 1 + below(3), 2 * service) + below(2)
        j |> Map.put("assets", assets) |> Map.put("liability", money([400_000_000]))
      else
        j
      end

    room = chance(if(individual, do: 97, else: 60))
    j = put_if(j, room, "room", fn -> money([0, 1_000_000, 6_000_000, 60_000_000]) - money([0, 0, 900_000, 4_000_000]) end)

    j =
      Enum.reduce(~w(accumulated withdrawals reversal), j, fn k, j ->
        put_if(j, chance(if(room, do: 40, else: 1)), k, fn -> money([0, 100_000, 2_000_000]) end)
      end)

    j = if rarely(300), do: Map.put(j, "room", 1.5), else: j
    spoil(j, ~w(year transfers excess nonVested paid assets service age liability accumulated withdrawals reversal))
  end

  # Sends the requests to `oracle <command>` and to the library, and compares the answers.
  defp agree(command, request, run) do
    {cases, seed} = {Oracle.cases(), Oracle.seed()}
    Process.put(:rng, seed)
    requests = for _ <- 1..cases, do: request.()
    answers = Oracle.run(command, requests)
    assert length(answers) == length(requests), "the oracle did not answer every request"

    counts =
      Enum.zip(requests, answers)
      |> Enum.reduce(%{accepted: 0, library: 0, adapter: 0, bad: []}, fn {request, answer}, n ->
        refused = Map.get(answer, "error")
        bad = fn why -> %{n | bad: ["#{why}\n  #{Jason.encode!(request)}" | n.bad]} end

        case {run.(request), refused} do
          {{:library, _}, why} when why != nil ->
            %{n | library: n.library + 1}

          {{:adapter, _}, why} when why != nil ->
            %{n | adapter: n.adapter + 1}

          {{who, why}, nil} when who in [:library, :adapter] ->
            bad.("refused by the #{who} (#{inspect(why)}), but the oracle accepts")

          {{:ok, _}, why} when why != nil ->
            bad.("accepted, but the oracle refuses: #{why}")

          {{:ok, got}, nil} ->
            if((diff = Yearly.differences(answer, got)) == [], do: %{n | accepted: n.accepted + 1}, else: bad.(Enum.join(diff, "; ")))
        end
      end)

    refused = counts.library + counts.adapter

    IO.puts(
      "#{command}: #{cases} requests with seed #{seed}: #{counts.accepted} accepted, #{refused} refused " <>
        "(#{counts.library} by the library, #{counts.adapter} by the adapter), #{length(counts.bad)} differ"
    )

    assert counts.bad == [],
           "#{command}: #{length(counts.bad)} of #{cases} requests differ\n#{counts.bad |> Enum.reverse() |> Enum.take(15) |> Enum.join("\n")}"

    assert counts.accepted * 3 > cases, "#{command}: too few requests were accepted to test much: #{counts.accepted} of #{cases}"
  end

  test "payroll-tax agrees with the oracle", do: agree("payroll-tax", &payroll_tax_request/0, &Yearly.payroll_tax/1)
  test "territorial agrees with the oracle", do: agree("territorial", &territorial_request/0, &Yearly.territorial/1)
  test "clergy agrees with the oracle", do: agree("clergy", &clergy_request/0, &Yearly.clergy/1)
  test "pspa agrees with the oracle", do: agree("pspa", &pspa_request/0, &Yearly.pspa/1)
end
