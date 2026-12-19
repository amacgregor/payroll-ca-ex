defmodule PayrollCa.Error do
  @moduledoc """
  Why a request was refused.

  `code` is stable, so match on it. `message` can change from one version to the next. `field` names the field
  for a code that covers several, such as `:negative`. For a code of a slip it is the number of the code, such as
  `40`.
  """

  defexception [:code, :field, :message]

  @type t :: %__MODULE__{code: atom, field: atom | String.t() | integer | nil, message: String.t()}

  @doc false
  @spec new(atom, String.t(), atom | String.t() | integer | nil) :: t
  def new(code, message, field \\ nil), do: %__MODULE__{code: code, field: field, message: message}

  @doc false
  # An amount that must not be negative. `field` is the name of the field, such as `:union_dues`.
  @spec negative(atom | String.t()) :: t
  def negative(field), do: new(:negative, "#{field} must not be negative", field)
end
