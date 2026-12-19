defmodule PayrollCa.Rules.Cumulative do
  @moduledoc false
  # Pay that varies: T4127 Option 2 (`TaxLean/Rules/Cumulative.lean`).
  #
  # `z` has the fields of `Cumulative.Input`: `now` (a `Bonus` input), `n`, `total`, and the year-to-date
  # amounts, which do not include this pay.

  import PayrollCa.Arith
  alias PayrollCa.Rules.{Annual, Bonus, Extras, Quebec}
  alias PayrollCa.Rules.Deduction, as: D

  # `S1 × amount`, where `S1` is total periods over periods so far.
  def project(total, n, amount), do: round_div(total * amount, n)

  def pay(z), do: z.now.pay.i + z.iytd

  def taxable(e, z) do
    pay(z) - (z.now.pay.f + z.fytd) - (z.now.pay.f2 + z.f2ytd) - (Bonus.f5a(e, z.now) + z.f5aytd) - (z.now.pay.u1 + z.u1ytd)
  end

  # `A`, projected annual taxable income, without the bonus payable now.
  def a(e, z) do
    max(0, project(z.total, z.n, taxable(e, z)) + (z.now.b1 - z.now.f4 - z.now.f5bytd) - Extras.deductions(z.now.pay.extras))
  end

  # `AB`: `A` with the bonus payable now.
  def ab(e, z) do
    max(
      0,
      project(z.total, z.n, taxable(e, z)) + (z.now.b1 - z.now.f4 - z.now.f5bytd) - Extras.deductions(z.now.pay.extras) +
        (z.now.b - z.now.f3 - Bonus.f5b(e, z.now))
    )
  end

  # Projected annual pay, with `bonus` on top. `adj` is what the earnings wanted have more than the pay.
  def annual_pay(z, bonus, adj \\ 0), do: project(z.total, z.n, pay(z) + adj) + bonus

  def cpp_base(e, z, bonus) do
    min(
      D.cpp_max_base(e, z.now.pay),
      max(0, round_div(e.cpp.base_rate * (annual_pay(z, bonus, z.now.pay.adj_pi + z.adj_piytd) - e.cpp.exemption), 10_000))
    )
  end

  def ei_base(e, z, bonus), do: min(e.ei.max_premium, round_div(e.ei.rate * annual_pay(z, bonus, z.now.pay.adj_ie + z.adj_ieytd), 10_000))

  # `T1 + T2` on annual taxable income `a`, with `bonus` in the year's pay.
  def annual_tax(e, z, a, bonus) do
    x = z.now.pay
    cb = cpp_base(e, z, bonus)
    eb = ei_base(e, z, bonus)
    inc = annual_pay(z, bonus)
    Annual.fed_tax(e, x.tc, a, cb, eb, inc, x.extras) + Annual.prov_tax(e, x.province, x.tcp, a, cb, eb, inc, x.extras)
  end

  # `T1` for an employee in Quebec, federal tax only.
  def quebec_annual_tax(e, z, a, bonus) do
    q = Quebec.for_quebec(e)
    x = z.now.pay

    Quebec.t1(
      e,
      x.tc,
      a,
      cpp_base(q, z, bonus),
      ei_base(q, z, bonus),
      Quebec.qpip_base(e, Quebec.qpip_on(e, annual_pay(z, bonus, x.adj_ip + z.adj_ipytd))),
      annual_pay(z, bonus),
      x.extras
    )
  end

  # `T` without `L`: `(annual tax − M1) / S1 − M`, never negative.
  def period_tax(total, n, annual, m, m1), do: max(0, round_div((annual - m1) * n, total) - m)

  # Tax on this pay, without the extra tax `L`.
  def tax(e, z), do: period_tax(z.total, z.n, annual_tax(e, z, a(e, z), z.now.b1), z.m, z.m1)

  # `TB`: tax on the bonus payable now, never negative.
  def bonus_tax(e, z), do: max(0, annual_tax(e, z, ab(e, z), z.now.b1 + z.now.b) - annual_tax(e, z, a(e, z), z.now.b1))

  # Federal tax on this pay in Quebec, without `L`.
  def quebec_tax(e, z) do
    q = Quebec.for_quebec(e)
    period_tax(z.total, z.n, quebec_annual_tax(e, z, a(q, z), z.now.b1), z.m, z.m1)
  end

  # Federal tax on the bonus payable now, in Quebec.
  def quebec_bonus_tax(e, z) do
    q = Quebec.for_quebec(e)
    max(0, quebec_annual_tax(e, z, ab(q, z), z.now.b1 + z.now.b) - quebec_annual_tax(e, z, a(q, z), z.now.b1))
  end
end
