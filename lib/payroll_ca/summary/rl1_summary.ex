defmodule PayrollCa.Summary.Rl1Summary do
  @moduledoc """
  One employer's year in Quebec, for the RL-1 summary.

  Start with `new/4`, or fill the struct. Then give it to `PayrollCa.Summary.calculate/1`. Money is in cents.

      iex> q = PayrollCa.Summary.Rl1Summary.new(2026, 65_000_000, 65_000_000, labour_standards_pay: 65_000_000)
      iex> {q.year, q.employment_income, q.total_payroll, q.sector}
      {2026, 65_000_000, 65_000_000, :general}

  ## Fields

    * `year`: the calendar year, from 2024 to 2026. Spec: `year`
    * `employment_income`: total of box A of the RL-1 slips, employment income. Spec: `A`
    * `qpp`: total of box B.A of the RL-1 slips, the employees' QPP contributions. The default is 0. Spec: `BA`
    * `qpp2`: total of box B.B of the RL-1 slips, the employees' QPP2 contributions. The default is 0. Spec: `BB`
    * `qpip`: total of box H of the RL-1 slips, the employees' QPIP premiums. The default is 0. Spec: `H`
    * `qpip_insurable_earnings`: total of box I of the RL-1 slips, QPIP insurable earnings. The default is 0. Spec: `I`
    * `income_tax`: total of box E of the RL-1 slips, Quebec income tax. The default is 0. Spec: `E`
    * `rl25_income_tax`: Quebec income tax on RL-25 slips (box I). The default is 0. Spec: `tax25`
    * `other_income_tax`: Quebec income tax on RL-2 slips (box J) and RL-32 slips (box D). The default is 0. Spec: `tax2`
    * `qpp_paid`: line 44, QPP reported for the year. The default is 0. Spec: `paidQPP`
    * `qpip_paid`: line 45, QPIP reported for the year. The default is 0. Spec: `paidQPIP`
    * `income_tax_paid`: line 46, Quebec income tax reported for the year. The default is 0. Spec: `paidTax`
    * `health_fund_paid`: line 56, health services fund contributions reported for the year. The default is 0. Spec: `paidHSF`
    * `labour_standards_paid`: what was already paid of the contribution related to labour standards. The default is 0. Spec: `paidLabour`
    * `total_payroll`: line 50.1, total payroll, with that of associated employers. It sets the rate of the health services fund. Spec: `HSFPAYROLL`
    * `health_fund_pay`: line 51, the pay that the health services fund is on, if not `employment_income`. The default is `nil`. Spec: `HSFPAY`
    * `sector`: the employer's sector for the health services fund: `:general`, `:primary` or `:public`. The default is `:general`. Spec: `HSFSECTOR`
    * `health_fund_relief`: the health services fund's exemption for agriculture, forestry and fishing, in 2026 and 2027: `:none`, `:half` or `:full`. The default is `:none`. Spec: `HSFEXEMPT`
    * `investment_project_pay`: line 52 for a large investment project: pay that has no contribution to the health services fund. The default is 0. Spec: `project`
    * `labour_standards_pay`: the pay for the contribution related to labour standards. An integer is line 34 of form LE-39.0.2-V, the pay subject to the contribution, which you worked out. A list has the pay of each employee: each is cut at the year's maximum, and they are added up. It is needed: 0 for an employer that owes none. The default is `nil`. Spec: `labour`
    * `labour_standards_type`: line 60.1, for 2024 only: 1 a municipality, metropolitan community or public transit authority, 2 a school service centre, school board or educational institution, 3 a daycare centre, 4 a public health and social services institution. The rate is then 0.05%. The default is `nil`. Spec: `labourType`
    * `skills_fund_payroll`: line 71, total payroll for the workforce skills development fund, if not `employment_income`. The default is `nil`. Spec: `trainingPay`
    * `training_spent`: eligible training expenditures this year. The default is 0. Spec: `training`
    * `training_carried`: eligible training expenditures left from earlier years. The default is 0. Spec: `trainingCarried`
    * `training_certificate`: whether the employer has a training initiative quality certificate, and so owes nothing to the workforce skills development fund. The default is false. Spec: `certificate`
  """

  @enforce_keys [:year, :employment_income, :total_payroll]
  defstruct [
    :year,
    :employment_income,
    :total_payroll,
    qpp: 0,
    qpp2: 0,
    qpip: 0,
    qpip_insurable_earnings: 0,
    income_tax: 0,
    rl25_income_tax: 0,
    other_income_tax: 0,
    qpp_paid: 0,
    qpip_paid: 0,
    income_tax_paid: 0,
    health_fund_paid: 0,
    labour_standards_paid: 0,
    health_fund_pay: nil,
    sector: :general,
    health_fund_relief: :none,
    investment_project_pay: 0,
    labour_standards_pay: nil,
    labour_standards_type: nil,
    skills_fund_payroll: nil,
    training_spent: 0,
    training_carried: 0,
    training_certificate: false
  ]

  @type t :: %__MODULE__{
          year: integer,
          employment_income: integer,
          qpp: integer,
          qpp2: integer,
          qpip: integer,
          qpip_insurable_earnings: integer,
          income_tax: integer,
          rl25_income_tax: integer,
          other_income_tax: integer,
          qpp_paid: integer,
          qpip_paid: integer,
          income_tax_paid: integer,
          health_fund_paid: integer,
          labour_standards_paid: integer,
          total_payroll: integer,
          health_fund_pay: integer | nil,
          sector: PayrollCa.Request.Employer.sector(),
          health_fund_relief: :none | :half | :full,
          investment_project_pay: integer,
          labour_standards_pay: integer | [integer] | nil,
          labour_standards_type: integer | nil,
          skills_fund_payroll: integer | nil,
          training_spent: integer,
          training_carried: integer,
          training_certificate: boolean
        }

  @doc """
  A summary for a year. `employment_income` is the total of box A of the RL-1 slips, and `total_payroll` line
  50.1: the total payroll, with that of associated employers. Spec: `year`, `A` and `HSFPAYROLL`

  ## Options

    * `:qpp`: total of box B.A of the RL-1 slips, the employees' QPP contributions. Spec: `BA`
    * `:qpp2`: total of box B.B of the RL-1 slips, the employees' QPP2 contributions. Spec: `BB`
    * `:qpip`: total of box H of the RL-1 slips, the employees' QPIP premiums. Spec: `H`
    * `:qpip_insurable_earnings`: total of box I of the RL-1 slips, QPIP insurable earnings. Spec: `I`
    * `:income_tax`: total of box E of the RL-1 slips, Quebec income tax. Spec: `E`
    * `:rl25_income_tax`: Quebec income tax on RL-25 slips (box I). Spec: `tax25`
    * `:other_income_tax`: Quebec income tax on RL-2 slips (box J) and RL-32 slips (box D). Spec: `tax2`
    * `:qpp_paid`: line 44, QPP reported for the year. Spec: `paidQPP`
    * `:qpip_paid`: line 45, QPIP reported for the year. Spec: `paidQPIP`
    * `:income_tax_paid`: line 46, Quebec income tax reported for the year. Spec: `paidTax`
    * `:health_fund_paid`: line 56, health services fund contributions reported for the year. Spec: `paidHSF`
    * `:labour_standards_paid`: what was already paid of the contribution related to labour standards. Spec: `paidLabour`
    * `:health_fund_pay`: line 51, the pay that the health services fund is on, if not `employment_income`. Spec: `HSFPAY`
    * `:sector`: the employer's sector for the health services fund: `:general`, `:primary` or `:public`. Spec: `HSFSECTOR`
    * `:health_fund_relief`: the health services fund's exemption for agriculture, forestry and fishing, in 2026 and 2027: `:none`, `:half` or `:full`. Spec: `HSFEXEMPT`
    * `:investment_project_pay`: line 52 for a large investment project: pay that has no contribution to the health services fund. Spec: `project`
    * `:labour_standards_pay`: the pay for the contribution related to labour standards. An integer is line 34 of form LE-39.0.2-V, the pay subject to the contribution, which you worked out. A list has the pay of each employee: each is cut at the year's maximum, and they are added up. It is needed: 0 for an employer that owes none. Spec: `labour`
    * `:labour_standards_type`: line 60.1, for 2024 only: 1 a municipality, metropolitan community or public transit authority, 2 a school service centre, school board or educational institution, 3 a daycare centre, 4 a public health and social services institution. The rate is then 0.05%. Spec: `labourType`
    * `:skills_fund_payroll`: line 71, total payroll for the workforce skills development fund, if not `employment_income`. Spec: `trainingPay`
    * `:training_spent`: eligible training expenditures this year. Spec: `training`
    * `:training_carried`: eligible training expenditures left from earlier years. Spec: `trainingCarried`
    * `:training_certificate`: whether the employer has a training initiative quality certificate, and so owes nothing to the workforce skills development fund. Spec: `certificate`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Summary.Rl1Summary.new(2026, 30_000_000, 30_000_000, labour_standards_pay: [5_000_000, 10_300_000]).labour_standards_pay
      [5_000_000, 10_300_000]
  """
  @spec new(integer, integer, integer, keyword) :: t
  def new(year, employment_income, total_payroll, options \\ []) do
    options =
      Keyword.validate!(options, [
        :qpp,
        :qpp2,
        :qpip,
        :qpip_insurable_earnings,
        :income_tax,
        :rl25_income_tax,
        :other_income_tax,
        :qpp_paid,
        :qpip_paid,
        :income_tax_paid,
        :health_fund_paid,
        :labour_standards_paid,
        :health_fund_pay,
        :sector,
        :health_fund_relief,
        :investment_project_pay,
        :labour_standards_pay,
        :labour_standards_type,
        :skills_fund_payroll,
        :training_spent,
        :training_carried,
        :training_certificate
      ])

    struct!(%__MODULE__{year: year, employment_income: employment_income, total_payroll: total_payroll}, options)
  end
end
