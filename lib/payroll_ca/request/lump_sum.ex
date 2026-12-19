defmodule PayrollCa.Request.LumpSum do
  @moduledoc """
  A bonus or a retroactive increase paid now. Money is in cents.

  ## Fields

  | Field | Default | What it is |
  |---|---|---|
  | `amount` | 0 | The bonus or the retroactive increase. Spec: `B` or `RETRO` |
  | `deductions` | 0 | Deductions taken from it, such as a pension contribution. Spec: `F3` |
  | `retro_periods` | `nil` | For a retroactive increase, the pay periods that it is for. The published rules do not use the number. Spec: `RETRON` |
  """

  defstruct amount: 0, deductions: 0, retro_periods: nil

  @type t :: %__MODULE__{amount: integer, deductions: integer, retro_periods: integer | nil}
end
