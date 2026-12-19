defmodule PayrollCa.SlipsTest do
  # Every case of `t4.jsonl`: the T4 and RL-1 slips of a year of pays must match `expected`, and the requests of
  # `t4-errors.jsonl` must be refused. Then years of pays from this library's own calculation, through
  # `YearPay.from_pay/2`.
  use ExUnit.Case, async: true

  alias PayrollCa.Pension.Plan
  alias PayrollCa.{Edition, Request, Slips}
  alias PayrollCa.Rules.SelfEmployed
  alias PayrollCa.Slips.{Catch, PensionLimits, Rl1, T4, Year, YearPay}
  alias PayrollCa.Test.{Vectors, YearEnd}

  doctest PayrollCa.Slips
  doctest PayrollCa.Slips.Year
  doctest PayrollCa.Slips.YearPay
  doctest PayrollCa.Slips.Catch
  doctest PayrollCa.Slips.T4
  doctest PayrollCa.Slips.Rl1

  test "t4.jsonl" do
    assert YearEnd.check("t4.jsonl", &YearEnd.t4/1) == 511
  end

  test "t4-errors.jsonl" do
    {library, adapter} = YearEnd.check_refused("t4-errors.jsonl", &YearEnd.t4/1)
    assert library + adapter == 87
    # The adapter refuses only what the types rule out: a missing argument of a constructor, a value of the wrong
    # type, a field, plan or kind of catch that does not exist, a code that is not a number, an employment code
    # or a province that has no atom, and `"boxes": {}` outside Quebec, which is the same as no boxes.
    assert {library, adapter} == {54, 33}
  end

  test "the request keys are those of the schema" do
    request = schema("t4-request.schema.json")["properties"]
    pay = request["pays"]["items"]["properties"]
    assert Enum.sort(YearEnd.t4_keys()) == request |> Map.keys() |> Enum.sort()
    assert Enum.sort(YearEnd.pay_keys()) == pay |> Map.keys() |> Enum.sort()
    assert Enum.sort(YearEnd.catch_keys()) == pay["catch"]["properties"] |> Map.keys() |> Enum.sort()
    plans = for plan <- request["plans"]["items"]["oneOf"], do: plan["properties"] |> Map.keys() |> List.delete("type") |> Enum.sort()
    assert Enum.sort(plans) == YearEnd.plan_keys() |> Map.values() |> Enum.map(&Enum.sort/1) |> Enum.sort()
    # The names of the codes, boxes and kinds are those that the rules know.
    assert pay["codes"]["properties"] |> Map.keys() |> Enum.map(&String.to_integer/1) |> Enum.sort() == Enum.sort(PayrollCa.Rules.T4.codes())
    assert pay["boxes"]["properties"] |> Map.keys() |> Enum.sort() == Enum.sort(PayrollCa.Rules.Rl1.box_names())
    assert pay["O"]["properties"] |> Map.keys() |> Enum.sort() == Enum.sort(PayrollCa.Rules.Rl1.kinds())
    assert pay["rl1Codes"]["properties"] |> Map.keys() |> Enum.sort() == Enum.sort(PayrollCa.Rules.Rl1.code_names())
  end

  test "scripts/names/slips.json has every field and every spec name" do
    files = ["t4.jsonl"]
    result = hd(schema("t4-result.schema.json")["oneOf"])["properties"]
    keys = fn name, pick -> {name, YearEnd.result_keys(files, pick)} end
    {_, top} = keys.(nil, & &1)
    {_, slips} = keys.(nil, & &1["slips"])
    {_, rl1} = keys.(nil, & &1["rl1"])
    {_, pension} = keys.(nil, & &1["pension"])
    # The cases have every key of the schema.
    assert Enum.sort(top) == result |> Map.keys() |> Enum.sort()
    assert Enum.sort(slips) == result["slips"]["items"]["properties"] |> Map.keys() |> Enum.sort()
    # No case has an amount in box K, L or P of the RL-1 slip, so its names are checked against the schema.
    rl1_schema = result["rl1"]["properties"] |> Map.keys() |> Enum.sort()
    assert rl1_schema -- rl1 == ["boxK", "boxL", "boxP"]
    assert rl1 -- rl1_schema == []
    assert Enum.sort(pension) == result["pension"]["properties"] |> Map.keys() |> Enum.sort()
    structs = [Year, YearPay, Catch, Plan, Slips.Result, T4, Rl1, PensionLimits]
    request = YearEnd.t4_keys() ++ YearEnd.pay_keys() ++ YearEnd.catch_keys() ++ ["type" | List.flatten(Map.values(YearEnd.plan_keys()))]
    assert YearEnd.check_names("slips.json", structs, request, [{Slips.Result, top}, {T4, slips}, {Rl1, rl1_schema}, {PensionLimits, pension}]) == :ok
  end

  defp schema(name), do: Vectors.dir() |> Path.join("../schema/#{name}") |> File.read!() |> Jason.decode!()

  describe "CRA's examples, as in the Lean source" do
    test "a week of a driver or a barber" do
      # Three days in 2024: $486.15, which is under the most for a week, $810.26.
      assert {SelfEmployed.week(6_320_000, 3), PayrollCa.Arith.round_div(6_320_000, 78)} == {48_615, 81_026}
      assert SelfEmployed.week(6_320_000, 7) == 81_026
    end

    test "fishers" do
      # Examples 1 and 2: one owner, and two who share 65% and 35%.
      assert SelfEmployed.fisher(true, 120_000, 0, 0, 10_000) == 90_000
      assert SelfEmployed.fisher(true, 100_000, 0, 0, 6_500) == 48_750
      assert SelfEmployed.fisher(true, 100_000, 0, 0, 3_500) == 26_250
      # Example 3: a fisher alone, with no boat.
      assert SelfEmployed.fisher(false, 10_000, 0, 0, 10_000) == 10_000
      # Example 4: the owner, after two crew members with 20% each.
      assert {SelfEmployed.fisher(false, 100_000, 0, 0, 2_000), SelfEmployed.fisher(true, 100_000, 40_000, 0, 10_000)} == {20_000, 35_000}
      # Example 5: 15% is taken off for the boat before the crew's shares, and two owners have 60% and 40%.
      assert SelfEmployed.fisher(false, 85_000, 0, 0, 1_500) == 12_750
      assert SelfEmployed.fisher(true, 100_000, 25_500, 0, 6_000) == 29_700
      assert SelfEmployed.fisher(true, 100_000, 25_500, 0, 4_000) == 19_800
    end

    test "a catch gives the codes of the slip" do
      year = fn c -> Year.new(2026, 52, employment_code: :fisher, pays: [YearPay.new(:ns, 0, catch: c)]) |> Slips.slips!() end
      owner = hd(year.(Catch.owner(100_000, crew: 40_000)).t4)
      assert {T4.code(owner, 78), T4.code(owner, 79), T4.code(owner, 80), owner.insurable_earnings} == {100_000, 35_000, nil, 35_000}
      crew = hd(year.(type: :crew, gross: 100_000, share: 2_000).t4)
      assert {T4.code(crew, 78), T4.code(crew, 80), crew.insurable_earnings, crew.employment_code} == {nil, 20_000, 20_000, :fisher}
    end
  end

  describe "the API" do
    test "an unknown option raises" do
      assert_raise ArgumentError, ~r/:dental/, fn -> Year.new(2027, 26, dental: 3) end
      assert_raise ArgumentError, ~r/:cpp3/, fn -> YearPay.new(:on, 1, cpp3: 1) end
      assert_raise ArgumentError, ~r/:boat/, fn -> Catch.owner(1, boat: 1) end
      assert_raise ArgumentError, ~r/:crew/, fn -> Catch.crew(1, crew: 1) end
      assert_raise ArgumentError, ~r/:boat/, fn -> YearPay.new(:on, 1, catch: [type: :owner, gross: 1, boat: 1]) end
    end

    test "structs can be built directly" do
      pay = %YearPay{place: :on, employment_income: 300_000, cpp: 16_000}
      assert pay == YearPay.new(:on, 300_000, cpp: 16_000)
      year = %Year{year: 2027, pay_periods: 26, pays: [pay]}
      assert year == Year.new(2027, 26) |> Year.add(pay)
      assert {:ok, %Slips.Result{t4: [%T4{}], rl1: nil, pension_limits: nil}} = Slips.slips(year)
      assert %Catch{type: :crew, gross: 5} == Catch.crew(5)
    end

    test "amounts by name can be a map" do
      pay = YearPay.new(:qc, 100_000, other_information: %{40 => 10_000}, quebec_boxes: %{"J" => 5_000}, other_income: %{"RJ" => 7_000})
      out = Year.new(2027, 26, pays: [pay]) |> Slips.slips!()
      assert T4.code(hd(out.t4), 40) == 10_000
      assert {Rl1.lettered_box(out.rl1, "J"), Rl1.box_o(out.rl1, "RJ"), out.rl1.other_income_code} == {5_000, 7_000, "RJ"}
    end

    test "every refusal has its code" do
      year = fn pay, options -> Year.new(2027, 26, [pays: [pay]] ++ options) end
      code = fn year -> Slips.slips(year) |> elem(1) |> Map.take([:code, :field]) end
      slips = fn pay -> code.(year.(pay, [])) end
      on = fn income, options -> YearPay.new(:on, income, options) end
      one = on.(1, [])
      assert code.(Year.new(2027, 26)) == %{code: :no_pays, field: nil}
      assert code.(%{year.(one, []) | year: 2023}) == %{code: :no_edition, field: nil}
      assert code.(%{year.(one, []) | pay_periods: 0}) == %{code: :pay_periods, field: nil}
      assert code.(%{year.(one, []) | pay_periods: -1}) == %{code: :negative, field: :pay_periods}
      assert code.(year.(one, pensionable_months: 13)) == %{code: :pensionable_months, field: nil}
      assert code.(year.(one, pensionable_months: 0)) == %{code: :pensionable_earnings, field: nil}
      assert code.(year.(one, dental_benefits_code: 6)) == %{code: :dental, field: nil}
      assert code.(year.(one, compensation: 5_000_000)) == %{code: :compensation, field: nil}
      assert slips.(on.(-1, [])) == %{code: :negative, field: :"pays.employment_income"}
      assert slips.(on.(1, qpip: 1)) == %{code: :quebec_only_field, field: :"pays.qpip"}
      assert slips.(on.(5, quebec_income: 5)) == %{code: :quebec_only_field, field: :"pays.quebec_income"}
      assert slips.(on.(100_000, other_information: [{99, 5}])) == %{code: :unknown_code, field: 99}
      assert slips.(on.(100_000, other_information: [{40, -5}])) == %{code: :negative, field: :"pays.other_information"}
      assert slips.(on.(100_000, other_information: [{40, 100_001}])) == %{code: :code, field: 40}
      assert slips.(on.(100_000, other_information: [{32, 5}, {33, 6}])) == %{code: :code, field: 33}
      assert slips.(on.(100_000, other_information: [{38, 5}, {39, 6}])) == %{code: :code, field: 38}
      assert slips.(on.(100_000, other_information: [{74, 5}])) == %{code: :code, field: 74}
      assert slips.(on.(100_000, other_information: [{87, 100_001}])) == %{code: :code, field: 87}
      assert slips.(on.(100_000, other_information: [{90, 10}])) == %{code: :code, field: 90}
      assert slips.(YearPay.new(:bc, 100_000, other_information: [{96, 10}])) == %{code: :code, field: 96}
      assert slips.(on.(100_000, other_information: [{81, 5}])) == %{code: :code_not_for_work, field: 81}
      assert code.(year.(on.(0, other_information: [{82, 5}]), employment_code: :barber)) == %{code: :code_not_for_work, field: 82}
      assert code.(year.(on.(5, []), employment_code: :driver)) == %{code: :work_income, field: nil}
      assert code.(year.(on.(0, cpp: 5), employment_code: :driver)) == %{code: :work_cpp, field: nil}
      assert slips.(on.(0, days_worked: 3)) == %{code: :days_worked, field: nil}
      assert code.(year.(on.(0, days_worked: 8), employment_code: :driver)) == %{code: :days_worked, field: nil}
      assert code.(year.(on.(0, days_worked: 3, insurable_pay: 5), employment_code: :driver)) == %{code: :days_worked, field: nil}
      assert slips.(on.(0, catch: Catch.owner(5))) == %{code: :catch, field: nil}
      assert code.(year.(on.(0, catch: Catch.crew(5, share: 10_001)), employment_code: :fisher)) == %{code: :catch, field: nil}
      assert code.(year.(on.(0, catch: [type: :crew, gross: 5, wages: 1]), employment_code: :fisher)) == %{code: :catch, field: nil}
      assert code.(year.(on.(0, catch: Catch.owner(5, crew: -1)), employment_code: :fisher)) == %{code: :negative, field: :"pays.catch"}
      assert slips.(YearPay.new(:us, 0)) == %{code: :abroad, field: nil}
      assert code.(year.(YearPay.new(:qc, 0), employment_code: :abroad)) == %{code: :abroad, field: nil}
      two = Year.new(2027, 26, employment_code: :abroad, pays: [YearPay.new(:us, 0), YearPay.new(:other_country, 0)])
      assert code.(two) == %{code: :abroad, field: nil}
      db = Plan.defined_benefit(5)
      assert code.(year.(on.(100_000, []), plans: [db, db])) == %{code: :plan_offsets, field: nil}
      assert code.(year.(on.(100_000, []), plans: [Plan.money_purchase(-5)])) == %{code: :negative, field: :plans}
      quebec = fn income, options -> slips.(YearPay.new(:qc, income, options)) end
      assert quebec.(100_000, quebec_boxes: [{"A", 5}]) == %{code: :unknown_name, field: :"pays.quebec_boxes"}
      assert quebec.(100_000, other_income: [{"CE", 5}]) == %{code: :unknown_name, field: :"pays.other_income"}
      assert quebec.(100_000, quebec_codes: [{"B-1", 5}]) == %{code: :unknown_name, field: :"pays.quebec_codes"}
      assert quebec.(100_000, other_income: [{"RJ", -5}]) == %{code: :negative, field: :"pays.other_income"}
      assert quebec.(100_000, quebec_boxes: [{"R", 5}]) == %{code: :rl1_amount, field: "R"}
      assert quebec.(100_000, quebec_boxes: [{"J", 60_000}, {"M", 40_001}]) == %{code: :rl1_amount, field: "A"}
      assert quebec.(100_000, quebec_codes: [{"A-1", 60_000}, {"A-2", 40_001}]) == %{code: :rl1_amount, field: "A-1"}
      assert quebec.(100_000, pension_contributions: 5, quebec_codes: [{"D-1", 6}]) == %{code: :rl1_amount, field: "D"}
      assert quebec.(100_000, quebec_boxes: [{"J", 5}], quebec_codes: [{"211", 5}]) == %{code: :rl1_amount, field: "211"}
      assert code.(year.(YearPay.new(:qc, 0, provincial_tax: 5), employment_code: :driver)) == %{code: :rl1_work, field: nil}
    end

    test "slips! raises the error" do
      assert_raise PayrollCa.Error, "pays must not be empty", fn -> Slips.slips!(Year.new(2027, 26)) end
    end

    test "a value of the wrong type raises" do
      year = fn pay, options -> Year.new(2027, 26, [pays: [pay]] ++ options) end
      one = YearPay.new(:on, 1)
      assert_raise ArgumentError, fn -> Slips.slips(year.(YearPay.new(:on, 1.5), [])) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(YearPay.new("ON", 1), [])) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(YearPay.new(:xx, 1), [])) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(YearPay.new(:on, 1, lump_alone: 1), [])) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(YearPay.new(:on, 1, other_information: [{"40", 1}]), [])) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(YearPay.new(:qc, 1, quebec_boxes: [{:J, 1}]), [])) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(%{one | catch: %Catch{type: :net, gross: 1}}, [])) end
      assert_raise ArgumentError, fn -> YearPay.new(:on, 1, catch: Catch.owner(1.5)) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(one, employment_code: :plumber)) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(one, employment_code: 12)) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(one, died: 1)) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(one, plans: [{:money_purchase, 1, 0, 0}])) end
      assert_raise ArgumentError, fn -> Slips.slips(year.(one, plans: [Plan.money_purchase(1.5)])) end
      assert_raise ArgumentError, fn -> Slips.slips(Year.new(2027, 26, pays: [%{place: :on}])) end
    end

    test "a slip for each province, in the order of the first pay in each, and the RL-1 slip for Quebec" do
      out =
        Year.new(2027, 26, dental_benefits_code: 3)
        |> Year.add(YearPay.new(:on, 300_000, cpp: 17_049, ei: 4_920, federal_tax: 30_000, provincial_tax: 15_000, other_information: [{40, 10_000}]))
        |> Year.add(
          YearPay.new(:qc, 300_000, cpp: 18_000, ei: 3_900, qpip: 1_290, federal_tax: 25_000, provincial_tax: 35_000, other_income: [{"RJ", 50_000}])
        )
        |> Year.add(YearPay.new(:on, 200_000, union_dues: 2_500, donations: 1_000, pension_contributions: 8_000))
        |> Slips.slips!()

      assert [%T4{place: :on} = on, %T4{place: :qc} = qc] = out.t4
      assert {on.employment_income, on.cpp, on.qpp, on.ei, on.income_tax} == {500_000, 17_049, nil, 4_920, 45_000}
      assert {on.union_dues, on.donations, on.pension_contributions, on.dental_benefits_code} == {2_500, 1_000, 8_000, 3}
      assert {T4.code(on, 40), T4.code(on, 42), on.qpip, on.qpip_insurable_earnings} == {10_000, nil, nil, nil}
      assert {qc.employment_income, qc.cpp, qc.qpp, qc.income_tax, qc.qpip} == {300_000, nil, 18_000, 25_000, 1_290}
      assert not on.cpp_exempt and not on.ei_exempt and not on.qpip_exempt and not qc.qpip_exempt
      rl1 = out.rl1
      assert {rl1.employment_income, rl1.qpp, rl1.income_tax, rl1.qpip} == {300_000, 18_000, 35_000, 1_290}
      assert {rl1.other_income, rl1.other_income_code, Rl1.box_o(rl1, "RJ"), Rl1.box_o(rl1, "RA")} == {50_000, "RJ", 50_000, nil}
      # The CPP and the pensionable earnings on the T4 slip of Ontario.
      assert {Rl1.code(rl1, "B-1"), Rl1.code(rl1, "G-2"), Rl1.code(rl1, "A-1"), Rl1.lettered_box(rl1, "J")} == {17_049, 500_000, nil, nil}
    end

    test "an employee abroad has the country in box 10, and the rules of the provinces other than Quebec" do
      out = Year.new(2026, 52, employment_code: :abroad) |> Year.add(YearPay.new(:other_country, 100_000, cpp: 5_550)) |> Slips.slips!()
      assert {hd(out.t4).place, hd(out.t4).employment_code, out.rl1} == {:other_country, :abroad, nil}
      for number <- 11..17, do: assert(number |> Year.employment_code() |> Year.employment_code_number() == number)
      assert {Year.employment_code(10), Year.employment_code(18)} == {nil, nil}
    end

    test "the pension adjustment and its limits" do
      plans = [Plan.money_purchase(400_000, forfeitures: 10_000), Plan.defined_benefit(30_000)]
      year = Year.new(2027, 26, plans: plans, pays: [YearPay.new(:on, 3_000_000), YearPay.new(:ab, 1_000_000)])
      out = Slips.slips!(year)
      # $4,100 and 9 × $300 − $600: $6,200, divided 3 to 1.
      assert Enum.map(out.t4, & &1.pension_adjustment) == [465_000, 155_000]
      assert out.pension_limits == %PensionLimits{maximum: 720_000, excess: 0, profit_sharing_maximum: 720_000, profit_sharing_excess: 0}
      died = Slips.slips!(%{year | died: true})
      assert {Enum.map(died.t4, & &1.pension_adjustment), died.pension_limits} == {[nil, nil], nil}
    end
  end

  # A year of pays for one employee. Each pay is worked out by `PayrollCa.calculate/2` for the edition of its
  # date, with the year so far, and goes into the `Year` through `YearPay.from_pay/2`. `totals` is what the pays
  # withheld, `cpp_ytd` and `cpp2_ytd` the year so far in the plan of the current province, and `other` the
  # contributions to the other plan before a move.
  @totals %{
    income: 0,
    pensionable: 0,
    insurable: 0,
    cpp: 0,
    cpp2: 0,
    ei: 0,
    qpip: 0,
    federal_tax: 0,
    provincial_tax: 0,
    pension_contributions: 0,
    union_dues: 0
  }

  defp employee(calendar_year, pay_periods) do
    %{year: Year.new(calendar_year, pay_periods), calendar_year: calendar_year, totals: @totals, cpp_ytd: 0, cpp2_ytd: 0, other: nil, pays: 0}
  end

  # The employee moves between Quebec and another province: the contributions so far are to the other plan.
  defp moves(e), do: %{e | other: {e.cpp_ytd, e.cpp2_ytd}, cpp_ytd: 0, cpp2_ytd: 0}

  # Works out one pay, and adds it to the year.
  defp pay(e, place, amount, options \\ []) do
    periods = e.year.pay_periods
    # The pays are spread over the year, so a year with an edition in July uses both.
    month = div(min(e.pays, periods - 1) * 12, periods) + 1
    {:ok, edition} = Edition.for_date(Date.new!(e.calendar_year, month, 15))
    t = e.totals
    so_far = [pensionable_ytd: t.pensionable, cpp_ytd: e.cpp_ytd, cpp2_ytd: e.cpp2_ytd, ei_ytd: t.ei, insurable_ytd: t.insurable, qpip_ytd: t.qpip]
    moved = if e.other, do: [moved: {elem(e.other, 0), elem(e.other, 1), t.insurable}], else: []
    request = Request.salary(place, periods, amount, options ++ so_far ++ moved)
    result = PayrollCa.calculate!(request, edition)
    lump = if request.lump_sum, do: request.lump_sum.amount, else: 0
    lump_deductions = if request.lump_sum, do: request.lump_sum.deductions, else: 0

    totals = %{
      income: t.income + request.pay + lump,
      pensionable: t.pensionable + (request.pensionable_pay || request.pay) + lump,
      insurable: t.insurable + (request.insurable_pay || request.pay) + lump,
      cpp: t.cpp + result.cpp,
      cpp2: t.cpp2 + result.cpp2,
      ei: t.ei + result.ei,
      qpip: t.qpip + result.qpip,
      federal_tax: t.federal_tax + result.federal_tax + (result.federal_lump_tax || 0) + request.additional_tax,
      provincial_tax: t.provincial_tax + result.provincial_tax + (result.provincial_lump_tax || 0),
      pension_contributions: t.pension_contributions + request.pension_contributions + lump_deductions,
      union_dues: t.union_dues + request.union_dues
    }

    # What the pay did not take home is on the slips, but for the payroll tax of the territories.
    from = YearPay.from_pay(request, result)
    on_the_slips = from.federal_tax + from.provincial_tax + from.cpp + from.cpp2 + from.ei + from.qpip + from.pension_contributions + from.union_dues
    assert on_the_slips + (result.territorial_tax || 0) == request.pay + lump - result.net_pay
    assert from.qpip_eligible_pay != nil == (place == :qc)
    %{e | year: Year.add(e.year, from), totals: totals, cpp_ytd: e.cpp_ytd + result.cpp, cpp2_ytd: e.cpp2_ytd + result.cpp2, pays: e.pays + 1}
  end

  defp times(e, n, f), do: Enum.reduce(1..n, e, fn k, e -> f.(e, k) end)

  defp opt(0), do: nil
  defp opt(x), do: x

  defp edition(year), do: Edition.for_date(Date.new!(year, 1, 1)) |> elem(1)

  # The slips of a year in one province have the totals of the pays.
  defp one_province(e, place) do
    out = Slips.slips!(e.year)
    {t, edition} = {e.totals, edition(e.calendar_year)}
    assert [s] = out.t4
    quebec = place == :qc
    assert s.place == place
    assert s.employment_income == opt(t.income)
    assert {s.cpp, s.cpp2} == if(quebec, do: {nil, nil}, else: {opt(t.cpp), opt(t.cpp2)})
    assert {s.qpp, s.qpp2} == if(quebec, do: {opt(t.cpp), opt(t.cpp2)}, else: {nil, nil})
    assert s.ei == opt(t.ei)
    assert s.qpip == opt(t.qpip)
    assert s.income_tax == opt(if(quebec, do: t.federal_tax, else: t.federal_tax + t.provincial_tax))
    assert s.pension_contributions == opt(t.pension_contributions)
    assert s.union_dues == opt(t.union_dues)
    assert s.insurable_earnings == min(t.insurable, edition.ei.max_insurable)
    assert s.pensionable_earnings == min(t.pensionable, edition.cpp.yampe)
    assert not s.cpp_exempt and not s.ei_exempt and not s.qpip_exempt
    assert out.rl1 != nil == quebec

    if r = out.rl1 do
      assert {r.employment_income, r.qpp, r.qpp2, r.ei, r.qpip} == {opt(t.income), opt(t.cpp), opt(t.cpp2), opt(t.ei), opt(t.qpip)}
      assert {r.income_tax, r.pension_contributions, r.union_dues} == {opt(t.provincial_tax), opt(t.pension_contributions), opt(t.union_dues)}
      assert r.pensionable_earnings == min(t.pensionable, if(t.cpp2 == 0, do: edition.cpp.ympe, else: edition.cpp.yampe))
      assert r.qpip_insurable_earnings == min(t.insurable, edition.quebec.qpip_max_insurable)
      assert r.blank_box_codes == [] and r.lettered_boxes == [] and r.other_income == nil
    end

    out
  end

  # Nothing is short and nothing is over.
  defp exact(r, quebec) do
    zero = if quebec, do: nil, else: 0
    assert {r.cpp_short, r.cpp_over, r.cpp2_short, r.cpp2_over} == {zero, zero, zero, zero}
    assert {r.ei_short, r.ei_over, r.owed} == {0, 0, 0}
  end

  # Correct deductions pay by pay are within the rounding of the yearly amounts. Each pay rounds to the cent, so
  # a shortfall is at most half a cent a pay, and half a cent: `2 * short <= pays + 1` (`Pier.cpp_short` and
  # `Pier.ei_short` of the spec). The exemption for one pay drops a fraction of a cent, so the CPP of a whole year
  # can also be over by the rate on less than a cent a pay.
  defp within_rounding(r, pays) do
    short = div(pays + 1, 2)

    for {name, x, most} <- [
          {:cpp_short, r.cpp_short || 0, short},
          {:cpp_over, r.cpp_over || 0, short + 1},
          {:cpp2_short, r.cpp2_short || 0, short},
          {:cpp2_over, r.cpp2_over || 0, short},
          {:ei_short, r.ei_short, short},
          {:ei_over, r.ei_over, short}
        ] do
      assert x <= most, "#{name} is #{x}, more than #{most} cents for #{pays} pays: #{inspect(r)}"
    end
  end

  describe "from_pay" do
    test "an employee over every maximum: the contributions are the maximums, and the review has nothing short or over" do
      for {year, place, periods} <- [{2027, :on, 26}, {2027, :qc, 26}, {2026, :ab, 24}, {2026, :qc, 52}, {2025, :bc, 12}, {2024, :ns, 52}] do
        e =
          times(employee(year, periods), periods, fn e, _ ->
            pay(e, place, div(24_000_000, periods), pension_contributions: 20_000, union_dues: 2_500)
          end)

        edition = edition(year)
        quebec = place == :qc
        assert e.totals.cpp == if(quebec, do: edition.quebec.qpp_max_total, else: edition.cpp.max_total)
        assert e.totals.cpp2 == edition.cpp.max2
        assert e.totals.ei == if(quebec, do: edition.quebec.ei_max_premium, else: edition.ei.max_premium)
        out = one_province(e, place)
        exact(out.review, quebec)
      end
    end

    test "an employee under the maximums: the slips have the totals, and the review is within the rounding of the pays" do
      for {year, place, periods, amount} <- [
            {2027, :on, 26, 250_000},
            {2027, :qc, 52, 120_000},
            {2026, :mb, 24, 312_533},
            {2026, :qc, 26, 281_777},
            {2025, :nt, 12, 612_345},
            {2024, :sk, 52, 98_765},
            {2027, :nl, 26, 310_000}
          ] do
        options = [pension_contributions: div(amount, 25), union_dues: 1_234, additional_tax: 1_000]
        e = times(employee(year, periods), periods, fn e, _ -> pay(e, place, amount, options) end)
        out = one_province(e, place)
        within_rounding(out.review, periods)
        IO.puts("from_pay: #{year} #{place} #{periods} pays of #{amount}: #{inspect(Map.from_struct(out.review))}")
      end
    end

    test "with whole cents and an exemption that divides by the pay periods, nothing is short or over" do
      # 20 pays of $4,000.00 in 2027.
      e = times(employee(2027, 20), 20, fn e, _ -> pay(e, :on, 400_000) end)
      exact(one_province(e, :on).review, false)
    end

    test "a bonus with a pay, and a bonus paid alone after the last pay of the year" do
      for place <- [:ab, :qc] do
        e =
          times(employee(2026, 26), 26, fn e, k ->
            pay(e, place, 230_000, if(k == 10, do: [bonus: 500_000, lump_deductions: 50_000], else: []))
          end)

        e = pay(e, place, 0, bonus: 300_000, last_regular_pay: 230_000)
        # The bonus is in every amount, and the pay alone does not count as a pay with pensionable earnings.
        assert e.totals.income == 26 * 230_000 + 800_000
        assert e.totals.pension_contributions == 50_000
        assert Enum.count(e.year.pays, & &1.lump_alone) == 1
        out = one_province(e, place)
        within_rounding(out.review, 27)
        IO.puts("from_pay: 2026 #{place} with bonuses: #{inspect(Map.from_struct(out.review))}")
      end
    end

    test "an employee who moves from Ontario to Quebec in July: two T4 slips and the RL-1 slip share the maximums" do
      e = times(employee(2027, 24), 12, fn e, _ -> pay(e, :on, 500_000) end)
      before = e.totals
      e = moves(%{e | totals: %{@totals | pensionable: before.pensionable, insurable: before.insurable, ei: before.ei}})
      e = times(e, 12, fn e, _ -> pay(e, :qc, 500_000) end)
      later = e.totals
      out = Slips.slips!(e.year)
      edition = edition(2027)
      assert [%T4{place: :on} = on, %T4{place: :qc} = qc] = out.t4
      assert {on.employment_income, on.cpp, on.cpp2, on.ei} == {6_000_000, opt(before.cpp), opt(before.cpp2), opt(before.ei)}
      assert {qc.employment_income, qc.qpp, qc.qpp2, qc.ei} == {6_000_000, opt(later.cpp), opt(later.cpp2), opt(later.ei - before.ei)}
      assert on.income_tax == opt(before.federal_tax + before.provincial_tax)
      assert qc.income_tax == opt(later.federal_tax)
      # The earliest pays use the maximums first.
      assert on.pensionable_earnings + qc.pensionable_earnings == edition.cpp.yampe
      assert on.insurable_earnings + qc.insurable_earnings == edition.ei.max_insurable
      assert {on.pensionable_earnings, on.insurable_earnings} == {6_000_000, 6_000_000}
      rl1 = out.rl1
      assert {rl1.qpp, rl1.qpp2, rl1.income_tax, rl1.qpip} == {opt(later.cpp), opt(later.cpp2), opt(later.provincial_tax), opt(later.qpip)}
      assert {Rl1.code(rl1, "B-1"), Rl1.code(rl1, "B-2"), Rl1.code(rl1, "G-2")} == {opt(before.cpp), opt(before.cpp2), 6_000_000}
      assert rl1.pensionable_earnings == qc.pensionable_earnings
      within_rounding(out.review, 24)
      IO.puts("from_pay: 2027 Ontario then Quebec: #{inspect(Map.from_struct(out.review))}")
    end

    test "field by field: the exemptions, the tax that the employee asked for, a commission, and pay that varies" do
      {:ok, edition} = Edition.for_date(~D[2027-03-12])
      from = fn request -> YearPay.from_pay(request, PayrollCa.calculate!(request, edition)) end

      plain = from.(Request.salary(:on, 26, 250_000, additional_tax: 5_000, union_dues: 2_500, pension_contributions: 10_000))
      assert {plain.place, plain.employment_income} == {:on, 250_000}
      assert {plain.pensionable_pay, plain.insurable_pay, plain.qpip_eligible_pay} == {250_000, 250_000, nil}
      assert {plain.union_dues, plain.pension_contributions, plain.donations, plain.lump_alone} == {2_500, 10_000, 0, false}
      assert {plain.other_information, plain.quebec_income, plain.days_worked, plain.catch} == {[], nil, nil, nil}
      without = from.(Request.salary(:on, 26, 250_000, union_dues: 2_500, pension_contributions: 10_000))
      assert plain.federal_tax == without.federal_tax + 5_000
      assert plain.provincial_tax == without.provincial_tax

      # The parts of the pay, and the exemptions.
      parts = from.(Request.salary(:on, 26, 250_000, pensionable_pay: 200_000, insurable_pay: 210_000, bonus: 40_000))
      assert {parts.employment_income, parts.pensionable_pay, parts.insurable_pay} == {290_000, 240_000, 250_000}
      exempt = from.(Request.salary(:on, 26, 250_000, cpp_exempt: true, ei_exempt: true))
      assert {exempt.pensionable_pay, exempt.insurable_pay, exempt.cpp, exempt.ei} == {0, 0, 0, 0}
      slip = Year.new(2027, 26, pays: [exempt]) |> Slips.slips!() |> Map.fetch!(:t4) |> hd()
      assert slip.cpp_exempt and slip.ei_exempt and not slip.qpip_exempt
      assert {slip.pensionable_earnings, slip.insurable_earnings} == {0, 0}

      # Quebec: QPIP, and the pay that Quebec income tax is on.
      quebec = from.(Request.salary(:qc, 52, 120_000, qpip_eligible_pay: 110_000, quebec: [taxable_pay: 115_000]))
      assert {quebec.qpip_eligible_pay, quebec.quebec_income} == {110_000, 115_000}
      assert 0 < quebec.qpip and 0 < quebec.provincial_tax
      exempt = from.(Request.salary(:qc, 52, 120_000, qpip_exempt: true))
      assert {exempt.qpip_eligible_pay, exempt.qpip} == {0, 0}

      # A commission with Form TD1X has the year's deductions, which are not from this pay.
      request = Request.commission(:mb, 800_000, 9_000_000, 1_200_000, days_since_last: 30, union_dues: 50_000)
      result = PayrollCa.calculate!(request, edition)
      commission = YearPay.from_pay(request, result)
      assert {commission.union_dues, commission.pension_contributions} == {0, 0}
      assert commission.federal_tax + commission.provincial_tax == result.tax

      # Outside Quebec, pay that varies has only the total of the tax.
      request = Request.salary(:ns, 52, 130_000, varies: [period_number: 10, pay_ytd: 900_000])
      result = PayrollCa.calculate!(request, edition)
      varies = YearPay.from_pay(request, result)
      assert {result.federal_tax, varies.federal_tax, varies.provincial_tax} == {nil, result.tax, 0}
    end
  end
end
