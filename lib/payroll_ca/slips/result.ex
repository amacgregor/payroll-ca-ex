defmodule PayrollCa.Slips.Result do
  @moduledoc """
  The slips of one employee's year.

    * `t4`: one `PayrollCa.Slips.T4` for each province of employment, in the order that the provinces first have a pay. Spec: `slips`
    * `rl1`: the `PayrollCa.Slips.Rl1`, if there was a pay in Quebec. `nil` if not. A worker who is not an employee has one only with fees that had Quebec income tax withheld, or commissions. Spec: `rl1`
    * `review`: the CRA's yearly check of the slips together, a `PayrollCa.Review.Result`. For the pays in Quebec it is for EI only. Spec: `check`
    * `pension_limits`: the limits on the pension adjustment, a `PayrollCa.Slips.PensionLimits`. With `plans`, unless the employee died. `nil` if not. Spec: `pension`
  """

  @enforce_keys [:t4, :review]
  defstruct [:t4, :rl1, :review, :pension_limits]

  @type t :: %__MODULE__{
          t4: [PayrollCa.Slips.T4.t()],
          rl1: PayrollCa.Slips.Rl1.t() | nil,
          review: PayrollCa.Review.Result.t(),
          pension_limits: PayrollCa.Slips.PensionLimits.t() | nil
        }
end
