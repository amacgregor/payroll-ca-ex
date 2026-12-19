defmodule PayrollCa.Rules.Quebec do
  @moduledoc false
  # The federal side for an employee in Quebec (`TaxLean/Rules/Quebec.lean`).
  #
  # It is the calculation for the other provinces with QPP in place of CPP, Quebec's EI rate, a credit for QPIP
  # premiums, and an abatement of federal tax.

  import PayrollCa.Arith
  alias PayrollCa.Rules.{Extras, Provinces}
  alias PayrollCa.Rules.Bonus, as: B
  alias PayrollCa.Rules.Commission, as: Com
  alias PayrollCa.Rules.Deduction, as: D

  # The edition with Quebec's QPP and EI amounts in place of CPP and EI. The rates in `quebec` become those of
  # CPP, which is the other plan for an employee who moved. TP-1015.F: QPP above zero but under one cent is one
  # cent.
  def for_quebec(e) do
    %{
      e
      | cpp: %{
          e.cpp
          | rate: e.quebec.qpp_rate,
            base_rate: e.quebec.qpp_base_rate,
            max_total: e.quebec.qpp_max_total,
            max_base: e.quebec.qpp_max_base,
            min_cent: true
        },
        ei: %{e.ei | rate: e.quebec.ei_rate, max_premium: e.quebec.ei_max_premium},
        quebec: %{e.quebec | qpp_rate: e.cpp.rate, qpp_base_rate: e.cpp.base_rate}
    }
  end

  # The QPIP premium on an amount, before the annual maximum.
  def qpip_on(e, amount), do: max(0, round_div(e.quebec.qpip_rate_per100000 * amount, 100_000))

  # The annual QPIP premium that the credit is on.
  def qpip_base(e, annual), do: min(e.quebec.qpip_max_premium, annual)

  # The QPIP credit base for a pay: the maximum once premiums reach it.
  def qpip_credit(e, ytd, now, annual) do
    if e.quebec.qpip_max_premium <= ytd + qpip_on(e, now), do: e.quebec.qpip_max_premium, else: qpip_base(e, annual)
  end

  # `T3` for a Quebec employee, with `K2Q`. `ip` is the QPIP credit base.
  def t3(e, tc, a, cb, eb, ip, inc, x) do
    low = hd(e.fed.brackets).rate

    max(
      0,
      Provinces.rate_tax(e.fed.brackets, a) -
        round_div(low * tc, 10_000) -
        (round_div(low * cb, 10_000) + round_div(low * eb, 10_000) + round_div(low * ip, 10_000)) -
        x.federal_credits -
        round_div(low * min(inc, e.fed.cea), 10_000)
    )
  end

  # Federal tax after the fund credit and the abatement.
  def abate(e, t3, lcf), do: max(0, max(0, t3 - lcf) - round_div(e.quebec.abatement_per1000 * t3, 1000))

  # `T1`: annual federal tax for a Quebec employee.
  def t1(e, tc, a, cb, eb, ip, inc, x), do: abate(e, t3(e, tc, a, cb, eb, ip, inc, x), Extras.lcf(x))

  # `T1` for a salaried pay period.
  def salary_t1(e, x) do
    q = for_quebec(e)

    t1(
      e,
      x.tc,
      D.a(q, x),
      D.cpp_credit_base(q, x),
      D.ei_credit_base(q, x),
      qpip_credit(e, x.qpipytd, x.i + x.adj_ip, x.p * qpip_on(e, x.i + x.adj_ip)),
      x.p * x.i,
      x.extras
    )
  end

  # `T1` for a commission payment.
  def commission_t1(e, x) do
    q = for_quebec(e)
    t1(e, x.tc, Com.a(q, x), Com.cpp_base(q, x), Com.ei_base(q, x), qpip_base(e, qpip_on(e, x.i1 + x.adj_ip1)), x.i1, x.extras)
  end

  # Federal tax on a commission payment.
  def commission_fed(e, x), do: round_div(commission_t1(e, x) * x.g, x.i1)

  def bonus_reg_t1(e, y) do
    q = for_quebec(e)

    t1(
      e,
      y.pay.tc,
      B.a_reg(q, y),
      B.reg_cpp_base(q, y),
      B.reg_ei_base(q, y),
      qpip_credit(e, y.pay.qpipytd, y.pay.i + y.pay.adj_ip + y.b, y.pay.p * qpip_on(e, y.pay.i + y.pay.adj_ip)),
      y.pay.p * y.pay.i,
      y.pay.extras
    )
  end

  def bonus_step2(e, y) do
    q = for_quebec(e)

    t1(
      e,
      y.pay.tc,
      B.a2(q, y),
      B.step_cpp_base(q, y, B.bonus_cpp_base(q, y.b1)),
      B.step_ei_base(q, y, B.ei_on(q, y.b1)),
      qpip_credit(e, y.pay.qpipytd, y.pay.i + y.pay.adj_ip + y.b, y.pay.p * qpip_on(e, y.pay.i + y.last + y.pay.adj_ip) + qpip_on(e, y.b1)),
      y.pay.p * (y.pay.i + y.last) + y.b1,
      y.pay.extras
    )
  end

  def bonus_step1(e, y) do
    q = for_quebec(e)

    t1(
      e,
      y.pay.tc,
      B.a1(q, y),
      B.step_cpp_base(q, y, B.bonus_cpp_base(q, y.b1) + B.bonus_cpp_base(q, y.b)),
      B.step_ei_base(q, y, B.ei_on(q, y.b1) + B.ei_on(q, y.b)),
      qpip_credit(
        e,
        y.pay.qpipytd,
        y.pay.i + y.pay.adj_ip + y.b,
        y.pay.p * qpip_on(e, y.pay.i + y.last + y.pay.adj_ip) + qpip_on(e, y.b1) + qpip_on(e, y.b)
      ),
      y.pay.p * (y.pay.i + y.last) + y.b1 + y.b,
      y.pay.extras
    )
  end

  # Federal tax on the regular pay and on the bonus, for a pay with a bonus.
  def bonus(e, y) do
    q = for_quebec(e)

    fed_b =
      if B.a1(q, y) <= B.flat_limit(), do: max(0, round_div(10 * (y.b - y.f3), 100)), else: max(0, bonus_step1(e, y) - bonus_step2(e, y))

    %{fed: round_div(bonus_reg_t1(e, y), y.pay.p), fed_b: fed_b}
  end
end
