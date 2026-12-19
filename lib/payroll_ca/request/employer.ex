defmodule PayrollCa.Request.Employer do
  @moduledoc """
  What the employer's share needs. Money is in cents.

  ## Fields

  | Field | Default | What it is |
  |---|---|---|
  | `ei_multiple` | 14000 | The employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. Spec: `ER` |
  | `qpip_ytd` | `nil` | The employer's QPIP premiums so far, if known. Spec: `QPIPRYTD` |
  | `health_fund` | `nil` | For Quebec's health services fund: `{annual_payroll, sector}`. The first is the total payroll for the year. The second is `:general`, `:primary` (more than half of the payroll is in the primary and manufacturing sectors) or `:public`. Spec: `HSFPAYROLL` or `HSFSECTOR` |
  | `health_fund_pay` | `nil` | The pay that the fund is on, if not all of it. Spec: `HSFPAY` |
  | `health_fund_relief` | `:none` | The fund's exemption for agriculture, forestry and fishing: `:none`, `:half` or `:full`. Spec: `HSFEXEMPT` |
  | `workers_comp_rate` | `nil` | The workers' compensation rate, in thousandths of a percent, so $1.30 for each $100 is 1300. Spec: `WCBRATE` |
  | `workers_comp_pay` | `nil` | The assessable part of this pay, if not all of it. Spec: `WCBPAY` |
  | `workers_comp_ytd` | 0 | Assessable earnings so far this year. Spec: `WCBYTD` |
  | `workers_comp_maximum` | `nil` | The maximum assessable earnings, if not the one on file. Spec: `WCBMAX` |
  """

  defstruct ei_multiple: 14_000,
            qpip_ytd: nil,
            health_fund: nil,
            health_fund_pay: nil,
            health_fund_relief: :none,
            workers_comp_rate: nil,
            workers_comp_pay: nil,
            workers_comp_ytd: 0,
            workers_comp_maximum: nil

  @typedoc "The kinds of employer that have their own rate for the health services fund. Spec: `HSFSECTOR`"
  @type sector :: :general | :primary | :public

  @typedoc "The temporary exemption from the health services fund for agriculture, forestry and fishing. Spec: `HSFEXEMPT`"
  @type relief :: :none | :half | :full

  @type t :: %__MODULE__{
          ei_multiple: integer,
          qpip_ytd: integer | nil,
          health_fund: {integer, sector} | nil,
          health_fund_pay: integer | nil,
          health_fund_relief: relief,
          workers_comp_rate: integer | nil,
          workers_comp_pay: integer | nil,
          workers_comp_ytd: integer,
          workers_comp_maximum: integer | nil
        }
end
