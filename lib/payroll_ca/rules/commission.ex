defmodule PayrollCa.Rules.Commission do
  @moduledoc false
  # A commission payment with Form TD1X (`TaxLean/Rules/Commission.lean`). `x` has the fields of
  # `Commission.Input`.

  import PayrollCa.Arith
  alias PayrollCa.Rules.{Annual, Extras, Provinces}
  alias PayrollCa.Rules.Deduction, as: D

  # The CPP basic exemption for this payment.
  def exemption(e, %{p: p}) when not is_nil(p), do: fdiv(e.cpp.exemption, p)
  def exemption(e, %{n: n}) when not is_nil(n), do: max(fdiv(e.cpp.exemption * n, 365), fdiv(e.cpp.exemption, 52))
  def exemption(e, _x), do: fdiv(e.cpp.exemption, 52)

  def c(e, x) do
    max(0, min(D.less_other(e, D.prorate(e.cpp.max_total, x.pm), x.dt) - x.d, D.cpp_regular(e, x.g + x.adj_pi - exemption(e, x))))
  end

  def c2(e, x) do
    max(
      0,
      min(
        D.prorate(e.cpp.max2, x.pm) - x.d2t - x.d2,
        round_div(e.cpp.rate2 * (x.piytd + (x.g + x.adj_gross) - max(x.piytd, D.prorate(e.cpp.ympe, x.pm))), 10_000)
      )
    )
  end

  def ei(e, x) do
    if x.moved, do: D.ei_moved(e, x.g + x.adj_ie, x.ieytd), else: max(0, min(e.ei.max_premium - x.d1, D.ei_regular(e, x.g + x.adj_ie)))
  end

  # `F5`: the CPP additional contributions for the year, estimated from `I1`.
  def f5(e, x) do
    min(
      D.prorate(e.cpp.max_total, x.pm) - D.prorate(e.cpp.max_base, x.pm),
      max(0, round_div(D.add_rate(e) * (x.i1 + x.adj_pi1 - e.cpp.exemption), 10_000))
    ) +
      min(D.prorate(e.cpp.max2, x.pm), max(0, round_div(e.cpp.rate2 * (x.i1 + x.adj_pi1 - D.prorate(e.cpp.ympe, x.pm)), 10_000)))
  end

  # `A = I1 − F − F2 − F5 − U1 − HD − F1 − E`.
  def a(e, x), do: x.i1 - x.fa - x.f2 - f5(e, x) - x.u1 - Extras.deductions(x.extras) - x.e

  # Annual base CPP contribution on `I1`, for the credit.
  def cpp_base(e, x) do
    min(
      D.base_after_move(e, D.prorate(e.cpp.max_base, x.pm), x.dt),
      max(0, round_div(e.cpp.base_rate * (x.i1 + x.adj_pi1 - e.cpp.exemption), 10_000))
    )
  end

  # Annual EI premium on `I1`, for the credit.
  def ei_base(e, x), do: min(e.ei.max_premium, max(0, round_div(e.ei.rate * (x.i1 + x.adj_ie1), 10_000)))

  def t1(e, x), do: Annual.fed_tax(e, x.tc, a(e, x), cpp_base(e, x), ei_base(e, x), x.i1, x.extras)
  def t2(e, x), do: Annual.prov_tax(e, x.province, x.tcp, a(e, x), cpp_base(e, x), ei_base(e, x), x.i1, x.extras)

  # Federal tax on the payment: `T1 / (I1 / G)`.
  def fed_tax(e, x), do: round_div(t1(e, x) * x.g, x.i1)

  # Provincial tax on the payment: `T2 / (I1 / G)`.
  def prov_tax(e, x), do: round_div(t2(e, x) * x.g, x.i1)

  # `TC` and `TCP` by T4127's formulas, for an employee with no TD1.
  def formula_tc(e, x), do: Provinces.bpaf(e.fed, a(e, x) + x.extras.northern_residents_deduction)

  def formula_tcp(e, x) do
    Provinces.claim_amount(e.provinces[x.province], formula_tc(e, x), a(e, x) + x.extras.northern_residents_deduction)
  end
end
