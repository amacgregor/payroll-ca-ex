defmodule PayrollCa.Rules.Deduction do
  @moduledoc false
  # One pay period: CPP, CPP2, EI, federal tax and provincial tax (`TaxLean/Rules/Deduction.lean`).
  #
  # Each function has the symbol that T4127 uses for the factor, in lower case. All amounts are in cents. `e` is
  # a `PayrollCa.Edition`, and `x` is the map that `input/5` makes, with the fields of `Deduction.Input`.

  import PayrollCa.Arith
  alias PayrollCa.Rules.{Extras, Provinces}

  # What the employer knows for one pay period.
  def input(province, p, i, tc, tcp) do
    %{
      province: province,
      p: p,
      i: i,
      tc: tc,
      tcp: tcp,
      f: 0,
      u1: 0,
      piytd: 0,
      d: 0,
      d2: 0,
      dt: 0,
      d2t: 0,
      d1: 0,
      ieytd: 0,
      moved: false,
      qpipytd: 0,
      no_exemption: false,
      pm: 12,
      f2: 0,
      l: 0,
      extras: %PayrollCa.Request.Extras{},
      adj_pi: 0,
      adj_ie: 0,
      adj_ip: 0,
      adj_gross: 0
    }
  end

  # CPP basic exemption for the period: the annual exemption over `P`, third decimal dropped.
  def cpp_exemption(e, p), do: fdiv(e.cpp.exemption, p)

  # The exemption for this pay.
  def exemption_for(e, x), do: if(x.no_exemption, do: 0, else: cpp_exemption(e, x.p))

  # An annual CPP amount for `pm` pensionable months.
  def prorate(amount, pm), do: round_div(amount * pm, 12)

  # The annual maximum `m` of this plan less `dt` contributed to the other plan, at this plan's rate.
  def less_other(_e, m, 0), do: m
  def less_other(e, m, dt), do: round_div(m * e.quebec.qpp_rate - dt * e.cpp.rate, e.quebec.qpp_rate)

  # The maximum of the credit base in `K2R`, `K2RP` and `K2RQ`.
  def base_after_move(_e, m, 0), do: m
  def base_after_move(e, m, dt), do: round_div(m * e.quebec.qpp_rate + dt * (e.quebec.qpp_base_rate - e.cpp.base_rate), e.quebec.qpp_rate)

  def cpp_max_total(e, x), do: less_other(e, prorate(e.cpp.max_total, x.pm), x.dt)
  def cpp_max_base(e, x), do: base_after_move(e, prorate(e.cpp.max_base, x.pm), x.dt)
  def cpp_max2(e, x), do: prorate(e.cpp.max2, x.pm) - x.d2t
  def cpp_ympe(e, x), do: prorate(e.cpp.ympe, x.pm)

  # CPP at the full rate on regular pay less the exemption.
  def cpp_regular(e, amount) do
    if e.cpp.min_cent, do: cent_up(e.cpp.rate * amount, 10_000), else: round_div(e.cpp.rate * amount, 10_000)
  end

  # The first additional rate: the total rate less the base rate.
  def add_rate(e), do: e.cpp.rate - e.cpp.base_rate

  # `C`.
  def c(e, x), do: max(0, min(cpp_max_total(e, x) - x.d, cpp_regular(e, x.i + x.adj_pi - exemption_for(e, x))))

  # `W`: the greater of `PIYTD` and the YMPE.
  def w(e, x), do: max(x.piytd, cpp_ympe(e, x))

  # `C2`.
  def c2(e, x), do: max(0, min(cpp_max2(e, x) - x.d2, round_div(e.cpp.rate2 * (x.piytd + (x.i + x.adj_gross) - w(e, x)), 10_000)))

  # The EI rate times an amount.
  def ei_regular(e, amount) do
    if e.ei.min_cent, do: cent_up(e.ei.rate * amount, 10_000), else: round_div(e.ei.rate * amount, 10_000)
  end

  # `EI` after a move between Quebec and another province, on insurable pay `ie` after `iytd`.
  def ei_moved(e, ie, iytd), do: max(0, ei_regular(e, min(ie, max(0, e.ei.max_insurable - iytd))))

  # `EI`.
  def ei(e, x) do
    if x.moved, do: ei_moved(e, x.i + x.adj_ie, x.ieytd), else: max(0, min(e.ei.max_premium - x.d1, ei_regular(e, x.i + x.adj_ie)))
  end

  # `F5 = C × (additional rate / total rate) + C2`.
  def f5(e, x), do: round_div(add_rate(e) * c(e, x), e.cpp.rate) + c2(e, x)

  # `A = P × (I − F − F2 − F5 − U1) − HD − F1`.
  def a(e, x), do: x.p * (x.i - x.f - x.f2 - f5(e, x) - x.u1) - Extras.deductions(x.extras)

  # The CPP credit base by T4127. `c` is all the CPP for this pay, and `annual` the annualised base contribution.
  def cpp_base_text(e, x, c, annual) do
    if cpp_max_total(e, x) <= x.d + c do
      cpp_max_base(e, x)
    else
      floor = if e.credit_floor, do: round_div(e.cpp.base_rate * (x.d + x.dt), e.cpp.rate), else: 0
      min(cpp_max_base(e, x), max(annual, floor))
    end
  end

  # Whether EI for the year has reached its maximum with this pay.
  def ei_reached(e, x, ei, ie) do
    if x.moved, do: e.ei.max_insurable <= x.ieytd + ie, else: e.ei.max_premium <= x.d1 + ei
  end

  # The EI credit base by T4127.
  def ei_base_text(e, x, ei, ie, annual) do
    if ei_reached(e, x, ei, ie) do
      min(e.ei.max_premium, x.d1 + ei)
    else
      min(e.ei.max_premium, max(annual, if(e.credit_floor, do: x.d1, else: 0)))
    end
  end

  def cpp_credit_base(e, x) do
    c = c(e, x)
    cpp_base_text(e, x, c, round_div(e.cpp.base_rate * (x.p * c), e.cpp.rate))
  end

  def ei_credit_base(e, x) do
    ei = ei(e, x)
    ei_base_text(e, x, ei, x.i + x.adj_ie, x.p * ei)
  end

  # The lowest federal rate. Credits are at this rate.
  def fed_low(e), do: hd(e.fed.brackets).rate

  def k1(e, x), do: round_div(fed_low(e) * x.tc, 10_000)
  def k2(e, x), do: round_div(fed_low(e) * cpp_credit_base(e, x), 10_000) + round_div(fed_low(e) * ei_credit_base(e, x), 10_000)
  def k4(e, x), do: round_div(fed_low(e) * min(x.p * x.i, e.fed.cea), 10_000)

  # `T3 = (R × A) − K − K1 − K2 − K3 − K4`, never negative.
  def t3(e, x), do: max(0, Provinces.rate_tax(e.fed.brackets, a(e, x)) - k1(e, x) - k2(e, x) - x.extras.federal_credits - k4(e, x))

  # `T1 = T3 − LCF`, never negative.
  def t1(e, x), do: max(0, t3(e, x) - Extras.lcf(x.extras))

  def prov(e, x), do: e.provinces[x.province]
  def prov_low(e, x), do: hd(prov(e, x).brackets).rate

  def k1p(e, x), do: round_div(prov_low(e, x) * x.tcp, 10_000)
  def k2p(e, x), do: round_div(prov_low(e, x) * cpp_credit_base(e, x), 10_000) + round_div(prov_low(e, x) * ei_credit_base(e, x), 10_000)
  def k4p(e, x), do: Provinces.k4p(prov(e, x).rule, prov_low(e, x), x.p * x.i, e.fed.cea)
  def k5p(e, x), do: Provinces.k5p(prov(e, x).rule, k1p(e, x) + k2p(e, x))

  # `T4 = (V × A) − KP − K1P − K2P − K3P − K4P − K5P`, never negative.
  def t4(e, x) do
    max(0, Provinces.rate_tax(prov(e, x).brackets, a(e, x)) - k1p(e, x) - k2p(e, x) - x.extras.provincial_credits - k4p(e, x) - k5p(e, x))
  end

  def v1(e, x), do: Provinces.v1(prov(e, x).rule, t4(e, x))
  def v2(e, x), do: Provinces.v2(prov(e, x).rule, a(e, x))
  def s(e, x), do: Provinces.s(Provinces.with_dependants(prov(e, x).rule, x.extras.dependants), t4(e, x) + v1(e, x), a(e, x))

  # `T2 = T4 + V1 + V2 − S − LCP`, never negative.
  def t2(e, x), do: max(0, t4(e, x) + v1(e, x) + v2(e, x) - s(e, x) - Extras.lcp(x.extras, x.province))

  # Federal tax for the pay period: `T1 / P`.
  def fed_tax(e, x), do: round_div(t1(e, x), x.p)

  # Provincial tax for the pay period: `T2 / P`.
  def prov_tax(e, x), do: round_div(t2(e, x), x.p)

  # `NI`: net income for the year.
  def ni(e, x), do: a(e, x) + x.extras.northern_residents_deduction

  # `TC` by T4127's formula, as for an employee who has filed no TD1.
  def formula_tc(e, x), do: Provinces.bpaf(e.fed, ni(e, x))

  # `TCP` by T4127's formula.
  def formula_tcp(e, x), do: Provinces.claim_amount(prov(e, x), formula_tc(e, x), ni(e, x))
end
