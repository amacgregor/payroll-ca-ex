defmodule PayrollCa.PayrollTax.Group do
  @moduledoc """
  The associated employers that an employer is counted with.

  Money is in cents.

    * `payroll`: the payroll of all the associated employers, with this one. Spec: `groupPayroll`
    * `exemption_share`: this employer's share of the group's exemption, 0 if they filed no agreement. Spec: `exemptionShare`
  """

  @enforce_keys [:payroll, :exemption_share]
  defstruct [:payroll, :exemption_share]

  @type t :: %__MODULE__{payroll: integer, exemption_share: integer}

  @doc false
  # A group from a struct, a keyword list or a map. `nil` is no group.
  @spec cast(t | keyword | map | nil) :: t | nil
  def cast(nil), do: nil
  def cast(%__MODULE__{payroll: p, exemption_share: s} = group) when is_integer(p) and is_integer(s), do: group
  def cast(%__MODULE__{} = group), do: raise(ArgumentError, "payroll and exemption_share of a group must be integers, got: #{inspect(group)}")
  def cast(%{} = map) when not is_struct(map), do: cast(Map.to_list(map))

  def cast(options) when is_list(options) do
    options = Keyword.validate!(options, [:payroll, :exemption_share])
    cast(struct!(__MODULE__, options))
  end

  def cast(other), do: raise(ArgumentError, "group must be [payroll: …, exemption_share: …], got: #{inspect(other)}")
end
