defmodule PayrollCa.Rules.Annual do
  @moduledoc false
  # Annual tax from annual amounts (`TaxLean/Rules/Annual.lean`).
  #
  # `a` is annual taxable income, `cb` and `eb` the CPP and EI credit bases, `inc` the employment income for the
  # Canada employment amount, and `x` the `PayrollCa.Request.Extras`.

  import PayrollCa.Arith
  alias PayrollCa.Rules.{Extras, Provinces}

  # `T1`: annual federal tax.
  def fed_tax(e, tc, a, cb, eb, inc, x) do
    low = hd(e.fed.brackets).rate

    t3 =
      Provinces.rate_tax(e.fed.brackets, a) -
        round_div(low * tc, 10_000) -
        (round_div(low * cb, 10_000) + round_div(low * eb, 10_000)) -
        x.federal_credits -
        round_div(low * min(inc, e.fed.cea), 10_000)

    max(0, max(0, t3) - Extras.lcf(x))
  end

  # `K1P`: the credit for the provincial claim amount.
  def k1p(e, province, tcp), do: round_div(hd(e.provinces[province].brackets).rate * tcp, 10_000)

  # `K2P`: the provincial credit for CPP and EI.
  def k2p(e, province, cb, eb) do
    low = hd(e.provinces[province].brackets).rate
    round_div(low * cb, 10_000) + round_div(low * eb, 10_000)
  end

  # `T4`: basic provincial tax.
  def t4(e, province, tcp, a, cb, eb, inc, x) do
    v = e.provinces[province]
    credits = k1p(e, province, tcp) + k2p(e, province, cb, eb)

    max(
      0,
      Provinces.rate_tax(v.brackets, a) - credits - x.provincial_credits -
        Provinces.k4p(v.rule, hd(v.brackets).rate, inc, e.fed.cea) -
        Provinces.k5p(v.rule, credits)
    )
  end

  # `T2`: annual provincial tax.
  def prov_tax(e, province, tcp, a, cb, eb, inc, x) do
    rule = e.provinces[province].rule
    t4 = t4(e, province, tcp, a, cb, eb, inc, x)
    v1 = Provinces.v1(rule, t4)
    max(0, t4 + v1 + Provinces.v2(rule, a) - Provinces.s(Provinces.with_dependants(rule, x.dependants), t4 + v1, a) - Extras.lcp(x, province))
  end
end
