defmodule PayrollCa.Pension.PastServiceAdjustment do
  @moduledoc """
  A past service pension adjustment.

  Money is in cents.

    * `credits_after`: pension credits with the benefits after the event. Spec: `after`
    * `credits_before`: pension credits with the benefits before it. Spec: `before`
    * `adjustment`: the past service pension adjustment. Spec: `pspa`
    * `required_transfer`: the qualifying transfer that an individual plan needs. `nil` for the other methods. Spec: `transfer`
    * `certification`: a `PayrollCa.Pension.Certification`, CRA's certification, if the request has `unused_room`. `nil` without it. Spec: `most`, `certified` and `withdrawal`
  """

  alias PayrollCa.Pension.Certification

  @enforce_keys [:credits_after, :credits_before, :adjustment]
  defstruct [:credits_after, :credits_before, :adjustment, required_transfer: nil, certification: nil]

  @type t :: %__MODULE__{
          credits_after: integer,
          credits_before: integer,
          adjustment: integer,
          required_transfer: integer | nil,
          certification: Certification.t() | nil
        }
end
