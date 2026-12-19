defmodule PayrollCa.Rules.TerritorialYear do
  @moduledoc false
  # The payroll tax of the Northwest Territories and Nunavut for an employee's year: the `Year` part of
  # `TaxLean/Rules/Territorial.lean`.
  #
  # The Acts do not say how to round. The share is rounded to the cent, and then the tax.

  import PayrollCa.Arith, only: [round_div: 2]

  # 2%, in basis points, in both territories.
  @rate PayrollCa.Data.Amounts.all().territorial_rate

  # The prescribed amount of section 3(2.2).
  @threshold 500_000

  @spec rate() :: integer
  def rate, do: @rate

  @spec threshold() :: integer
  def threshold, do: @threshold

  # The tax on an amount of remuneration.
  @spec tax(integer) :: integer
  def tax(pay), do: round_div(@rate * pay, 10_000)

  # `y` is the `Year` of the Lean source: `remuneration` from this employer in the year, `days` worked in the
  # territory, days `employed` by this employer in the year, and `outside` for an employee who normally works
  # outside the territory.
  @spec share(map) :: integer
  def share(y), do: if(y.outside, do: round_div(y.remuneration * y.days, y.employed), else: y.remuneration)

  # The remuneration that the tax is on, and the tax.
  @spec year(map) :: %{share: integer, tax: integer}
  def year(y) do
    share = share(y)
    %{share: share, tax: if(y.outside and share <= @threshold, do: 0, else: tax(share))}
  end
end
