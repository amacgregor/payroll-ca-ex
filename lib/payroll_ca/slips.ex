defmodule PayrollCa.Slips do
  @moduledoc """
  T4 and RL-1 slips for one employee's year.

  Give every pay of the calendar year, in order. You get back one T4 slip for each province of employment, the
  RL-1 slip if there was a pay in Quebec, and the review that the CRA makes of the slips (`PayrollCa.Review`).

      iex> alias PayrollCa.Slips.{Year, YearPay}
      iex> # 2027, paid every two weeks: two pays of $3,000 in Ontario.
      iex> pay = YearPay.new(:on, 300_000, cpp: 17_049, ei: 4_920, federal_tax: 30_000, provincial_tax: 15_000)
      iex> {:ok, out} = Year.new(2027, 26, dental_benefits_code: 3) |> Year.add(pay) |> Year.add(pay) |> PayrollCa.Slips.slips()
      iex> t4 = hd(out.t4)
      iex> {t4.employment_income, t4.cpp, t4.income_tax, t4.pensionable_earnings, t4.dental_benefits_code}
      {600_000, 34_098, 90_000, 600_000, 3}
      iex> PayrollCa.Slips.T4.code(t4, 40)
      nil
      iex> {out.rl1, out.review.owed, out.pension_limits}
      {nil, 0, nil}

  A pay can come from this library's own calculation: see `PayrollCa.Slips.YearPay.from_pay/2`.

  ## The rules

    * There is one T4 slip for each province of employment, in the order that the provinces first have a pay.
    * Boxes 24 (EI) and 26 (CPP or QPP) have earnings up to the year's maximum. The slips share it, and the
      earliest pays use it first. For box 26 it is the second maximum.
    * Box 22 is income tax without Quebec's, which is in box E of the RL-1 slip.
    * A box with nothing in it is blank: `nil`. Boxes 24 and 26 always have an amount.
    * Box 52, the pension adjustment, is divided between the slips by employment income.
    * The codes under "Other information" have limits. Code 40, for example, is part of box 14.

  Money is in cents.

  ## Refusals

  `slips/1` gives `{:error, %PayrollCa.Error{}}` with one of these codes:

    * `:negative`: an amount is negative. `field` is the name of the field, such as `:pay_periods`. For a pay it
      is such as `:"pays.employment_income"`, and for a plan `:plans`.
    * `:no_edition`: no edition, or no pension limit, on file for the calendar year.
    * `:no_pays`: a year with no pays.
    * `:pay_periods`: `pay_periods` is 0.
    * `:pensionable_months`: `pensionable_months` is over 12.
    * `:pensionable_earnings`: pensionable earnings outside Quebec with `pensionable_months` of 0.
    * `:dental`: `dental_benefits_code` is not from 1 to 5.
    * `:unknown_code`: a number that is not a code under "Other information" of the T4 slip. `field` is the
      number.
    * `:code`: the amount of an "Other information" code is more than what it is part of or over its maximum, or
      the code is not for this year or province. `field` is the number of the code.
    * `:code_not_for_work`: an "Other information" code that is for a worker who is not an employee, and not for
      the year's `employment_code`. `field` is the number of the code.
    * `:work_income`: a worker who is not an employee has `employment_income`. Box 14 is blank, and the income is
      in `other_information`.
    * `:work_cpp`: CPP or pensionable pay for a self-employed driver, barber, hairdresser or fisher.
    * `:days_worked`: `days_worked` is not from 0 to 7, has `insurable_pay` with it, or is not for a driver,
      barber or hairdresser.
    * `:catch`: a `catch` for a worker who is not a fisher, a `share` over 10000, or `crew` or `wages` for the
      type `:crew`.
    * `:abroad`: a pay outside Canada without the `employment_code` `:abroad`, a pay in Canada with it, or pays
      in more than one country.
    * `:quebec_only_field`: a field that is for a pay in Quebec only. `field` is the name, such as `:"pays.qpip"`.
    * `:unknown_name`: a name that is not one of the RL-1 slip's boxes, kinds of box O or codes. `field` is the
      field of the pay, such as `:"pays.quebec_boxes"`.
    * `:plan_offsets`: the offsets of the defined benefit plans add up to more than $600.
    * `:compensation`: `compensation` without `plans`.
    * `:rl1_amount`: an amount of the RL-1 slip is more than what it is part of. `field` is the box or code:
      `"R"`, `"A"`, `"A-1"`, `"D"` or `"211"`.
    * `:rl1_work`: for a worker who is not an employee, the RL-1 slip has only fees (RD) and commissions (RM) in
      box O. It needs them if Quebec income tax was withheld. A placement agency's worker has no rule.

  A value of the wrong type raises `ArgumentError`: a fraction for an amount, a place or an employment code that
  does not exist, or a pay that is not a `PayrollCa.Slips.YearPay`.
  """

  alias PayrollCa.Error
  alias PayrollCa.Pension.Plan
  alias PayrollCa.Rules
  alias PayrollCa.Slips.{Catch, PensionLimits, Result, Rl1, T4, Year, YearPay}

  @provinces [:ab, :bc, :mb, :nb, :nl, :ns, :nt, :nu, :on, :pe, :qc, :sk, :yt]
  @countries [:us, :other_country]

  # The amounts of a pay, and whether each can be `nil`.
  @pay_amounts [
    employment_income: false,
    pensionable_pay: true,
    insurable_pay: true,
    qpip_eligible_pay: true,
    federal_tax: false,
    provincial_tax: false,
    cpp: false,
    cpp2: false,
    ei: false,
    qpip: false,
    pension_contributions: false,
    union_dues: false,
    donations: false,
    quebec_income: true
  ]

  @doc """
  The slips of the year, and the CRA's review of them.

      iex> alias PayrollCa.Slips.{Rl1, T4, Year, YearPay}
      iex> {:ok, out} =
      ...>   Year.new(2027, 26)
      ...>   |> Year.add(YearPay.new(:on, 300_000, cpp: 17_049, ei: 4_920, federal_tax: 30_000, provincial_tax: 15_000, other_information: [{40, 10_000}]))
      ...>   |> Year.add(YearPay.new(:qc, 300_000, cpp: 18_000, ei: 3_900, qpip: 1_290, federal_tax: 25_000, provincial_tax: 35_000, other_income: [{"RJ", 50_000}]))
      ...>   |> PayrollCa.Slips.slips()
      iex> Enum.map(out.t4, &{&1.place, &1.employment_income, &1.cpp, &1.qpp, &1.income_tax})
      [{:on, 300_000, 17_049, nil, 45_000}, {:qc, 300_000, nil, 18_000, 25_000}]
      iex> T4.code(hd(out.t4), 40)
      10_000
      iex> {out.rl1.income_tax, Rl1.box_o(out.rl1, "RJ"), Rl1.code(out.rl1, "B-1"), Rl1.code(out.rl1, "G-2"), Rl1.lettered_box(out.rl1, "J")}
      {35_000, 50_000, 17_049, 300_000, nil}

      iex> {:error, error} = PayrollCa.Slips.Year.new(2027, 26) |> PayrollCa.Slips.slips()
      iex> error.code
      :no_pays
  """
  @spec slips(Year.t()) :: {:ok, Result.t()} | {:error, Error.t()}
  def slips(%Year{} = y) do
    shape!(y)
    work = Year.employment_code_number(y.employment_code)

    with :ok <-
           not_negative(
             pay_periods: y.pay_periods,
             pensionable_months: y.pensionable_months,
             ei_multiple: y.ei_multiple,
             compensation: y.compensation
           ),
         :ok <- dental(y.dental_benefits_code),
         {:ok, pays} <- each(y.pays, &read(&1, y.year, y.employment_code)),
         :ok <- one_country(y),
         :ok <- plans_not_negative(y.plans),
         plans = Enum.map(y.plans, &Plan.to_rule/1),
         rule = %{
           year: y.year,
           p: y.pay_periods,
           pm: y.pensionable_months,
           er: y.ei_multiple,
           pays: pays,
           kept: y.cpp_election_filed,
           plans: plans,
           died: y.died,
           work: work,
           dental: y.dental_benefits_code
         },
         {:ok, {slips, check}} <- Rules.T4.calculate(rule),
         {:ok, rl1} <- rl1(y.year, work, pays),
         :ok <- compensation(y) do
      # With work abroad every pay has the same place, which box 10 shows.
      abroad = if y.employment_code == :abroad, do: hd(y.pays).place

      {:ok,
       %Result{
         t4: Enum.map(slips, &T4.of(&1, abroad, y.employment_code)),
         rl1: rl1 && Rl1.of(rl1),
         review: PayrollCa.Review.Result.of(check),
         pension_limits: pension_limits(y, plans, slips)
       }}
    end
  end

  @doc """
  The same as `slips/1`, but it gives the result alone and raises the `PayrollCa.Error` of a refusal.

      iex> year = PayrollCa.Slips.Year.new(2026, 52, employment_code: :abroad, pays: [PayrollCa.Slips.YearPay.new(:other_country, 100_000, cpp: 5_550)])
      iex> slip = hd(PayrollCa.Slips.slips!(year).t4)
      iex> {slip.place, slip.employment_code, slip.employment_income}
      {:other_country, :abroad, 100_000}
  """
  @spec slips!(Year.t()) :: Result.t()
  def slips!(%Year{} = year) do
    case slips(year) do
      {:ok, result} -> result
      {:error, error} -> raise error
    end
  end

  # The first refusal of a list, or every result.
  defp each(xs, f) do
    Enum.reduce_while(xs, {:ok, []}, fn x, {:ok, done} ->
      case f.(x) do
        {:ok, v} -> {:cont, {:ok, [v | done]}}
        {:error, _} = refused -> {:halt, refused}
      end
    end)
    |> case do
      {:ok, done} -> {:ok, Enum.reverse(done)}
      refused -> refused
    end
  end

  defp not_negative(amounts) do
    case Enum.find(amounts, fn {_, v} -> v != nil and v < 0 end) do
      nil -> :ok
      {name, _} -> {:error, Error.negative(name)}
    end
  end

  defp dental(nil), do: :ok
  defp dental(d) when d in 1..5, do: :ok
  defp dental(_), do: {:error, Error.new(:dental, "dental_benefits_code must be from 1 to 5")}

  # With work abroad, there is a request for the United States and another for the other countries.
  defp one_country(%Year{employment_code: :abroad, pays: [first | rest]}) do
    if Enum.any?(rest, &(&1.place != first.place)), do: {:error, abroad()}, else: :ok
  end

  defp one_country(_year), do: :ok

  defp abroad do
    Error.new(:abroad, "with work abroad, every pay is in the United States or every pay is in another country; without it, none is")
  end

  defp plans_not_negative(plans) do
    # Each type of plan has its own amounts.
    negative = fn p -> p |> Plan.to_rule() |> Tuple.to_list() |> tl() |> Enum.any?(&(&1 < 0)) end
    if Enum.any?(plans, negative), do: {:error, Error.negative(:plans)}, else: :ok
  end

  defp rl1(year, work, pays) do
    if work in Rules.SelfEmployed.not_employees(), do: Rules.Rl1.worker(year, work, pays), else: Rules.Rl1.calculate(year, pays)
  end

  defp compensation(%Year{plans: [], compensation: c}) when c != nil, do: {:error, Error.new(:compensation, "compensation is for plans")}
  defp compensation(_year), do: :ok

  defp pension_limits(y, plans, slips) do
    {mp, limit} = {Rules.Pension.money_purchase_limit(y.year), Rules.Pension.benefit_limit(y.year)}

    if plans != [] and not y.died and mp != nil and limit != nil do
      earnings = y.compensation || slips |> Enum.map(&(&1.box14 || 0)) |> Enum.sum()
      l = Rules.Pension.limits(mp, limit, earnings, plans)
      %PensionLimits{maximum: l.most, excess: l.over, profit_sharing_maximum: l.profit_sharing_most, profit_sharing_excess: l.profit_sharing_over}
    end
  end

  # The codes that a catch sets.
  defp catch_codes(nil), do: {:ok, []}

  defp catch_codes(%Catch{} = c) do
    cond do
      Enum.any?([c.gross, c.crew, c.wages, c.share], &(&1 < 0)) -> {:error, Error.negative(:"pays.catch")}
      10_000 < c.share -> {:error, wrong_catch()}
      c.type == :crew and (c.crew != 0 or c.wages != 0) -> {:error, wrong_catch()}
      c.type == :owner -> {:ok, [{78, c.gross}, {79, Rules.SelfEmployed.fisher(true, c.gross, c.crew, c.wages, c.share)}]}
      true -> {:ok, [{80, Rules.SelfEmployed.fisher(false, c.gross, 0, 0, c.share)}]}
    end
  end

  defp wrong_catch, do: Error.new(:catch, "a catch is for a fisher, its share is at most 10000, and crew and wages are for an owner")

  # The pay as the rules read it: `readPay` of the oracle.
  defp read(%YearPay{} = x, year, work) do
    amounts = for {name, _} <- @pay_amounts, do: {:"pays.#{name}", Map.fetch!(x, name)}
    # The rules for work abroad are those outside Quebec.
    place =
      case {work == :abroad, x.place} do
        {true, country} when country in @countries -> :on
        {false, province} when province in @provinces -> province
        _ -> nil
      end

    codes = Enum.to_list(x.other_information)
    unknown = Enum.find(codes, fn {c, _} -> c not in Rules.T4.codes() end)

    with :ok <- not_negative(amounts),
         :ok <- if(place == nil, do: {:error, abroad()}, else: :ok),
         {:ok, fish} <- catch_codes(x.catch),
         :ok <- if(x.catch != nil and work != :fisher, do: {:error, wrong_catch()}, else: :ok),
         :ok <-
           if(unknown,
             do: {:error, Error.new(:unknown_code, "#{elem(unknown, 0)} is not a code under \"Other information\"", elem(unknown, 0))},
             else: :ok
           ),
         :ok <- if(Enum.any?(codes, fn {_, v} -> v < 0 end), do: {:error, Error.negative(:"pays.other_information")}, else: :ok),
         {:ok, week} <- week(x, year, work),
         quebec = place == :qc,
         :ok <- quebec_only(x, quebec),
         {:ok, boxes} <- names(x.quebec_boxes, Rules.Rl1.box_names(), :"pays.quebec_boxes"),
         {:ok, other_income} <- names(x.other_income, Rules.Rl1.kinds(), :"pays.other_income"),
         {:ok, quebec_codes} <- names(x.quebec_codes, Rules.Rl1.code_names(), :"pays.quebec_codes") do
      codes = codes ++ fish
      # A fisher's insurable earnings are the amounts in codes 79 and 80.
      net = codes |> Enum.filter(fn {c, _} -> c == 79 or c == 80 end) |> Enum.map(&elem(&1, 1)) |> Enum.sum()
      income = x.employment_income
      ie = x.insurable_pay || week || if(work == :fisher, do: net, else: income)
      pi = x.pensionable_pay || income
      ip = if quebec, do: x.qpip_eligible_pay || ie, else: 0

      {:ok,
       %{
         place: place,
         income: income,
         pi: pi,
         ie: ie,
         ip: ip,
         tax: x.federal_tax + if(quebec, do: 0, else: x.provincial_tax),
         c: x.cpp,
         c2: x.cpp2,
         ei: x.ei,
         qpip: x.qpip,
         rpp: x.pension_contributions,
         dues: x.union_dues,
         donations: x.donations,
         alone: x.lump_alone,
         pensionable: 0 < pi,
         insurable: 0 < ie,
         eligible: 0 < ip,
         codes: codes,
         income_a: x.quebec_income || income,
         quebec_tax: if(quebec, do: x.provincial_tax, else: 0),
         boxes: boxes,
         other_income: other_income,
         quebec_codes: quebec_codes
       }}
    end
  end

  # A week's insurable earnings from the days worked, if they are given.
  defp week(%YearPay{days_worked: nil}, _year, _work), do: {:ok, nil}

  defp week(%YearPay{days_worked: d} = x, year, work) do
    e = Rules.Pier.edition_of(year)

    cond do
      d not in 0..7 or work not in [:driver, :barber] or x.insurable_pay != nil ->
        {:error, Error.new(:days_worked, "days_worked must be from 0 to 7, without insurable_pay, and is for a driver, barber or hairdresser")}

      e == nil ->
        {:error, Rules.Pier.no_edition()}

      true ->
        {:ok, Rules.SelfEmployed.week(e.ei.max_insurable, d)}
    end
  end

  defp quebec_only(_x, true), do: :ok

  defp quebec_only(x, false) do
    given = [
      qpip_eligible_pay: x.qpip_eligible_pay != nil,
      qpip: x.qpip != 0,
      quebec_income: x.quebec_income != nil,
      quebec_boxes: not Enum.empty?(x.quebec_boxes),
      other_income: not Enum.empty?(x.other_income),
      quebec_codes: not Enum.empty?(x.quebec_codes)
    ]

    case Enum.find(given, &elem(&1, 1)) do
      nil -> :ok
      {name, _} -> {:error, Error.new(:quebec_only_field, "pays.#{name} is for Quebec only", :"pays.#{name}")}
    end
  end

  # The amounts under the names of the RL-1 slip, if every name is one of them.
  defp names(given, known, field) do
    given = Enum.to_list(given)

    cond do
      Enum.any?(given, fn {k, _} -> k not in known end) -> {:error, Error.new(:unknown_name, "unknown name in #{field}", field)}
      Enum.any?(given, fn {_, v} -> v < 0 end) -> {:error, Error.negative(field)}
      true -> {:ok, given}
    end
  end

  # Raises for a value of the wrong type.
  defp shape!(%Year{} = y) do
    integer!(y.year, :year, false)
    integer!(y.pay_periods, :pay_periods, false)
    integer!(y.pensionable_months, :pensionable_months, false)
    integer!(y.ei_multiple, :ei_multiple, false)
    integer!(y.compensation, :compensation, true)
    integer!(y.dental_benefits_code, :dental_benefits_code, true)
    boolean!(y.died, :died)
    boolean!(y.cpp_election_filed, :cpp_election_filed)

    if y.employment_code != nil and Year.employment_code_number(y.employment_code) == nil,
      do: raise(ArgumentError, "employment_code must be an employment code such as :barber, got: #{inspect(y.employment_code)}")

    if not is_list(y.pays), do: raise(ArgumentError, "pays must be a list, got: #{inspect(y.pays)}")
    if not is_list(y.plans), do: raise(ArgumentError, "plans must be a list, got: #{inspect(y.plans)}")
    Enum.each(y.pays, &pay_shape!/1)
    Enum.each(y.plans, &plan_shape!/1)
  end

  defp pay_shape!(%YearPay{} = x) do
    if x.place not in @provinces and x.place not in @countries,
      do: raise(ArgumentError, "place must be one of #{inspect(@provinces ++ @countries)}, got: #{inspect(x.place)}")

    Enum.each(@pay_amounts, fn {name, optional} -> integer!(Map.fetch!(x, name), name, optional) end)
    integer!(x.days_worked, :days_worked, true)
    boolean!(x.lump_alone, :lump_alone)
    Catch.cast(x.catch)
    pairs!(x.other_information, :other_information, &is_integer/1)
    pairs!(x.quebec_boxes, :quebec_boxes, &is_binary/1)
    pairs!(x.other_income, :other_income, &is_binary/1)
    pairs!(x.quebec_codes, :quebec_codes, &is_binary/1)
  end

  defp pay_shape!(other), do: raise(ArgumentError, "a pay must be a PayrollCa.Slips.YearPay, got: #{inspect(other)}")

  defp plan_shape!(%Plan{type: type} = p) when type in [:money_purchase, :profit_sharing, :defined_benefit] do
    Enum.each([:contributions, :forfeitures, :surplus, :paid_out, :benefit, :offset], &integer!(Map.fetch!(p, &1), &1, false))
  end

  defp plan_shape!(other), do: raise(ArgumentError, "a plan must be a PayrollCa.Pension.Plan, got: #{inspect(other)}")

  defp pairs!(given, name, key?) when is_list(given) or (is_map(given) and not is_struct(given)) do
    Enum.each(given, fn
      {k, v} when is_integer(v) -> if not key?.(k), do: raise(ArgumentError, "#{name} has the name #{inspect(k)}, which is of the wrong type")
      other -> raise ArgumentError, "#{name} must have pairs of a name and an integer amount, got: #{inspect(other)}"
    end)
  end

  defp pairs!(given, name, _key?), do: raise(ArgumentError, "#{name} must be a list of pairs or a map, got: #{inspect(given)}")

  defp integer!(v, _name, _optional) when is_integer(v), do: :ok
  defp integer!(nil, _name, true), do: :ok
  defp integer!(v, name, _optional), do: raise(ArgumentError, "#{name} must be an integer, got: #{inspect(v)}")

  defp boolean!(v, _name) when is_boolean(v), do: :ok
  defp boolean!(v, name), do: raise(ArgumentError, "#{name} must be true or false, got: #{inspect(v)}")
end
