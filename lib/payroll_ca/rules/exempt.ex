defmodule PayrollCa.Rules.Exempt do
  @moduledoc false
  # An employee who is exempt from a plan (`TaxLean/Rules/Exempt.lean`). Each is the same calculation with some
  # annual amounts at zero, so it is a change to the edition.

  # No CPP or QPP.
  def no_cpp(e) do
    %{e | cpp: %{e.cpp | max_total: 0, max_base: 0, max2: 0}, quebec: %{e.quebec | qpp_max_total: 0, qpp_max_base: 0}}
  end

  # No EI.
  def no_ei(e), do: %{e | ei: %{e.ei | max_premium: 0, max_insurable: 0}, quebec: %{e.quebec | ei_max_premium: 0}}

  # No QPIP, for the employee or the employer.
  def no_qpip(e), do: %{e | quebec: %{e.quebec | qpip_max_premium: 0, qpip_employer_max: 0}}

  # Pension income: no contributions, no Canada employment amount and no deduction for workers.
  def pension(e) do
    z = e |> no_cpp() |> no_ei() |> no_qpip()
    %{z | fed: %{z.fed | cea: 0}, quebec: %{z.quebec | workers_max: 0}}
  end
end
