defmodule PayrollCa.PayrollTax.TerritoryDays do
  @moduledoc """
  The days that set the share of a year's remuneration for the territorial payroll tax.

    * `worked`: days worked in the territory, with parts of days. Spec: `days`
    * `employed`: days employed by that employer in the year. Spec: `employed`
  """

  @enforce_keys [:worked, :employed]
  defstruct [:worked, :employed]

  @type t :: %__MODULE__{worked: integer, employed: integer}

  @doc false
  # The days from a struct, a keyword list or a map. `nil` is no days.
  @spec cast(t | keyword | map | nil) :: t | nil
  def cast(nil), do: nil
  def cast(%__MODULE__{worked: w, employed: e} = days) when is_integer(w) and is_integer(e), do: days
  def cast(%__MODULE__{} = days), do: raise(ArgumentError, "worked and employed must be integers, got: #{inspect(days)}")
  def cast(%{} = map) when not is_struct(map), do: cast(Map.to_list(map))

  def cast(options) when is_list(options) do
    options = Keyword.validate!(options, [:worked, :employed])
    cast(struct!(__MODULE__, options))
  end

  def cast(other), do: raise(ArgumentError, "days must be [worked: …, employed: …], got: #{inspect(other)}")
end
