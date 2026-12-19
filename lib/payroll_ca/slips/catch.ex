defmodule PayrollCa.Slips.Catch do
  @moduledoc """
  A fisher's part of a catch, which gives the codes 78 to 80 of a pay.

  Start with `owner/2` or `crew/2`, or fill the struct. Money is in cents. A share is in hundredths of a percent:
  10000 is all of it.

      iex> PayrollCa.Slips.Catch.owner(100_000, crew: 40_000)
      %PayrollCa.Slips.Catch{type: :owner, gross: 100_000, crew: 40_000, wages: 0, share: 10_000}

  ## Fields

    * `type`: `:owner` for a fisher who owns or leases the boat or gear, or employs others. A quarter of the gross value comes off, then what the other crew members get, then wages. Code 78 has `gross`, and code 79 the fisher's part. `:crew` for any other fisher. Code 80 has the share of `gross`. Spec: `type`
    * `gross`: the gross value of the catch. For `:crew`, the value that the share is of. Spec: `gross`
    * `crew`: what the other crew members get. For `:owner` only. The default is 0. Spec: `crew`
    * `wages`: what employees get. For `:owner` only. The default is 0. Spec: `wages`
    * `share`: this fisher's share. The default is 10000. Spec: `share`
  """

  @enforce_keys [:type, :gross]
  defstruct [:type, :gross, crew: 0, wages: 0, share: 10_000]

  @type t :: %__MODULE__{type: :owner | :crew, gross: integer, crew: integer, wages: integer, share: integer}

  @doc """
  The catch of a fisher who owns or leases the boat or gear, or employs others. Spec: `type` 1 and `gross`

  ## Options

    * `:crew`: what the other crew members get. Spec: `crew`
    * `:wages`: what employees get. Spec: `wages`
    * `:share`: this fisher's share, in hundredths of a percent, if not all. Spec: `share`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Slips.Catch.owner(100_000, share: 6_500).share
      6_500
  """
  @spec owner(integer, crew: integer, wages: integer, share: integer) :: t
  def owner(gross, options \\ []) do
    struct!(%__MODULE__{type: :owner, gross: gross}, Keyword.validate!(options, [:crew, :wages, :share]))
  end

  @doc """
  The catch of any other fisher. Spec: `type` 2 and `gross`

  ## Options

    * `:share`: this fisher's share of `gross`, in hundredths of a percent, if not all. Spec: `share`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Slips.Catch.crew(100_000, share: 2_000)
      %PayrollCa.Slips.Catch{type: :crew, gross: 100_000, crew: 0, wages: 0, share: 2_000}
  """
  @spec crew(integer, share: integer) :: t
  def crew(gross, options \\ []) do
    struct!(%__MODULE__{type: :crew, gross: gross}, Keyword.validate!(options, [:share]))
  end

  @doc false
  # A catch from the struct or from a keyword list of its fields.
  @spec cast(t | keyword | nil) :: t | nil
  def cast(nil), do: nil

  def cast(%__MODULE__{type: type, gross: g, crew: c, wages: w, share: s} = x)
      when type in [:owner, :crew] and is_integer(g) and is_integer(c) and is_integer(w) and is_integer(s),
      do: x

  def cast(%__MODULE__{} = x), do: raise(ArgumentError, "a catch has the type :owner or :crew and integer amounts, got: #{inspect(x)}")

  def cast(options) when is_list(options) do
    options = Keyword.validate!(options, [:type, :gross, :crew, :wages, :share])
    cast(struct!(__MODULE__, options))
  end

  def cast(other), do: raise(ArgumentError, "catch must be a PayrollCa.Slips.Catch or [type: …, gross: …], got: #{inspect(other)}")
end
