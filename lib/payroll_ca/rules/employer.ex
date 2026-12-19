defmodule PayrollCa.Rules.Employer do
  @moduledoc false
  # The employer's share (`TaxLean/Rules/Employer.lean`), workers' compensation (`WorkersComp.lean`) and the
  # territorial payroll tax for one pay (`Territorial.lean`).

  import PayrollCa.Arith

  @amounts PayrollCa.Data.Amounts.all()

  # The usual employer multiple for EI: 1.4, in parts per 10,000.
  def ei_multiple, do: 14_000

  # The years that have the health services fund's exemption.
  def relief_years, do: [2026, 2027]

  # The employer's EI premium. `multiple` is in parts per 10,000.
  def ei(multiple, ei), do: round_div(multiple * ei, 10_000)

  # `Ap1`: the employer's QPIP premium. `ytd` is the employer's premiums so far this year.
  def qpip(e, eligible, ytd) do
    max(0, min(e.quebec.qpip_employer_max - ytd, round_div(e.quebec.qpip_employer_rate_per100000 * eligible, 100_000)))
  end

  # The employer's premiums so far, when only the employee's are known.
  def qpip_ytd(e, employee_ytd) do
    min(e.quebec.qpip_employer_max, round_div(e.quebec.qpip_employer_rate_per100000 * employee_ytd, e.quebec.qpip_rate_per100000))
  end

  # `W`: the contribution rate in hundredths of a percent, from the employer's total payroll.
  def hsf_rate(e, sector, payroll) do
    h = e.quebec.hsf
    p = max(100_000_000, min(h.upper, payroll))

    case sector do
      :general -> round_div(h.base * 100_000_000 + h.slope * p, 10_000_000_000)
      :primary -> round_div(h.primary_base * 100_000_000 + h.primary_slope * p, 10_000_000_000)
      :public -> h.public_rate
    end
  end

  # The contribution on the pay for a period, with the exemption.
  def hsf_after(:none, e, sector, payroll, pay), do: round_div(hsf_rate(e, sector, payroll) * pay, 10_000)
  def hsf_after(:half, e, sector, payroll, pay), do: round_div(hsf_rate(e, sector, payroll) * pay, 20_000)
  def hsf_after(:full, _e, _sector, _payroll, _pay), do: 0

  # The maximum assessable earnings for workers' compensation in a place, or nil if none is on file.
  def wcb_maximum(year, place) do
    case Enum.find(@amounts.workers_comp, &(&1.year == year)) do
      nil -> nil
      row -> Map.get(row, place)
    end
  end

  # The part of this pay that a premium is on. `ytd` is the assessable earnings before it.
  def wcb_assessable(top, pay, ytd), do: max(0, min(pay, top - ytd))

  # The premium. `rate` is in thousandths of a percent.
  def wcb_premium(rate, assessable), do: round_div(rate * assessable, 100_000)

  # The payroll tax of the Northwest Territories and Nunavut on one pay.
  def territorial_tax(pay), do: round_div(@amounts.territorial_rate * pay, 10_000)
end
