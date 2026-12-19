defmodule PayrollCa.Request.Quebec do
  @moduledoc """
  What only Quebec's calculation uses. The symbols are those of Revenu Québec's guide TP-1015.F, and the spec
  puts `Q` in front of some of them: `QE` is `E` in the guide. Money is in cents.

  ## Fields

  | Field | Default | What it is |
  |---|---|---|
  | `claim` | `nil` | Personal tax credits from form TP-1015.3-V, if not the basic amount. Spec: `QE` |
  | `fund_shares` | 0 | Amounts withheld this period for labour-sponsored fund shares. Spec: `QQ` |
  | `additional_tax` | 0 | Additional Quebec tax the employee asked for. Spec: `QL` |
  | `annual_deductions` | 0 | Annual deductions. Spec: `QJ` |
  | `authorized_credits` | 0 | Annual credits that Revenu Québec authorized. Spec: `QK1` |
  | `pension_contributions` | `nil` | Deductions from this pay for Quebec tax, if not the request's `pension_contributions`. Spec: `QF` |
  | `taxable_pay` | `nil` | The part of the pay that Quebec income tax is on, if not all of it. Spec: `QI` |
  | `periods_left` | `nil` | Pay periods left in the year, with this one, for a lump sum. Spec: `PR` |
  | `accrued_pay` | 0 | Pay accrued before this period, for a lump sum. Spec: `G1` |
  | `accrued_deductions` | 0 | Deductions accrued. Spec: `QF1` |
  | `accrued_workers_deduction` | 0 | Deduction for workers accrued. Spec: `H1` |
  | `accrued_additional_qpp` | 0 | Additional QPP on regular pay accrued. Spec: `CSA1` |
  | `pay_ytd` | `nil` | Pay so far for Quebec tax, for pay that varies, if not the federal figure. Spec: `QIYTD` |
  | `deductions_ytd` | `nil` | Deductions so far for Quebec tax, if not the federal figure. Spec: `QFYTD` |
  | `additional_qpp_ytd` | `nil` | Additional QPP on regular pay so far, if not the federal figure. Spec: `CSAYTD` |
  | `tax_ytd` | 0 | Quebec tax withheld so far, for pay that varies. Spec: `QM` |
  | `commission` | `nil` | The commission in this pay. Spec: `COM` |
  | `commission_percent` | 10000 | The percentage of the commission that counts, in hundredths of a percent, from form TP-1015.R.13.1-V. Spec: `COMPCT` |
  """

  defstruct claim: nil,
            fund_shares: 0,
            additional_tax: 0,
            annual_deductions: 0,
            authorized_credits: 0,
            pension_contributions: nil,
            taxable_pay: nil,
            periods_left: nil,
            accrued_pay: 0,
            accrued_deductions: 0,
            accrued_workers_deduction: 0,
            accrued_additional_qpp: 0,
            pay_ytd: nil,
            deductions_ytd: nil,
            additional_qpp_ytd: nil,
            tax_ytd: 0,
            commission: nil,
            commission_percent: 10_000

  @type t :: %__MODULE__{
          claim: integer | nil,
          fund_shares: integer,
          additional_tax: integer,
          annual_deductions: integer,
          authorized_credits: integer,
          pension_contributions: integer | nil,
          taxable_pay: integer | nil,
          periods_left: integer | nil,
          accrued_pay: integer,
          accrued_deductions: integer,
          accrued_workers_deduction: integer,
          accrued_additional_qpp: integer,
          pay_ytd: integer | nil,
          deductions_ytd: integer | nil,
          additional_qpp_ytd: integer | nil,
          tax_ytd: integer,
          commission: integer | nil,
          commission_percent: integer
        }
end
