defmodule PayrollCa.Slips.YearPay do
  @moduledoc """
  One pay of the year, with what was withheld from it. Money is in cents.

  Start with `new/3` or `from_pay/2`, or fill the struct. Then add it to a `PayrollCa.Slips.Year`.

      iex> pay = PayrollCa.Slips.YearPay.new(:on, 300_000, cpp: 16_000, ei: 4_900, federal_tax: 30_000)
      iex> {pay.place, pay.employment_income, pay.cpp, pay.provincial_tax}
      {:on, 300_000, 16_000, 0}

  ## Fields

    * `place`: where the employee worked, as a lowercase atom such as `:on` or `:qc`. For an employee who works abroad it is `:us` for the United States or `:other_country`. Spec: `province`
    * `employment_income`: employment income for box 14, with taxable benefits and any bonus. Spec: `I`
    * `pensionable_pay`: pensionable earnings, if not `employment_income`. The default is `nil`. Spec: `PI`
    * `insurable_pay`: EI insurable earnings, if not `employment_income`. The default is `nil`. Spec: `IE`
    * `qpip_eligible_pay`: QPIP insurable earnings, if not the EI insurable earnings. Quebec only. The default is `nil`. Spec: `IP`
    * `federal_tax`: federal income tax withheld, with the tax on any bonus. The default is 0. Spec: `fedTax`
    * `provincial_tax`: provincial income tax withheld, with the tax on any bonus. Quebec's goes on the RL-1 slip and not on the T4 slip. The default is 0. Spec: `provTax`
    * `cpp`: CPP withheld, or QPP in Quebec. The default is 0. Spec: `C`
    * `cpp2`: CPP2 withheld, or QPP2 in Quebec. The default is 0. Spec: `C2`
    * `ei`: EI premium withheld. The default is 0. Spec: `EI`
    * `qpip`: QPIP premium withheld. Quebec only. The default is 0. Spec: `QPIP`
    * `pension_contributions`: the employee's contributions to a registered pension plan. The default is 0. Spec: `RPP`
    * `union_dues`: union dues. The default is 0. Spec: `U1`
    * `donations`: donations to registered charities, taken from the pay. The default is 0. Spec: `DONATIONS`
    * `lump_alone`: whether this is a bonus or a retroactive increase paid with no regular pay. The default is false. Spec: `alone`
    * `other_information`: amounts for "Other information" of the T4 slip, as `{code, amount}` or a map, such as `[{40, 10_000}]`. `employment_income` includes those that are in box 14 too. The default is `[]`. Spec: `codes`
    * `quebec_income`: income for box A of the RL-1 slip, if not `employment_income`. Quebec only. The default is `nil`. Spec: `QI`
    * `quebec_boxes`: amounts for boxes J to W of the RL-1 slip, as `{letter, amount}` or a map, such as `[{"J", 5_000}]`. Quebec only. The default is `[]`. Spec: `boxes`
    * `other_income`: amounts for box O of the RL-1 slip, as `{kind, amount}` or a map, such as `[{"RJ", 50_000}]` for a retiring allowance. Quebec only. The default is `[]`. Spec: `O`
    * `quebec_codes`: amounts for the blank boxes of the RL-1 slip, as `{code, amount}` or a map, such as `[{"A-1", 2_000}]`. Quebec only. The default is `[]`. Spec: `rl1Codes`
    * `days_worked`: days worked in the week by a driver, barber or hairdresser, to estimate the insurable earnings. The default is `nil`. Spec: `days`
    * `catch`: a fisher's part of a catch, a `PayrollCa.Slips.Catch`. The default is `nil`. Spec: `catch`
  """

  alias PayrollCa.Slips.Catch

  @enforce_keys [:place, :employment_income]
  defstruct [
    :place,
    :employment_income,
    pensionable_pay: nil,
    insurable_pay: nil,
    qpip_eligible_pay: nil,
    federal_tax: 0,
    provincial_tax: 0,
    cpp: 0,
    cpp2: 0,
    ei: 0,
    qpip: 0,
    pension_contributions: 0,
    union_dues: 0,
    donations: 0,
    lump_alone: false,
    other_information: [],
    quebec_income: nil,
    quebec_boxes: [],
    other_income: [],
    quebec_codes: [],
    days_worked: nil,
    catch: nil
  ]

  @typedoc "A province or territory, `:us` for the United States, or `:other_country`. Spec: `province`"
  @type place :: PayrollCa.Request.place() | :us | :other_country

  @typedoc "Amounts by name, as pairs or as a map."
  @type amounts(name) :: [{name, integer}] | %{name => integer}

  @type t :: %__MODULE__{
          place: place,
          employment_income: integer,
          pensionable_pay: integer | nil,
          insurable_pay: integer | nil,
          qpip_eligible_pay: integer | nil,
          federal_tax: integer,
          provincial_tax: integer,
          cpp: integer,
          cpp2: integer,
          ei: integer,
          qpip: integer,
          pension_contributions: integer,
          union_dues: integer,
          donations: integer,
          lump_alone: boolean,
          other_information: amounts(integer),
          quebec_income: integer | nil,
          quebec_boxes: amounts(String.t()),
          other_income: amounts(String.t()),
          quebec_codes: amounts(String.t()),
          days_worked: integer | nil,
          catch: Catch.t() | nil
        }

  @options [
    :pensionable_pay,
    :insurable_pay,
    :qpip_eligible_pay,
    :federal_tax,
    :provincial_tax,
    :cpp,
    :cpp2,
    :ei,
    :qpip,
    :pension_contributions,
    :union_dues,
    :donations,
    :lump_alone,
    :other_information,
    :quebec_income,
    :quebec_boxes,
    :other_income,
    :quebec_codes,
    :days_worked,
    :catch
  ]

  @doc """
  A pay with `employment_income` cents for box 14, and nothing withheld. Spec: `province` and `I`

  ## Options

    * `:pensionable_pay`: pensionable earnings, if not the employment income. Spec: `PI`
    * `:insurable_pay`: EI insurable earnings, if not the employment income. Spec: `IE`
    * `:qpip_eligible_pay`: QPIP insurable earnings, if not the EI insurable earnings. Quebec only. Spec: `IP`
    * `:federal_tax`: federal income tax withheld, with the tax on any bonus. Spec: `fedTax`
    * `:provincial_tax`: provincial income tax withheld, with the tax on any bonus. Spec: `provTax`
    * `:cpp`: CPP withheld, or QPP in Quebec. Spec: `C`
    * `:cpp2`: CPP2 withheld, or QPP2 in Quebec. Spec: `C2`
    * `:ei`: EI premium withheld. Spec: `EI`
    * `:qpip`: QPIP premium withheld. Quebec only. Spec: `QPIP`
    * `:pension_contributions`: the employee's contributions to a registered pension plan. Spec: `RPP`
    * `:union_dues`: union dues. Spec: `U1`
    * `:donations`: donations to registered charities, taken from the pay. Spec: `DONATIONS`
    * `:lump_alone`: true for a bonus or a retroactive increase paid with no regular pay. Spec: `alone`
    * `:other_information`: amounts for "Other information" of the T4 slip, by code. Spec: `codes`
    * `:quebec_income`: income for box A of the RL-1 slip, if not the employment income. Quebec only. Spec: `QI`
    * `:quebec_boxes`: amounts for boxes J to W of the RL-1 slip, by letter. Quebec only. Spec: `boxes`
    * `:other_income`: amounts for box O of the RL-1 slip, by kind. Quebec only. Spec: `O`
    * `:quebec_codes`: amounts for the blank boxes of the RL-1 slip, by code. Quebec only. Spec: `rl1Codes`
    * `:days_worked`: days worked in the week by a driver, barber or hairdresser. Spec: `days`
    * `:catch`: a fisher's part of a catch: a `PayrollCa.Slips.Catch`, or a keyword list of its fields. Spec: `catch`

  An option that is not in this list raises `ArgumentError`.

      iex> pay = PayrollCa.Slips.YearPay.new(:qc, 300_000, qpip: 1_290, other_income: [{"RJ", 50_000}])
      iex> {pay.qpip, pay.other_income}
      {1_290, [{"RJ", 50_000}]}
  """
  @spec new(place, integer, keyword) :: t
  def new(place, employment_income, options \\ []) do
    options = Keyword.validate!(options, @options)
    pay = struct!(%__MODULE__{place: place, employment_income: employment_income}, options)
    %{pay | catch: Catch.cast(pay.catch)}
  end

  @doc """
  The pay of a per-pay `PayrollCa.Request`, with the `PayrollCa.Pay` that `PayrollCa.calculate/2` gave for it.
  It is not in the spec.

  It copies:

    * `place`.
    * `employment_income`: `pay` and the lump sum.
    * `pensionable_pay`, `insurable_pay` and, in Quebec, `qpip_eligible_pay`: the request's amounts, or `pay`,
      with the lump sum. Each is 0 if the request has the exemption (`cpp_exempt`, `ei_exempt`, `qpip_exempt` or
      `pension_income`). Outside Quebec `qpip_eligible_pay` is `nil`.
    * `cpp`, `cpp2`, `ei` and `qpip`: the result's.
    * `federal_tax`: the result's federal tax on the pay and on the lump sum, with the request's
      `additional_tax`.
    * `provincial_tax`: the result's provincial tax on the pay and on the lump sum. In Quebec it is Quebec income
      tax, which has `quebec.additional_tax` in it.
    * `pension_contributions`: the request's, with the lump sum's `deductions`.
    * `union_dues`.
    * `lump_alone`: a lump sum with no regular pay.
    * `quebec_income`: `quebec.taxable_pay` with the lump sum, if the request has it and is in Quebec.

  What it cannot know, and you must set:

    * Whether the contributions are to a registered pension plan. The request's `pension_contributions` can be to
      an RRSP too, which is not in box 20. Then set `pension_contributions` to the part for the plan.
    * Donations, the "Other information" codes, and the boxes, kinds and codes of the RL-1 slip.
    * The deductions of a commission with Form TD1X, which the request has for the year: `pension_contributions`
      and `union_dues` are 0.

  Outside Quebec, pay that varies has only the total of its income tax. Then `federal_tax` has all of it and
  `provincial_tax` is 0. The T4 slip has only their total. A commission in Quebec with no `pay_periods` has no
  Quebec income tax in the result: then `provincial_tax` is 0.

  The payroll tax of the Northwest Territories and Nunavut (`territorial_tax`) is not on these slips. Do not add a
  pay with `pension_income`: pension income goes on a T4A slip.

      iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-01-15])
      iex> request = PayrollCa.Request.salary(:on, 26, 250_000, union_dues: 2_500)
      iex> {:ok, pay} = PayrollCa.calculate(request, edition)
      iex> from = PayrollCa.Slips.YearPay.from_pay(request, pay)
      iex> {from.employment_income, from.pensionable_pay, from.union_dues, from.cpp == pay.cpp}
      {250_000, 250_000, 2_500, true}
      iex> from.federal_tax + from.provincial_tax == pay.tax
      true
  """
  @spec from_pay(PayrollCa.Request.t(), PayrollCa.Pay.t()) :: t
  def from_pay(%PayrollCa.Request{} = request, %PayrollCa.Pay{} = result) do
    quebec = request.place == :qc
    lump = if request.lump_sum, do: request.lump_sum.amount, else: 0
    insurable = request.insurable_pay || request.pay
    with_lump = fn exempt, amount -> if exempt or request.pension_income, do: 0, else: amount + lump end

    {federal_tax, provincial_tax} =
      case result.federal_tax do
        nil -> {(result.tax || 0) + (result.lump_tax || 0), 0}
        federal -> {federal + (result.federal_lump_tax || 0), (result.provincial_tax || 0) + (result.provincial_lump_tax || 0)}
      end

    form = request.commission != nil

    %__MODULE__{
      place: request.place,
      employment_income: request.pay + lump,
      pensionable_pay: with_lump.(request.cpp_exempt, request.pensionable_pay || request.pay),
      insurable_pay: with_lump.(request.ei_exempt, insurable),
      qpip_eligible_pay: if(quebec, do: with_lump.(request.qpip_exempt, request.qpip_eligible_pay || insurable)),
      federal_tax: federal_tax + request.additional_tax,
      provincial_tax: provincial_tax,
      cpp: result.cpp,
      cpp2: result.cpp2,
      ei: result.ei,
      qpip: result.qpip,
      pension_contributions: if(form, do: 0, else: request.pension_contributions + if(request.lump_sum, do: request.lump_sum.deductions, else: 0)),
      union_dues: if(form, do: 0, else: request.union_dues),
      lump_alone: request.lump_sum != nil and request.pay == 0,
      quebec_income: if(quebec and request.quebec.taxable_pay != nil, do: request.quebec.taxable_pay + lump)
    }
  end
end
