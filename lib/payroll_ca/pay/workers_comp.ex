defmodule PayrollCa.Pay.WorkersComp do
  @moduledoc """
  Workers' compensation for one pay. The employer pays it. Money is in cents.

  ## Fields

  | Field | What it is |
  |---|---|
  | `assessable` | The assessable earnings in this pay. Spec: `WCBBASE` |
  | `premium` | The premium. Spec: `WCB` |
  """

  @enforce_keys [:assessable, :premium]
  defstruct [:assessable, :premium]

  @type t :: %__MODULE__{assessable: integer, premium: integer}
end
