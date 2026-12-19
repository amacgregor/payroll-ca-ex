defmodule PayrollCa.Summary.T4SummaryResult do
  @moduledoc """
  The lines of the T4 Summary. QPP is not in them: it goes to Revenu Québec. Money is in cents.

    * `employment_income`: line 14, employment income. Spec: `line14`
    * `cpp`: line 16, the employees' CPP contributions. Spec: `line16`
    * `cpp2`: line 16A, the employees' CPP2 contributions. Spec: `line16A`
    * `ei`: line 18, the employees' EI premiums. Spec: `line18`
    * `employer_ei`: line 19, the employer's EI premiums. Spec: `line19`
    * `pension_contributions`: line 20, contributions to registered pension plans. Spec: `line20`
    * `income_tax`: line 22, income tax deducted. Spec: `line22`
    * `employer_cpp`: line 27, the employer's CPP contributions. Spec: `line27`
    * `employer_cpp2`: line 27A, the employer's CPP2 contributions. Spec: `line27A`
    * `pension_adjustment`: line 52, pension adjustments. Spec: `line52`
    * `total_due`: line 80, total deductions reported: both shares of CPP, CPP2 and EI, and the income tax. Spec: `line80`
    * `paid`: line 82, what was sent to the CRA. Spec: `line82`
    * `overpayment`: line 84, the overpayment, if more was sent than line 80. `nil` if not. Spec: `line84`
    * `balance`: line 86, the balance due, if less was sent than line 80. `nil` if not. Spec: `line86`
  """

  @enforce_keys [
    :employment_income,
    :cpp,
    :cpp2,
    :ei,
    :employer_ei,
    :pension_contributions,
    :income_tax,
    :employer_cpp,
    :employer_cpp2,
    :pension_adjustment,
    :total_due,
    :paid
  ]
  defstruct [
    :employment_income,
    :cpp,
    :cpp2,
    :ei,
    :employer_ei,
    :pension_contributions,
    :income_tax,
    :employer_cpp,
    :employer_cpp2,
    :pension_adjustment,
    :total_due,
    :paid,
    :overpayment,
    :balance
  ]

  @type t :: %__MODULE__{
          employment_income: integer,
          cpp: integer,
          cpp2: integer,
          ei: integer,
          employer_ei: integer,
          pension_contributions: integer,
          income_tax: integer,
          employer_cpp: integer,
          employer_cpp2: integer,
          pension_adjustment: integer,
          total_due: integer,
          paid: integer,
          overpayment: integer | nil,
          balance: integer | nil
        }
end
