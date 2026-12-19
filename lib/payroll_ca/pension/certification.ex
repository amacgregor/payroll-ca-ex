defmodule PayrollCa.Pension.Certification do
  @moduledoc """
  What CRA's certification of a past service pension adjustment comes to.

  Money is in cents.

    * `maximum`: the most that CRA can certify. It can be negative. Spec: `most`
    * `certified`: whether the adjustment is within it. Spec: `certified`
    * `withdrawal_needed`: the smallest qualifying withdrawal that would get it certified. Spec: `withdrawal`
  """

  @enforce_keys [:maximum, :certified, :withdrawal_needed]
  defstruct [:maximum, :certified, :withdrawal_needed]

  @type t :: %__MODULE__{maximum: integer, certified: boolean, withdrawal_needed: integer}
end
