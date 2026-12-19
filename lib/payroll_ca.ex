defmodule PayrollCa do
  @moduledoc """
  Canadian payroll deductions by the published formulas of CRA's guide T4127 and Revenu Québec's guide
  TP-1015.F.

  One pay goes in. What to withhold from the employee and what the employer owes come out. Money is in integer
  cents.

      iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
      iex> {:ok, pay} =
      ...>   PayrollCa.Request.salary(:on, 26, 250_000, union_dues: 2_500, cpp_ytd: 13_601)
      ...>   |> PayrollCa.calculate(edition)
      iex> {pay.federal_tax, pay.provincial_tax, pay.cpp, pay.ei, pay.net_pay}
      {23176, 12711, 13601, 4100, 193912}

  The rules are those of [lean-payroll-ca](https://github.com/amacgregor/lean-payroll-ca), which has them in
  Lean 4. `spec_version/0` gives the version of it that this library follows.

    * `PayrollCa.Edition` has the amounts for a pay date.
    * `PayrollCa.Request` is the pay, and `PayrollCa.Pay` the result.
    * `PayrollCa.Error` says why a request was refused.

  The work after the last pay of the year has modules of its own:

    * `PayrollCa.Slips`: T4 and RL-1 slips, from the pays you stored.
    * `PayrollCa.Review`: the CRA's yearly review of the CPP and EI on a slip.
    * `PayrollCa.Summary`: the T4 Summary, and the RL-1 summary for 2024 to 2026.
    * `PayrollCa.PayrollTax`: yearly payroll taxes.
    * `PayrollCa.Clergy`: the clergy residence deduction.
    * `PayrollCa.Pension`: past service pension adjustments.

  Read the [limits](limits.md) before you rely on the library. The [guide](guide.md) has an example of each kind of
  pay.

  The documentation of each field ends with its name in lean-payroll-ca, as ``Spec: `F` ``. That name is the
  symbol of T4127 or TP-1015.F where the guide has one, and it is the key in the test cases.
  """

  alias PayrollCa.{Edition, Error, Pay, Request}

  @doc "The `specVersion` of lean-payroll-ca that this library follows."
  @spec spec_version() :: String.t()
  def spec_version, do: PayrollCa.Data.Amounts.spec_version()

  @doc """
  One pay: everything to withhold and to remit, or why the request is refused. `edition` is the edition for
  the pay date.

      iex> {:ok, edition} = PayrollCa.Edition.named("2027-01")
      iex> {:ok, pay} = PayrollCa.Request.salary(:qc, 52, 120_000, quebec: [claim: 1_954_900]) |> PayrollCa.calculate(edition)
      iex> {pay.federal_tax, pay.provincial_tax, pay.cpp, pay.qpip}
      {8996, 11387, 7136, 516}

  A request that the rules have no meaning for gives a `PayrollCa.Error`. Match on its `code`:

      iex> {:ok, edition} = PayrollCa.Edition.named("2027-01")
      iex> {:error, error} = PayrollCa.Request.salary(:on, 26, 250_000, pensionable_months: 13) |> PayrollCa.calculate(edition)
      iex> error.code
      :pensionable_months
      iex> {:error, error} = PayrollCa.Request.salary(:on, 26, 250_000, union_dues: -1) |> PayrollCa.calculate(edition)
      iex> {error.code, error.field}
      {:negative, :union_dues}

  ## Error codes

  | Code | Why |
  |---|---|
  | `:negative` | An amount is negative. `field` is the field, such as `:union_dues` or `:"quebec.claim"` |
  | `:pensionable_months` | `pensionable_months` is over 12 |
  | `:ei_multiple` | `employer.ei_multiple` is over 14000 |
  | `:commission_percent` | `quebec.commission_percent` is over 10000 |
  | `:whole_pay` | `whole_pay` is less than the pensionable pay, or `annual_whole` less than `annual_pensionable` |
  | `:earlier_lump_deductions` | `earlier_lump_deductions` is more than `earlier_lump_sums` |
  | `:quebec_commission` | `quebec.commission` is more than the pay, or is given where it has no use |
  | `:pay_periods` | `pay_periods` is missing, not from 1 to 366, or is given for a commission outside Quebec |
  | `:period_number` | `period_number` is missing, not from 1 to `pay_periods`, or more than `periods_total` |
  | `:last_regular_pay` | `last_regular_pay` is given with regular pay or without a lump sum, or is missing for a lump sum alone |
  | `:health_fund_relief` | `employer.health_fund_relief` in a year that has no exemption |
  | `:workers_comp_maximum` | No maximum on file for workers' compensation: give `employer.workers_comp_maximum` |
  | `:quebec_only` | `qpip_eligible_pay`, `quebec.taxable_pay` or `qpip_exempt` outside Quebec |
  | `:insurable_ytd` | After a move `insurable_ytd` is needed, 0 if there is none |
  | `:commission` | A commission cannot have a lump sum or pay that varies. Its `annual_remuneration` must be positive and `days_since_last` at most 366 |
  | `:formula_claims` | `formula_claims` with a lump sum or pay that varies |
  | `:lump_sum` | A lump sum of zero with no pay, a retroactive increase that is not positive, or one with pay that varies |
  | `:lump_deductions` | The lump sum's `deductions` are more than the lump sum, or more than what is left of it after CPP, EI and tax |
  | `:periods_left` | `quebec.periods_left` is not from 1 to `pay_periods` |

  A request of the wrong shape raises `ArgumentError`: an amount that is not an integer, a flag that is not a
  boolean, or a place that is not a province or territory.
  """
  @spec calculate(Request.t(), Edition.t()) :: {:ok, Pay.t()} | {:error, Error.t()}
  def calculate(%Request{} = request, %Edition{} = edition), do: PayrollCa.Rules.Payroll.calculate(request, edition)

  @doc """
  The same as `calculate/2`, but it returns the `PayrollCa.Pay` and raises the `PayrollCa.Error`.

      iex> {:ok, edition} = PayrollCa.Edition.named("2027-01")
      iex> PayrollCa.calculate!(PayrollCa.Request.salary(:ab, 26, 250_000, bonus: 500_000), edition).lump_tax
      143973
      iex> PayrollCa.calculate!(PayrollCa.Request.salary(:ab, 0, 250_000), edition)
      ** (PayrollCa.Error) pay_periods must be from 1 to 366; with a commission it is for Quebec only, with period_number
  """
  @spec calculate!(Request.t(), Edition.t()) :: Pay.t()
  def calculate!(%Request{} = request, %Edition{} = edition) do
    case calculate(request, edition) do
      {:ok, pay} -> pay
      {:error, error} -> raise error
    end
  end
end
