defmodule PayrollCa.PayrollTax.TerritorialTax do
  @moduledoc """
  The territorial payroll tax of one employee's year.

  Money is in cents.

    * `taxable`: the remuneration that the tax is on. Spec: `share`
    * `tax`: the tax for the year. Spec: `tax`
  """

  @enforce_keys [:taxable, :tax]
  defstruct [:taxable, :tax]

  @type t :: %__MODULE__{taxable: integer, tax: integer}
end
