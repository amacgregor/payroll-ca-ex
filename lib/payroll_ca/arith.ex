defmodule PayrollCa.Arith do
  @moduledoc false
  # The arithmetic that every formula uses. Integers in Elixir have no size limit, so a product of two amounts
  # of money needs no care.

  @doc """
  `n / d` rounded to the nearest integer, half up. `d` must be positive.

  The division rounds down and not toward zero, because annual taxable income can be negative. As in the Lean
  source, a division by zero is zero.
  """
  @spec round_div(integer, integer) :: integer
  def round_div(_n, 0), do: 0
  def round_div(n, d), do: Integer.floor_div(2 * n + d, 2 * d)

  @doc "Rounds to the cent, half up, but never rounds a positive amount to zero."
  @spec cent_up(integer, integer) :: integer
  def cent_up(n, d) when n > 0, do: max(round_div(n, d), 1)
  def cent_up(n, d), do: round_div(n, d)

  @doc "Lean's `/` on integers with a positive divisor: it rounds down."
  @spec fdiv(integer, integer) :: integer
  def fdiv(_n, 0), do: 0
  def fdiv(n, d), do: Integer.floor_div(n, d)
end
