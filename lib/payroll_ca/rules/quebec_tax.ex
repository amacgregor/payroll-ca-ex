defmodule PayrollCa.Rules.QuebecTax do
  @moduledoc false
  # Quebec income tax, QPP and QPIP, from Revenu Québec's guide TP-1015.F (`TaxLean/Rules/QuebecTax.lean`).
  # Names follow the guide.
  #
  # `c` has the fields of `QuebecTax.Claims`: `e` (personal tax credits from form TP-1015.3-V), `q` (`Q + Q1`,
  # amounts withheld this period for fund shares), `l` (additional tax), `j` (`J + J1`, annual deductions) and
  # `k1` (credits that Revenu Québec authorized).

  import PayrollCa.Arith
  alias PayrollCa.Rules.{Provinces, Quebec}
  alias PayrollCa.Rules.Deduction, as: D

  # `Y`: annual Quebec tax on taxable income `i`. `fund` is the year's purchase of fund shares.
  def annual_tax(e, c, i, fund) do
    max(0, Provinces.rate_tax(e.quebec.brackets, i) - c.k1 - round_div(14 * c.e, 100) - round_div(15 * fund, 100))
  end

  # `CS`: the QPP additional contributions for the period. `s3` is pensionable pay with any lump sum.
  def cs(e, x, s3), do: D.f5(Quebec.for_quebec(e), %{x | i: s3})

  # `H`: the deduction for workers for the period.
  def h(e, p, pay), do: min(round_div(6 * pay, 100), round_div(e.quebec.workers_max, p))

  # `I`: annual taxable income. `csa` is the part of `CS` on regular pay.
  def taxable(e, c, x, csa), do: max(0, x.p * (x.i - x.f - h(e, x.p, x.i) - csa) - c.j)

  # `S3 − B2`: pensionable pay without the lump sum.
  def pensionable(y), do: y.pay.i + y.pay.adj_pi

  # `CSA`: the part of `CS` on the regular pay when a lump sum is paid.
  def csa(e, y), do: round_div(cs(e, y.pay, y.pay.i + y.b) * pensionable(y), pensionable(y) + y.b)

  # `CSB`: the part of `CS` on the lump sum.
  def csb(e, y), do: round_div(cs(e, y.pay, y.pay.i + y.b) * y.b, pensionable(y) + y.b)

  # Tax on a small lump sum: 7%.
  def flat(y), do: round_div(7 * y.b, 100)

  # Method 1: `H2`, the deduction for workers for the period. `g` has the fields of `QuebecTax.Accrued`.
  def h2(e, y, g) do
    min(round_div(6 * (y.b1 + y.b + g.g1 + y.pay.i + y.last), 100), round_div(e.quebec.workers_max - g.h1, g.pr))
  end

  # Method 1: `I1`, annual taxable income without lump sums.
  def lump1_income(e, c, y, g) do
    max(0, g.g1 - g.f1 - g.h1 - g.csa1 + g.pr * (y.pay.i + y.last - y.pay.f - h2(e, y, g) - csa(e, y)) - c.j)
  end

  # Quebec tax on the lump sum, by method 1: the annual tax with it less the tax without it.
  def tax_on_lump(e, c, y, g) do
    if g.g1 + g.pr * (y.pay.i + y.last) + y.b1 + y.b <= e.quebec.basic_amount do
      flat(y)
    else
      before = lump1_income(e, c, y, g) + (y.b1 - y.f4) - y.f5bytd
      max(0, annual_tax(e, c, before + (y.b - y.f3) - csb(e, y), y.pay.p * c.q) - annual_tax(e, c, before, y.pay.p * c.q))
    end
  end

  # Quebec tax on the pay, without any lump sum paid with it.
  def tax_on_pay(e, c, y) do
    max(0, round_div(annual_tax(e, c, taxable(e, c, y.pay, csa(e, y)), y.pay.p * c.q), y.pay.p) + c.l)
  end

  # Section 2.2. `u` has the fields of `QuebecTax.Cumulative`. Its totals run from the start of the year and
  # include this period.

  # The same totals without this period's lump sum `b` and its share `csb` of the additional QPP.
  def without(u, b, csb), do: %{u | b: u.b - b, csb: u.csb - csb}

  # What a commission adds to `G`: the commission times the percentage on form TP-1015.R.13.1-V.
  def commission_pay(commission, percentage), do: round_div(commission * percentage, 10_000)

  def cumulative_h(e, u, pay) do
    min(round_div(6 * pay, 100), if(e.quebec.workers_by_period, do: round_div(e.quebec.workers_max * u.n, u.p), else: e.quebec.workers_max))
  end

  def cumulative_income(e, c, u) do
    max(0, round_div(u.p * (u.g - u.f - cumulative_h(e, u, u.g + u.b) - u.csa), u.n) + u.b - u.csb - c.j)
  end

  def cumulative_year(e, c, u), do: annual_tax(e, c, cumulative_income(e, c, u), round_div(u.p * c.q, u.n))

  # Quebec tax on pay that varies, with any lump sum in it.
  def tax_varies(e, c, u), do: max(0, round_div(cumulative_year(e, c, u) * u.n, u.p) - u.m + c.l)

  # `Ap`: the employee's QPIP premium. A positive premium under one cent is one cent.
  def qpip(e, eligible, ytd), do: max(0, min(e.quebec.qpip_max_premium - ytd, cent_up(e.quebec.qpip_rate_per100000 * eligible, 100_000)))
end
