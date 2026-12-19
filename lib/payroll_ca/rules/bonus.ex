defmodule PayrollCa.Rules.Bonus do
  @moduledoc false
  # A regular pay with a bonus or a retroactive increase (`TaxLean/Rules/Bonus.lean`).
  #
  # The tax on the bonus is the annual tax with the bonus less the annual tax without it. `y` has the fields of
  # `Bonus.Input`: `pay` (a `Deduction` input), `b`, `f3`, `b1`, `f4`, `f5bytd` and `last`.

  import PayrollCa.Arith
  alias PayrollCa.Rules.Annual
  alias PayrollCa.Rules.Deduction, as: D

  # CPP at the full rate on an amount, with no exemption.
  def cpp_on(e, amount), do: round_div(e.cpp.rate * amount, 10_000)

  # EI on an amount.
  def ei_on(e, amount), do: max(0, round_div(e.ei.rate * amount, 10_000))

  # The base-rate share of a CPP contribution.
  def base_share(e, c), do: round_div(e.cpp.base_rate * c, e.cpp.rate)

  # `C`: CPP for the period, on regular pay and bonus, with one exemption and one rounding.
  def c(e, y) do
    max(0, min(D.cpp_max_total(e, y.pay) - y.pay.d, D.cpp_regular(e, y.pay.i + y.pay.adj_pi + y.b - D.exemption_for(e, y.pay))))
  end

  # `C2`: CPP2 for the period, on regular pay and bonus.
  def c2(e, y) do
    max(0, min(D.cpp_max2(e, y.pay) - y.pay.d2, round_div(e.cpp.rate2 * (y.pay.piytd + (y.pay.i + y.pay.adj_gross) + y.b - D.w(e, y.pay)), 10_000)))
  end

  # `EI`: the premium for the period, on regular pay and bonus.
  def ei(e, y) do
    if y.pay.moved do
      D.ei_moved(e, y.pay.i + y.pay.adj_ie + y.b, y.pay.ieytd)
    else
      max(0, min(e.ei.max_premium - y.pay.d1, D.ei_regular(e, y.pay.i + y.pay.adj_ie + y.b)))
    end
  end

  # `F5`: the CPP additional contributions.
  def f5(e, y), do: round_div(D.add_rate(e) * c(e, y), e.cpp.rate) + c2(e, y)

  # `F5A`: the share of `F5` that belongs to the regular pay.
  def f5a(e, y), do: round_div(f5(e, y) * (y.pay.i + y.pay.adj_gross), y.pay.i + y.pay.adj_gross + y.b)

  # `F5B`: the share of `F5` that belongs to the bonus.
  def f5b(e, y), do: f5(e, y) - f5a(e, y)

  # `Areg`: annual taxable income from the regular pay alone.
  def a_reg(e, y), do: y.pay.p * (y.pay.i - y.pay.f - y.pay.f2 - f5a(e, y) - y.pay.u1) - PayrollCa.Rules.Extras.deductions(y.pay.extras)

  # CPP credit base for the tax on the regular pay.
  def reg_cpp_base(e, y), do: D.cpp_base_text(e, y.pay, c(e, y), base_share(e, y.pay.p * D.c(e, y.pay)))

  # EI credit base for the tax on the regular pay.
  def reg_ei_base(e, y), do: D.ei_base_text(e, y.pay, ei(e, y), y.pay.i + y.pay.adj_ie + y.b, y.pay.p * D.ei(e, y.pay))

  # Annual federal tax on the regular pay.
  def reg_t1(e, y), do: Annual.fed_tax(e, y.pay.tc, a_reg(e, y), reg_cpp_base(e, y), reg_ei_base(e, y), y.pay.p * y.pay.i, y.pay.extras)

  # Annual provincial tax on the regular pay.
  def reg_t2(e, y) do
    Annual.prov_tax(e, y.pay.province, y.pay.tcp, a_reg(e, y), reg_cpp_base(e, y), reg_ei_base(e, y), y.pay.p * y.pay.i, y.pay.extras)
  end

  # Base CPP contribution on a bonus, for the credit.
  def bonus_cpp_base(e, amount), do: base_share(e, cpp_on(e, amount))

  # The basic exemption in the bonus steps. The most recent pay had one, even if this pay has none.
  def step_exemption(e, y), do: if(y.last == 0, do: D.exemption_for(e, y.pay), else: D.cpp_exemption(e, y.pay.p))

  # CPP credit base in a bonus step. `extra` is the base contribution on the bonuses counted there.
  def step_cpp_base(e, y, extra) do
    D.cpp_base_text(e, y.pay, c(e, y), y.pay.p * base_share(e, max(0, cpp_on(e, y.pay.i + y.last + y.pay.adj_pi - step_exemption(e, y)))) + extra)
  end

  # EI credit base in a bonus step. `extra` is the premium on the bonuses counted there.
  def step_ei_base(e, y, extra) do
    D.ei_base_text(e, y.pay, ei(e, y), y.pay.i + y.pay.adj_ie + y.b, y.pay.p * ei_on(e, y.pay.i + y.last + y.pay.adj_ie) + extra)
  end

  # Step 2 income: annual taxable income without the bonus payable now.
  def a2(e, y), do: max(0, a_reg(e, y) + y.pay.p * y.last) + max(0, y.b1 - y.f4 - y.f5bytd)

  # Step 1 income: annual taxable income with the bonus payable now.
  def a1(e, y), do: a2(e, y) + max(0, y.b - y.f3 - f5b(e, y))

  defp income2(y), do: y.pay.p * (y.pay.i + y.last) + y.b1

  def step2_t1(e, y) do
    Annual.fed_tax(e, y.pay.tc, a2(e, y), step_cpp_base(e, y, bonus_cpp_base(e, y.b1)), step_ei_base(e, y, ei_on(e, y.b1)), income2(y), y.pay.extras)
  end

  def step1_t1(e, y) do
    Annual.fed_tax(
      e,
      y.pay.tc,
      a1(e, y),
      step_cpp_base(e, y, bonus_cpp_base(e, y.b1) + bonus_cpp_base(e, y.b)),
      step_ei_base(e, y, ei_on(e, y.b1) + ei_on(e, y.b)),
      income2(y) + y.b,
      y.pay.extras
    )
  end

  def step2_t2(e, y) do
    Annual.prov_tax(
      e,
      y.pay.province,
      y.pay.tcp,
      a2(e, y),
      step_cpp_base(e, y, bonus_cpp_base(e, y.b1)),
      step_ei_base(e, y, ei_on(e, y.b1)),
      income2(y),
      y.pay.extras
    )
  end

  def step1_t2(e, y) do
    Annual.prov_tax(
      e,
      y.pay.province,
      y.pay.tcp,
      a1(e, y),
      step_cpp_base(e, y, bonus_cpp_base(e, y.b1) + bonus_cpp_base(e, y.b)),
      step_ei_base(e, y, ei_on(e, y.b1) + ei_on(e, y.b)),
      income2(y) + y.b,
      y.pay.extras
    )
  end

  # Annual taxable income at or below this gets the flat rate: $5,000.
  def flat_limit, do: 500_000

  # Federal tax on the bonus, never negative.
  def fed_bonus(e, y) do
    if a1(e, y) <= flat_limit(), do: max(0, round_div(10 * (y.b - y.f3), 100)), else: max(0, step1_t1(e, y) - step2_t1(e, y))
  end

  # Provincial tax on the bonus, never negative.
  def prov_bonus(e, y) do
    if a1(e, y) <= flat_limit(), do: max(0, round_div(5 * (y.b - y.f3), 100)), else: max(0, step1_t2(e, y) - step2_t2(e, y))
  end

  # The tax on the regular pay and on the bonus.
  def deductions(e, y) do
    %{fed: round_div(reg_t1(e, y), y.pay.p), prov: round_div(reg_t2(e, y), y.pay.p), fed_b: fed_bonus(e, y), prov_b: prov_bonus(e, y)}
  end
end
