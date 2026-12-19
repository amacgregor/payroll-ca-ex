defmodule PayrollCa.Rules.Extras do
  @moduledoc false
  # Annual deductions and credits that most employees do not have (`TaxLean/Rules/Extras.lean`).
  # `x` is a `PayrollCa.Request.Extras`.

  import PayrollCa.Arith

  # `LCF` for the year: 15% of the cost, up to $750.
  def lcf(x), do: min(75_000, round_div(15 * x.federal_fund_shares, 100))

  # `LCP` for the year. Four provinces have the credit.
  def lcp(x, :mb), do: min(180_000, round_div(15 * x.provincial_fund_shares, 100))
  def lcp(x, :nb), do: min(200_000, round_div(20 * x.provincial_fund_shares, 100))
  def lcp(x, :ns), do: min(200_000, round_div(20 * x.provincial_fund_shares, 100))
  def lcp(x, :sk), do: min(87_500, round_div(175 * x.provincial_fund_shares, 1000))
  def lcp(_x, _province), do: 0

  # Annual deductions from income: `HD + F1`.
  def deductions(x), do: x.northern_residents_deduction + x.other_deductions
end
