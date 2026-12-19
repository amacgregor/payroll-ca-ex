defmodule PayrollCa.Pay do
  @moduledoc """
  Everything for one pay: what to withhold from the employee, and what the employer owes. Money is in cents.
  An amount that the pay does not have is `nil`.

  ## Fields

  | Field | What it is |
  |---|---|
  | `tax` | All income tax on the pay, without the additional tax that the employee asked for. `nil` if Quebec income tax could not be worked out: a commission in Quebec with no `pay_periods` and `period_number`. Spec: `tax` |
  | `lump_tax` | All income tax on the lump sum. `nil` with no lump sum. Spec: `bonusTax` |
  | `federal_tax` | The federal part. Pay that varies has only the total outside Quebec. Spec: `fedTax` |
  | `provincial_tax` | The provincial part. In Quebec it is Quebec income tax. Spec: `provTax` |
  | `federal_lump_tax` | The federal part of the tax on the lump sum. Spec: `fedBonus` |
  | `provincial_lump_tax` | The provincial part of the tax on the lump sum. Spec: `provBonus` |
  | `cpp` | CPP, or QPP in Quebec. Spec: `C` |
  | `cpp2` | The second contribution, CPP2 or QPP2. Spec: `C2` |
  | `ei` | EI. Spec: `EI` |
  | `qpip` | QPIP. Zero outside Quebec. Spec: `QPIP` |
  | `employer_cpp` | The employer's CPP or QPP. Spec: `employerC` |
  | `employer_cpp2` | The employer's second contribution. Spec: `employerC2` |
  | `employer_ei` | The employer's EI. Spec: `employerEI` |
  | `employer_qpip` | The employer's QPIP. Zero outside Quebec. Spec: `employerQPIP` |
  | `health_fund` | Quebec's health services fund, which the employer pays: a `PayrollCa.Pay.HealthFund`. `nil` unless the request has `employer.health_fund`. Spec: `HSFRATE` or `HSF` |
  | `workers_comp` | Workers' compensation, which the employer pays: a `PayrollCa.Pay.WorkersComp`. `nil` unless the request has `employer.workers_comp_rate`. Spec: `WCBBASE` or `WCB` |
  | `territorial_tax` | The payroll tax of the Northwest Territories or Nunavut, which the employee pays. Spec: `payrollTax` |
  | `net_pay` | What the employee takes home. `nil` when `tax` is. Spec: `netPay` |
  """

  defstruct [
    :tax,
    :lump_tax,
    :federal_tax,
    :provincial_tax,
    :federal_lump_tax,
    :provincial_lump_tax,
    :cpp,
    :cpp2,
    :ei,
    :qpip,
    :employer_cpp,
    :employer_cpp2,
    :employer_ei,
    :employer_qpip,
    :health_fund,
    :workers_comp,
    :territorial_tax,
    :net_pay
  ]

  @type t :: %__MODULE__{
          tax: integer | nil,
          lump_tax: integer | nil,
          federal_tax: integer | nil,
          provincial_tax: integer | nil,
          federal_lump_tax: integer | nil,
          provincial_lump_tax: integer | nil,
          cpp: integer,
          cpp2: integer,
          ei: integer,
          qpip: integer,
          employer_cpp: integer,
          employer_cpp2: integer,
          employer_ei: integer,
          employer_qpip: integer,
          health_fund: PayrollCa.Pay.HealthFund.t() | nil,
          workers_comp: PayrollCa.Pay.WorkersComp.t() | nil,
          territorial_tax: integer | nil,
          net_pay: integer | nil
        }
end
