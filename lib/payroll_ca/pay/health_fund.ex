defmodule PayrollCa.Pay.HealthFund do
  @moduledoc """
  Quebec's health services fund for one pay. The employer pays it.

  ## Fields

  | Field | What it is |
  |---|---|
  | `rate` | The contribution rate in hundredths of a percent. Spec: `HSFRATE` |
  | `contribution` | The contribution, in cents. Spec: `HSF` |
  """

  @enforce_keys [:rate, :contribution]
  defstruct [:rate, :contribution]

  @type t :: %__MODULE__{rate: integer, contribution: integer}
end
