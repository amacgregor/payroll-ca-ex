defmodule PayrollCa.PayrollTax.Tax do
  @moduledoc """
  The payroll tax of one employer for one year.

  Money is in cents.

    * `exemption`: the exemption that was used. Spec: `exemption`
    * `taxable`: the part of the payroll that the rate is on. Spec: `taxable`
    * `rate`: the rate, in thousandths of a percent: 1950 is 1.95%. Spec: `rate`
    * `tax`: the tax for the year. Spec: `tax`
  """

  @enforce_keys [:exemption, :taxable, :rate, :tax]
  defstruct [:exemption, :taxable, :rate, :tax]

  @type t :: %__MODULE__{exemption: integer, taxable: integer, rate: integer, tax: integer}
end
