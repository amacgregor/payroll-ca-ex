defmodule PayrollCa.Rules.Provinces do
  @moduledoc false
  # What each province adds to the shared formula (`TaxLean/Rules/Provinces.lean`, `Brackets.lean` and
  # `Claims.lean`). A rule is the `rule` map of a province's amounts, and its `kind` says which province's.

  import PayrollCa.Arith

  # `R × A − K` with `R × A` rounded to the cent. A bracket includes its upper threshold.
  def rate_tax([b | rest], a), do: rate_tax_from(b, rest, a)

  defp rate_tax_from(b, [], a), do: round_div(b.rate * a, 10_000) - b.k

  defp rate_tax_from(b, [next | rest], a) do
    if a <= next.threshold, do: round_div(b.rate * a, 10_000) - b.k, else: rate_tax_from(next, rest, a)
  end

  # The Ontario Health Premium on annual taxable income `A`.
  def health_premium(a) do
    cond do
      a <= 2_000_000 -> 0
      a <= 3_600_000 -> min(30_000, round_div(6 * (a - 2_000_000), 100))
      a <= 4_800_000 -> min(45_000, 30_000 + round_div(6 * (a - 3_600_000), 100))
      a <= 7_200_000 -> min(60_000, 45_000 + round_div(25 * (a - 4_800_000), 100))
      a <= 20_000_000 -> min(75_000, 60_000 + round_div(25 * (a - 7_200_000), 100))
      true -> min(90_000, 75_000 + round_div(25 * (a - 20_000_000), 100))
    end
  end

  # `V1`, the surtax on `T4`. The two parts are each rounded before they are added.
  def v1(%{kind: :ontario, surtax1: s1, surtax2: s2}, t4) do
    cond do
      t4 <= s1 -> 0
      t4 <= s2 -> round_div(20 * (t4 - s1), 100)
      true -> round_div(20 * (t4 - s1), 100) + round_div(36 * (t4 - s2), 100)
    end
  end

  def v1(_rule, _t4), do: 0

  # `V2`, a premium on annual taxable income `A`.
  def v2(%{kind: :ontario}, a), do: health_premium(a)
  def v2(_rule, _a), do: 0

  # `S`, the provincial tax reduction. `t` is `T4 + V1`.
  def s(%{kind: :ontario, reduction_base: s2}, t, _a), do: max(0, min(t, 2 * s2 - t))

  def s(%{kind: :bc, reduction_base: s2, reduction_start: lo, reduction_end: hi, reduction_rate: rate}, t, a) do
    cond do
      a <= lo -> min(t, s2)
      a <= hi -> max(0, min(t, s2 - round_div(rate * (a - lo), 10_000)))
      true -> 0
    end
  end

  def s(_rule, _t, _a), do: 0

  # The rule for an employee with `n` dependants: Ontario's reduction base becomes `S2 + Y`.
  def with_dependants(%{kind: :ontario, reduction_base: rb, dependant: d} = rule, n), do: %{rule | reduction_base: rb + n * d}
  def with_dependants(rule, _n), do: rule

  # `K4P`: Yukon's Canada employment credit.
  def k4p(%{kind: :yukon}, low, income, cea), do: round_div(low * min(income, cea), 10_000)
  def k4p(_rule, _low, _income, _cea), do: 0

  # `K5P`: Alberta's supplemental credit. `credits` is `K1P + K2P`.
  def k5p(%{kind: :alberta, credit_floor: floor, credit_rate_num: num, credit_rate_den: den}, credits) do
    max(0, round_div(num * (credits - floor), den))
  end

  def k5p(_rule, _credits), do: 0

  # An amount that is `top` up to `start`, `floor` from `stop`, and falls in a straight line between.
  def slide_amount(top, floor, start, stop, ni) do
    cond do
      ni <= start -> top
      ni < stop -> round_div(top * (stop - start) - (top - floor) * (ni - start), stop - start)
      true -> floor
    end
  end

  # `BPAF` at net income `ni`. `f` is the federal amounts.
  def bpaf(f, ni), do: slide_amount(f.bpa_max, f.bpa_min, f.bpa_start, f.bpa_end, ni)

  # The province's basic personal amount at net income `ni`, given the federal `BPAF` there.
  def claim_amount(%{claim: %{kind: :fixed}} = p, _bpaf, _ni), do: p.basic_amount
  def claim_amount(%{claim: %{kind: :federal}}, bpaf, _ni), do: bpaf

  def claim_amount(%{claim: %{kind: :slide, floor: floor, start: start, stop: stop}} = p, _bpaf, ni),
    do: slide_amount(p.basic_amount, floor, start, stop, ni)
end
