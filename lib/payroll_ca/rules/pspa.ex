defmodule PayrollCa.Rules.Pspa do
  @moduledoc false
  # Past service pension adjustments: `TaxLean/Pspa.lean`.
  #
  # From CRA's guide T4104. The pension credit of each past year is worked out with the benefits before the event
  # and after it. Both use the benefit limit of the year of the event.
  #
  # A `Past` is `%{year, before, after}`: a past year, with the benefit earned in it before the event and after.
  # A `Room` is `%{unused, accumulated, withdrawals, reversal}`, what CRA's test uses: unused RRSP room at the end
  # of last year, which can be negative, PSPAs already counted this year, qualifying withdrawals, and any pension
  # adjustment reversal. An `Individual` is `%{assets, years, age, liability}`: the assets in the employee's other
  # plans, years of past service, age, and the cost of the past service.

  import PayrollCa.Arith, only: [round_div: 2]
  import PayrollCa.Rules.Pension, only: [credit: 2, to_dollar: 1]

  # $600 since 1997, and $1,000 until then.
  @spec offset(integer) :: integer
  def offset(year), do: if(year < 1997, do: 100_000, else: 60_000)

  @spec credits(integer, (map -> integer), [map]) :: integer
  def credits(limit, f, xs), do: xs |> Enum.map(&credit(limit, {:defined_benefit, f.(&1), offset(&1.year)})) |> Enum.sum()

  @spec basic(integer, integer, integer, integer) :: integer
  def basic(after_, before, transfers, excess), do: max(0, after_ - before - transfers + excess)

  # `non_vested` is the credit that the rule for the year of termination took off, and `paid` the benefits
  # already paid or transferred elsewhere.
  @spec modified(integer, integer, integer, integer, integer) :: integer
  def modified(after_, before, non_vested, paid, transfers) do
    max(0, max(0, after_ - before) + non_vested + max(0, paid - max(0, before - after_)) - transfers)
  end

  # The most that CRA certifies.
  @spec most(map) :: integer
  def most(r), do: 800_000 + r.unused + r.withdrawals - r.accumulated + r.reversal

  # The transfer that an individual plan needs, and the PSPA after it. `increase` is by the basic method with no
  # transfer.
  @spec individual(integer, map, map) :: {integer, integer}
  def individual(increase, x, r) do
    savings = to_dollar(round_div(x.assets * x.years, min(35, x.age - 18))) + max(0, r.unused)
    a = max(increase, min(savings, x.liability))
    transfer = max(0, a - max(0, most(r)))
    {transfer, a - transfer}
  end
end
