defmodule PayrollCa.Summary.Rl1SummaryResult do
  @moduledoc """
  The lines of the RL-1 summary. A balance is negative if more was paid than was due. Money is in cents.

    * `qpp`: line 21, the employees' QPP contributions. Spec: `line21`
    * `employer_qpp`: line 22, the employer's QPP contributions. Spec: `line22`
    * `qpp2`: line 23, the employees' QPP2 contributions. Spec: `line23`
    * `employer_qpp2`: line 24, the employer's QPP2 contributions. Spec: `line24`
    * `qpp_total`: line 25, the total of QPP. Spec: `line25`
    * `qpip`: line 28, the employees' QPIP premiums. Spec: `line28`
    * `employer_qpip`: line 29, the employer's QPIP premiums. Spec: `line29`
    * `qpip_total`: line 30, the total of QPIP. Spec: `line30`
    * `income_tax`: line 35, Quebec income tax on RL-1 and RL-25 slips. Spec: `line35`
    * `other_income_tax`: line 36, Quebec income tax on RL-2 and RL-32 slips. Spec: `line36`
    * `income_tax_total`: line 37, the total of Quebec income tax. Spec: `line37`
    * `deductions_total`: line 38, the total of QPP, QPIP and Quebec income tax. Spec: `line38`
    * `deductions_paid`: line 47, what was reported of them for the year. Spec: `line47`
    * `deductions_balance`: line 48, the balance of QPP, QPIP and Quebec income tax. Spec: `line48`
    * `health_fund_pay`: line 51, the pay that the health services fund is on. Spec: `line51`
    * `health_fund_exempt_pay`: line 52, the part of it that has no contribution. Spec: `line52`
    * `health_fund_exempt_code`: the code of line 52: `"01"` for the full exemption for agriculture, forestry and fishing, `"02"` for half, `"06"` for a large investment project. `nil` with none. Spec: `code52`
    * `health_fund_subject_pay`: line 53, the pay that has a contribution. Spec: `line53`
    * `health_fund_rate`: line 54, the rate of the contribution, in hundredths of a percent. Spec: `line54`
    * `health_fund`: line 55, the contribution to the health services fund. Spec: `line55`
    * `health_fund_balance`: line 57, the balance of the contribution to the health services fund. Spec: `line57`
    * `labour_standards`: line 63, the contribution related to labour standards. Spec: `line63`
    * `labour_standards_balance`: line 65, the balance of the contribution related to labour standards. Spec: `line65`
    * `skills_fund_payroll`: line 71, total payroll for the workforce skills development fund. `nil` for an employer with a certificate or a payroll of $2,000,000 or less, which owes nothing. Spec: `line71`
    * `skills_fund_required`: line 73, the training expenditures that the law requires: 1% of the payroll. `nil` when line 71 is. Spec: `line73`
    * `skills_fund_training`: line 74, the eligible training expenditures that count this year. `nil` when line 71 is. Spec: `line74`
    * `skills_fund`: line 75, the contribution to the workforce skills development fund. Spec: `line75`
    * `training_left`: training expenditures left for later years. An employer under the threshold can use this year's expenditures next year, but not older ones. `nil` with a certificate. Spec: `trainingLeft`
    * `balance`: line 80, the balance of the summary: lines 48, 57, 65 and 75. Spec: `line80`
  """

  @enforce_keys [
    :qpp,
    :employer_qpp,
    :qpp2,
    :employer_qpp2,
    :qpp_total,
    :qpip,
    :employer_qpip,
    :qpip_total,
    :income_tax,
    :other_income_tax,
    :income_tax_total,
    :deductions_total,
    :deductions_paid,
    :deductions_balance,
    :health_fund_pay,
    :health_fund_exempt_pay,
    :health_fund_subject_pay,
    :health_fund_rate,
    :health_fund,
    :health_fund_balance,
    :labour_standards,
    :labour_standards_balance,
    :skills_fund,
    :balance
  ]
  defstruct [
    :qpp,
    :employer_qpp,
    :qpp2,
    :employer_qpp2,
    :qpp_total,
    :qpip,
    :employer_qpip,
    :qpip_total,
    :income_tax,
    :other_income_tax,
    :income_tax_total,
    :deductions_total,
    :deductions_paid,
    :deductions_balance,
    :health_fund_pay,
    :health_fund_exempt_pay,
    :health_fund_exempt_code,
    :health_fund_subject_pay,
    :health_fund_rate,
    :health_fund,
    :health_fund_balance,
    :labour_standards,
    :labour_standards_balance,
    :skills_fund_payroll,
    :skills_fund_required,
    :skills_fund_training,
    :skills_fund,
    :training_left,
    :balance
  ]

  @type t :: %__MODULE__{
          qpp: integer,
          employer_qpp: integer,
          qpp2: integer,
          employer_qpp2: integer,
          qpp_total: integer,
          qpip: integer,
          employer_qpip: integer,
          qpip_total: integer,
          income_tax: integer,
          other_income_tax: integer,
          income_tax_total: integer,
          deductions_total: integer,
          deductions_paid: integer,
          deductions_balance: integer,
          health_fund_pay: integer,
          health_fund_exempt_pay: integer,
          health_fund_exempt_code: String.t() | nil,
          health_fund_subject_pay: integer,
          health_fund_rate: integer,
          health_fund: integer,
          health_fund_balance: integer,
          labour_standards: integer,
          labour_standards_balance: integer,
          skills_fund_payroll: integer | nil,
          skills_fund_required: integer | nil,
          skills_fund_training: integer | nil,
          skills_fund: integer,
          training_left: integer | nil,
          balance: integer
        }
end
