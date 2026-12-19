defmodule PayrollCa.Slips.PensionLimits do
  @moduledoc """
  The limits on the pension adjustment. The CRA can revoke the registration of a plan that goes over them.

  Money is in cents.

    * `maximum`: the lesser of the money purchase limit and 18% of earnings. Spec: `most`
    * `excess`: how far the pension adjustment is over `maximum`. Spec: `over`
    * `profit_sharing_maximum`: the lesser of half the money purchase limit and 18% of earnings. Spec: `profitSharingMost`
    * `profit_sharing_excess`: how far the credits of the deferred profit sharing plans are over `profit_sharing_maximum`. Spec: `profitSharingOver`
  """

  @enforce_keys [:maximum, :excess, :profit_sharing_maximum, :profit_sharing_excess]
  defstruct [:maximum, :excess, :profit_sharing_maximum, :profit_sharing_excess]

  @type t :: %__MODULE__{maximum: integer, excess: integer, profit_sharing_maximum: integer, profit_sharing_excess: integer}
end
