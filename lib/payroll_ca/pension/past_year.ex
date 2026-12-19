defmodule PayrollCa.Pension.PastYear do
  @moduledoc """
  A past year of a past service event, with the benefit earned in it before the event and after.

  Money is in cents.

    * `year`: the past year, from 1995 to the year of the event. Spec: `year`
    * `benefit_before`: benefit earned in the year, before the event. Spec: `before`
    * `benefit_after`: benefit earned in the year, after the event. Spec: `after`
  """

  @enforce_keys [:year, :benefit_before, :benefit_after]
  defstruct [:year, :benefit_before, :benefit_after]

  @type t :: %__MODULE__{year: integer, benefit_before: integer, benefit_after: integer}

  @doc false
  # Past years from structs or from `{year, benefit_before, benefit_after}` tuples.
  @spec cast_all([t | {integer, integer, integer}]) :: [t]
  def cast_all(years) when is_list(years), do: Enum.map(years, &cast/1)
  def cast_all(other), do: raise(ArgumentError, "years must be a list, got: #{inspect(other)}")

  defp cast(%__MODULE__{year: y, benefit_before: b, benefit_after: a} = year) when is_integer(y) and is_integer(b) and is_integer(a), do: year
  defp cast({y, b, a}), do: cast(%__MODULE__{year: y, benefit_before: b, benefit_after: a})
  defp cast(other), do: raise(ArgumentError, "a past year must be {year, benefit_before, benefit_after} with integers, got: #{inspect(other)}")
end
