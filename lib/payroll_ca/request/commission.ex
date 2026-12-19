defmodule PayrollCa.Request.Commission do
  @moduledoc """
  Form TD1X: the year's estimates for an employee paid by commission. Money is in cents.

  ## Fields

  | Field | Default | What it is |
  |---|---|---|
  | `annual_remuneration` | 0 | Total remuneration for the year. It must be more than zero. Spec: `I1` |
  | `annual_expenses` | 0 | Expenses for the year. Spec: `E` |
  | `days_since_last` | `nil` | Days since the last commission payment. Spec: `N` |
  | `annual_pension_contributions` | 0 | Pension contributions for the year. Spec: `FA` |
  | `annual_pensionable` | `nil` | The pensionable part of the year's remuneration, if not all of it. Spec: `PI1` |
  | `annual_insurable` | `nil` | The insurable part of the year's remuneration, if not all of it. Spec: `IE1` |
  | `annual_qpip_eligible` | `nil` | The part of the year's remuneration eligible for QPIP, if not the insurable part. Spec: `IP1` |
  | `annual_whole` | `nil` | The whole of the year's pay. The published rules do not use it. Spec: `GROSS1` |
  """

  defstruct annual_remuneration: 0,
            annual_expenses: 0,
            days_since_last: nil,
            annual_pension_contributions: 0,
            annual_pensionable: nil,
            annual_insurable: nil,
            annual_qpip_eligible: nil,
            annual_whole: nil

  @type t :: %__MODULE__{
          annual_remuneration: integer,
          annual_expenses: integer,
          days_since_last: integer | nil,
          annual_pension_contributions: integer,
          annual_pensionable: integer | nil,
          annual_insurable: integer | nil,
          annual_qpip_eligible: integer | nil,
          annual_whole: integer | nil
        }
end
