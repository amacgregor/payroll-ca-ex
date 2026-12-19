defmodule PayrollCa.Request do
  @moduledoc """
  One pay: everything an employer knows about it. Start with `salary/4` or `commission/5`, and pass the request
  to `PayrollCa.calculate/2`.

      iex> request = PayrollCa.Request.salary(:on, 26, 250_000, union_dues: 2_500, cpp_ytd: 13_601)
      iex> {request.place, request.pay_periods, request.pay, request.union_dues}
      {:on, 26, 250000, 2500}

  Money is in cents. Year-to-date amounts never include this pay. A field whose default is `nil` is optional, and
  its description says what the calculation uses without it.

  A request is one of:

    * a regular pay;
    * a regular pay with a lump sum (`lump_sum`): a bonus, or a retroactive increase;
    * pay that varies (`varies`): T4127's Option 2, and section 2.2 of TP-1015.F;
    * a commission with Form TD1X (`commission`).

  ## Fields

  | Field | Default | What it is |
  |---|---|---|
  | `place` | | Where the employee reports for work: `:ab`, `:bc`, `:mb`, `:nb`, `:nl`, `:ns`, `:nt`, `:nu`, `:on`, `:pe`, `:qc`, `:sk` or `:yt`. Spec: `province` |
  | `pay_periods` | `nil` | Pay periods in the year. A commission needs it only for Quebec income tax. Spec: `P` |
  | `period_number` | `nil` | The number of this pay period, from 1, for pay that varies. Spec: `n` |
  | `pay` | | The pay that income tax is on. Spec: `I` or `G` |
  | `pensionable_pay` | `nil` | The pensionable part, without any lump sum, if not `pay`. Spec: `PI` |
  | `insurable_pay` | `nil` | The insurable part, if not `pay`. Spec: `IE` |
  | `qpip_eligible_pay` | `nil` | The part eligible for QPIP, if not the insurable part. Spec: `IP` |
  | `whole_pay` | `nil` | The whole pay, if more than the pensionable part. The published rules do not use it. Spec: `GROSS` |
  | `cash_pay` | `nil` | The part that is paid in money, if not all. Spec: `CASH` |
  | `federal_claim` | `nil` | The federal claim amount from Form TD1, if not the basic personal amount. Spec: `TC` |
  | `provincial_claim` | `nil` | The provincial claim amount from the provincial TD1, if not the basic amount. Spec: `TCP` |
  | `formula_claims` | `false` | Work out the claim amounts that are not given by T4127's formulas, as for an employee with no TD1. Spec: `formulaClaims` |
  | `pension_contributions` | 0 | Contributions to a registered pension plan, RRSP or similar plan, from this pay. Spec: `F` |
  | `support_payments` | 0 | Alimony or maintenance by court order. Spec: `F2` |
  | `union_dues` | 0 | Union dues. Spec: `U1` |
  | `additional_tax` | 0 | Additional tax the employee asked for. Spec: `L` |
  | `extras` | all zero | The less common deductions and credits: a `PayrollCa.Request.Extras` |
  | `pensionable_months` | 12 | Months in the year that CPP or QPP applies. Spec: `PM` |
  | `pensionable_ytd` | 0 | Pensionable earnings so far this year. Spec: `PIYTD` |
  | `cpp_ytd` | 0 | CPP or QPP contributions so far. Spec: `D` |
  | `cpp2_ytd` | 0 | Second contributions (CPP2 or QPP2) so far. Spec: `D2` |
  | `ei_ytd` | 0 | EI premiums so far. Spec: `D1` |
  | `insurable_ytd` | `nil` | Insurable earnings so far. Needed after a move. Spec: `IEYTD` |
  | `qpip_ytd` | 0 | QPIP premiums so far. Spec: `QPIPYTD` |
  | `moved` | `false` | A move between Quebec and another province this year, with the same employer |
  | `other_plan_cpp_ytd` | 0 | Contributions this year to the other plan, QPP or CPP, before the move. Spec: `DT` |
  | `other_plan_cpp2_ytd` | 0 | Second contributions this year to the other plan. Spec: `D2T` |
  | `cpp_exempt` | `false` | Exempt from CPP or QPP. Spec: `CPPX` |
  | `ei_exempt` | `false` | Exempt from EI. Spec: `EIX` |
  | `qpip_exempt` | `false` | Exempt from QPIP. Spec: `QPIPX` |
  | `pension_income` | `false` | Pension income: no contributions. Spec: `PENSION` |
  | `lump_sum` | `nil` | A bonus or a retroactive increase: a `PayrollCa.Request.LumpSum` |
  | `last_regular_pay` | `nil` | The most recent regular pay, for a lump sum with no regular pay. Spec: `LASTI` |
  | `earlier_lump_sums` | 0 | Earlier lump sums this year. Spec: `B1` |
  | `earlier_lump_deductions` | 0 | Deductions from the earlier lump sums. Spec: `F4` |
  | `earlier_lump_additional_cpp` | 0 | Additional CPP on the earlier lump sums. Spec: `F5BYTD` |
  | `varies` | `nil` | Pay that varies: a `PayrollCa.Request.Varies`. Spec: `option2` |
  | `commission` | `nil` | A commission with Form TD1X: a `PayrollCa.Request.Commission` |
  | `quebec` | defaults | What only Quebec's calculation uses: a `PayrollCa.Request.Quebec` |
  | `employer` | defaults | What the employer's share needs: a `PayrollCa.Request.Employer` |
  | `territorial_pay` | `nil` | The pay that the payroll tax of the Northwest Territories or Nunavut is on, if not all of it. Elsewhere, what an employee earned in either one. Spec: `PTPAY` |

  ## Options

  `salary/4`, `commission/5` and `put/2` take a keyword list. A key is a field above, or one of the options
  below. A value is checked when the request is calculated, and not before.

  The value of `extras`, `quebec`, `employer`, `lump_sum`, `varies` or `commission` is the struct, or a keyword
  list of its fields. A keyword list changes only the fields that it names.

  | Option | Value | What it sets |
  |---|---|---|
  | `bonus` | cents | A bonus paid with this pay. It keeps the lump sum's deductions. Spec: `B` |
  | `retroactive` | cents | A retroactive pay increase paid with this pay. The published rules tax it like a bonus. Spec: `RETRO` |
  | `lump_deductions` | cents | Deductions taken from the bonus or the retroactive increase. Spec: `F3` |
  | `earlier_lump_sums` | cents, or `{total, deductions, additional_cpp}` | Lump sums paid earlier this year. The tuple also sets the deductions taken from them and the additional CPP on them. Spec: `B1`, `F4` and `F5BYTD` |
  | `varies` | keyword list | Pay that varies. The list has the fields of `PayrollCa.Request.Varies`, and `period_number`. Spec: `option2` and `n` |
  | `moved` | `true`, or `{other_plan_cpp_ytd, other_plan_cpp2_ytd, insurable_ytd}` | The employee moved between Quebec and another province this year. The tuple has the contributions to the other plan before the move, and the insurable earnings of the whole year so far. Spec: `DT`, `D2T` and `IEYTD` |
  | `claims_by_formula` | boolean | The same as `formula_claims`. Spec: `formulaClaims` |
  | `days_since_last` | days | For a commission: days since the last commission payment. Spec: `N` |
  | `quebec_periods` | `{pay_periods, period_number}` | For a commission in Quebec: the pay periods in the year and the number of this one, which Quebec income tax needs. Spec: `P` and `n` |
  | `quebec_claim` | cents | Personal tax credits from Quebec's form TP-1015.3-V. Spec: `QE` |
  | `workers_comp_rate` | thousandths of a percent | The workers' compensation rate. Spec: `WCBRATE` |
  | `workers_comp_ytd` | cents | Assessable earnings for workers' compensation so far this year. Spec: `WCBYTD` |
  | `ei_multiple` | parts per 10,000 | The employer's EI multiple, for an employer with a reduced rate. Spec: `ER` |
  | `health_fund` | `{annual_payroll, sector}` | Quebec's health services fund: the employer's total payroll for the year, and its sector. Spec: `HSFPAYROLL` and `HSFSECTOR` |
  | `health_fund_relief` | `:none`, `:half` or `:full` | The health services fund's exemption for agriculture, forestry and fishing. Spec: `HSFEXEMPT` |

  An unknown key raises `ArgumentError`.
  """

  alias PayrollCa.Request.{Commission, Employer, Extras, LumpSum, Quebec, Varies}

  @enforce_keys [:place, :pay]
  defstruct place: nil,
            pay_periods: nil,
            period_number: nil,
            pay: nil,
            pensionable_pay: nil,
            insurable_pay: nil,
            qpip_eligible_pay: nil,
            whole_pay: nil,
            cash_pay: nil,
            federal_claim: nil,
            provincial_claim: nil,
            formula_claims: false,
            pension_contributions: 0,
            support_payments: 0,
            union_dues: 0,
            additional_tax: 0,
            extras: %Extras{},
            pensionable_months: 12,
            pensionable_ytd: 0,
            cpp_ytd: 0,
            cpp2_ytd: 0,
            ei_ytd: 0,
            insurable_ytd: nil,
            qpip_ytd: 0,
            moved: false,
            other_plan_cpp_ytd: 0,
            other_plan_cpp2_ytd: 0,
            cpp_exempt: false,
            ei_exempt: false,
            qpip_exempt: false,
            pension_income: false,
            lump_sum: nil,
            last_regular_pay: nil,
            earlier_lump_sums: 0,
            earlier_lump_deductions: 0,
            earlier_lump_additional_cpp: 0,
            varies: nil,
            commission: nil,
            quebec: %Quebec{},
            employer: %Employer{},
            territorial_pay: nil

  @typedoc "A province or territory, as a lowercase atom. Spec: `province`"
  @type place :: :ab | :bc | :mb | :nb | :nl | :ns | :nt | :nu | :on | :pe | :qc | :sk | :yt

  @type t :: %__MODULE__{
          place: place,
          pay_periods: integer | nil,
          period_number: integer | nil,
          pay: integer,
          pensionable_pay: integer | nil,
          insurable_pay: integer | nil,
          qpip_eligible_pay: integer | nil,
          whole_pay: integer | nil,
          cash_pay: integer | nil,
          federal_claim: integer | nil,
          provincial_claim: integer | nil,
          formula_claims: boolean,
          pension_contributions: integer,
          support_payments: integer,
          union_dues: integer,
          additional_tax: integer,
          extras: Extras.t(),
          pensionable_months: integer,
          pensionable_ytd: integer,
          cpp_ytd: integer,
          cpp2_ytd: integer,
          ei_ytd: integer,
          insurable_ytd: integer | nil,
          qpip_ytd: integer,
          moved: boolean,
          other_plan_cpp_ytd: integer,
          other_plan_cpp2_ytd: integer,
          cpp_exempt: boolean,
          ei_exempt: boolean,
          qpip_exempt: boolean,
          pension_income: boolean,
          lump_sum: LumpSum.t() | nil,
          last_regular_pay: integer | nil,
          earlier_lump_sums: integer,
          earlier_lump_deductions: integer,
          earlier_lump_additional_cpp: integer,
          varies: Varies.t() | nil,
          commission: Commission.t() | nil,
          quebec: Quebec.t(),
          employer: Employer.t(),
          territorial_pay: integer | nil
        }

  @typedoc "The options of `salary/4`, `commission/5` and `put/2`: see the module's \"Options\"."
  @type options :: keyword

  @fields [
    :place,
    :pay_periods,
    :period_number,
    :pay,
    :pensionable_pay,
    :insurable_pay,
    :qpip_eligible_pay,
    :whole_pay,
    :cash_pay,
    :federal_claim,
    :provincial_claim,
    :formula_claims,
    :pension_contributions,
    :support_payments,
    :union_dues,
    :additional_tax,
    :extras,
    :pensionable_months,
    :pensionable_ytd,
    :cpp_ytd,
    :cpp2_ytd,
    :ei_ytd,
    :insurable_ytd,
    :qpip_ytd,
    :moved,
    :other_plan_cpp_ytd,
    :other_plan_cpp2_ytd,
    :cpp_exempt,
    :ei_exempt,
    :qpip_exempt,
    :pension_income,
    :lump_sum,
    :last_regular_pay,
    :earlier_lump_sums,
    :earlier_lump_deductions,
    :earlier_lump_additional_cpp,
    :varies,
    :commission,
    :quebec,
    :employer,
    :territorial_pay
  ]

  # The fields that are structs, and whether a keyword list can start one that is `nil`.
  @groups %{extras: Extras, quebec: Quebec, employer: Employer, lump_sum: LumpSum, varies: Varies, commission: Commission}

  @doc """
  A regular pay of `pay` cents, `pay_periods` times a year, where `place` is the province or territory. `opts`
  are the module's options.

      iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
      iex> {:ok, pay} = PayrollCa.Request.salary(:bc, 26, 400_000, bonus: 500_000, union_dues: 2_500) |> PayrollCa.calculate(edition)
      iex> {pay.tax, pay.lump_tax}
      {75816, 153473}

      iex> request = PayrollCa.Request.salary(:qc, 52, 120_000, quebec: [claim: 1_954_900])
      iex> request.quebec.claim
      1954900
  """
  @spec salary(place, integer, integer, options) :: t
  def salary(place, pay_periods, pay, opts \\ []) do
    put(%__MODULE__{place: place, pay_periods: pay_periods, pay: pay}, opts)
  end

  @doc """
  A commission payment of `pay` cents for an employee with Form TD1X. The form gives the year's remuneration and
  expenses, in cents. `opts` are the module's options.

  A commission has no `pay_periods`. In Quebec, give `quebec_periods` for Quebec income tax.

      iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
      iex> request = PayrollCa.Request.commission(:mb, 800_000, 9_000_000, 1_200_000, days_since_last: 30)
      iex> {:ok, pay} = PayrollCa.calculate(request, edition)
      iex> {pay.federal_tax, pay.provincial_tax, pay.cpp}
      {76633, 59333, 44346}
  """
  @spec commission(place, integer, integer, integer, options) :: t
  def commission(place, pay, annual_remuneration, annual_expenses, opts \\ []) do
    form = %Commission{annual_remuneration: annual_remuneration, annual_expenses: annual_expenses}
    put(%__MODULE__{place: place, pay: pay, commission: form}, opts)
  end

  @doc """
  The request with these options, which are the module's options. An option that comes later wins.

      iex> request = PayrollCa.Request.salary(:ab, 26, 250_000) |> PayrollCa.Request.put(bonus: 500_000, lump_deductions: 10_000)
      iex> request.lump_sum
      %PayrollCa.Request.LumpSum{amount: 500000, deductions: 10000, retro_periods: nil}

      iex> PayrollCa.Request.salary(:ab, 26, 250_000) |> PayrollCa.Request.put(bonnus: 500_000)
      ** (ArgumentError) unknown option :bonnus for a PayrollCa.Request
  """
  @spec put(t, options) :: t
  def put(%__MODULE__{} = request, opts) when is_list(opts), do: Enum.reduce(opts, request, &option/2)

  defp option({:bonus, amount}, r), do: %{r | lump_sum: %LumpSum{amount: amount, deductions: lump(r).deductions}}
  defp option({:retroactive, amount}, r), do: option({:bonus, amount}, r)
  defp option({:lump_deductions, amount}, r), do: %{r | lump_sum: %{lump(r) | deductions: amount}}

  defp option({:earlier_lump_sums, {total, deductions, additional_cpp}}, r) do
    %{r | earlier_lump_sums: total, earlier_lump_deductions: deductions, earlier_lump_additional_cpp: additional_cpp}
  end

  defp option({:varies, list}, r) when is_list(list) do
    {period_number, rest} = Keyword.pop(list, :period_number, r.period_number)
    %{r | period_number: period_number, varies: group(r.varies || %Varies{}, :varies, rest)}
  end

  defp option({:moved, {other_plan_cpp_ytd, other_plan_cpp2_ytd, insurable_ytd}}, r) do
    %{r | moved: true, other_plan_cpp_ytd: other_plan_cpp_ytd, other_plan_cpp2_ytd: other_plan_cpp2_ytd, insurable_ytd: insurable_ytd}
  end

  defp option({:claims_by_formula, on}, r), do: %{r | formula_claims: on}
  defp option({:days_since_last, days}, r), do: %{r | commission: %{(r.commission || %Commission{}) | days_since_last: days}}
  defp option({:quebec_periods, {pay_periods, period_number}}, r), do: %{r | pay_periods: pay_periods, period_number: period_number}
  defp option({:quebec_claim, amount}, r), do: %{r | quebec: %{r.quebec | claim: amount}}
  defp option({:workers_comp_rate, rate}, r), do: %{r | employer: %{r.employer | workers_comp_rate: rate}}
  defp option({:workers_comp_ytd, amount}, r), do: %{r | employer: %{r.employer | workers_comp_ytd: amount}}
  defp option({:ei_multiple, multiple}, r), do: %{r | employer: %{r.employer | ei_multiple: multiple}}
  defp option({:health_fund, fund}, r), do: %{r | employer: %{r.employer | health_fund: fund}}
  defp option({:health_fund_relief, relief}, r), do: %{r | employer: %{r.employer | health_fund_relief: relief}}

  defp option({key, list}, r) when is_map_key(@groups, key) and is_list(list) do
    Map.put(r, key, group(Map.fetch!(r, key) || struct(@groups[key]), key, list))
  end

  defp option({key, value}, r) when key in @fields, do: Map.put(r, key, value)
  defp option({key, _value}, _r), do: raise(ArgumentError, "unknown option #{inspect(key)} for a PayrollCa.Request")
  defp option(other, _r), do: raise(ArgumentError, "the options of a PayrollCa.Request are a keyword list, and #{inspect(other)} is not a pair")

  defp lump(r), do: r.lump_sum || %LumpSum{}

  # A struct of the request with the fields of a keyword list.
  defp group(%_{} = current, key, list) do
    Enum.reduce(list, current, fn
      {k, v}, acc when is_map_key(acc, k) and k != :__struct__ -> Map.put(acc, k, v)
      {k, _v}, _acc -> raise ArgumentError, "unknown option #{inspect(k)} in #{inspect(key)} of a PayrollCa.Request"
      other, _acc -> raise ArgumentError, "#{inspect(key)} of a PayrollCa.Request is a keyword list, and #{inspect(other)} is not a pair"
    end)
  end

  defp group(other, key, _list), do: raise(ArgumentError, "#{inspect(key)} of a PayrollCa.Request is #{inspect(other)}, which is not its struct")
end
