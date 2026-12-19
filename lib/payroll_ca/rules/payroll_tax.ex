defmodule PayrollCa.Rules.PayrollTax do
  @moduledoc false
  # Yearly payroll taxes on employers: `TaxLean/PayrollTax.lean`.
  #
  # None of the Acts says how to round. A part-year exemption is rounded to the cent, and then the tax.
  # Rates are in thousandths of a percent: 1950 is 1.95%.
  #
  # A `Notch` is `%{exemption, top, notch_rate, rate}`: a higher rate on what is above the exemption, up to `top`,
  # and `rate` on everything from there. `Ontario` is `%{exemption, limit, tiers, rate}`, where `limit` is the
  # largest payroll that has the exemption and `tiers` the largest payroll for each lower rate, with the rate.
  # `Flat` is `%{exemption, rate}`.

  import PayrollCa.Arith, only: [round_div: 2]

  alias PayrollCa.Error

  # One year's amounts: `on`, `bc`, `bccharity` (charities and non-profit employers, for each qualifying
  # location), `mb` and `nl`.
  @years Map.new(PayrollCa.Data.Amounts.all().payroll_taxes, &{&1.year, &1})

  @type result :: %{exemption: integer, taxable: integer, rate: integer, tax: integer}

  @spec years() :: %{integer => map}
  def years, do: @years

  @spec result(integer, integer, integer) :: result
  def result(exemption, taxable, rate) do
    %{exemption: exemption, taxable: taxable, rate: rate, tax: round_div(rate * taxable, 100_000)}
  end

  # `total` is the payroll of all the associated employers, and `share` this employer's part of the exemption.
  # For one employer alone they are its payroll and the whole exemption.
  @spec notch_calc(map, integer, integer, integer) :: result
  def notch_calc(x, total, share, payroll) do
    cond do
      total <= x.exemption ->
        result(payroll, 0, 0)

      total <= x.top ->
        ex = min(payroll, min(share, x.exemption))
        result(ex, payroll - ex, x.notch_rate)

      true ->
        result(0, payroll, x.rate)
    end
  end

  @spec notch_alone(map, integer) :: result
  def notch_alone(x, payroll), do: notch_calc(x, payroll, x.exemption, payroll)

  @spec tier(integer, integer, [map]) :: integer
  def tier(top, _payroll, []), do: top
  def tier(top, payroll, [%{up_to: up_to, rate: rate} | rest]), do: if(payroll <= up_to, do: rate, else: tier(top, payroll, rest))

  # `keeps` is a registered charity, which has the exemption on any payroll.
  @spec ontario_calc(map, boolean, integer, integer, integer) :: result
  def ontario_calc(x, keeps, total, share, payroll) do
    ex = if keeps or total <= x.limit, do: min(payroll, min(share, x.exemption)), else: 0
    result(ex, payroll - ex, tier(x.rate, payroll, x.tiers))
  end

  @spec ontario_alone(map, integer) :: result
  def ontario_alone(x, payroll), do: ontario_calc(x, false, payroll, x.exemption, payroll)

  @spec flat_calc(map, integer, integer) :: result
  def flat_calc(x, share, payroll) do
    ex = min(payroll, min(share, x.exemption))
    result(ex, payroll - ex, x.rate)
  end

  @spec days_in_year(integer) :: 365 | 366
  def days_in_year(y), do: if(rem(y, 4) == 0 and (rem(y, 100) != 0 or rem(y, 400) == 0), do: 366, else: 365)

  @spec notch_prorate(map, integer, integer) :: map
  def notch_prorate(x, days, base) do
    %{x | exemption: round_div(x.exemption * days, base), top: round_div(x.top * days, base)}
  end

  @spec ontario_prorate(map, integer, integer) :: map
  def ontario_prorate(x, days, base) do
    %{x | exemption: round_div(x.exemption * days, base), limit: round_div(x.limit * days, base)}
  end

  defp refuse(true, why), do: {:error, why}
  defp refuse(false, _why), do: :ok

  defp error(:payroll_tax_year), do: Error.new(:payroll_tax_year, "no payroll tax amounts on file for that year")
  defp error(:no_payroll_tax), do: Error.new(:no_payroll_tax, "no payroll tax on employers in that province")
  defp error(:payroll_tax_days), do: Error.new(:payroll_tax_days, "days_in_province must be from 1 to the days in the year")
  defp error(:group_payroll), do: Error.new(:group_payroll, "group.payroll must not be less than payroll")
  defp error(:exemption_share), do: Error.new(:exemption_share, "group.exemption_share must not be more than the exemption")
  defp error(:charity_in_group), do: Error.new(:charity_in_group, "a charity is not counted with associated employers")
  defp error(:group_days), do: Error.new(:group_days, "group_days is for associated employers, from days_in_province to the days in the year")
  defp error(:ineligible_outside_ontario), do: Error.new(:ineligible_outside_ontario, "exemption_eligible is for Ontario only")
  defp error(:payroll_tax_charity), do: Error.new(:payroll_tax_charity, "charity is for Ontario and British Columbia only")
  defp error(:manitoba_group), do: Error.new(:manitoba_group, "Manitoba counts associated employers as one: give their payroll together")
  defp error(:newfoundland_days), do: Error.new(:newfoundland_days, "the Act does not divide Newfoundland and Labrador's exemption by days")

  # One employer and one calendar year. `r` is the `Request` of the Lean source:
  #
  #   * `year`, `province` (a lowercase atom) and `payroll`, the total remuneration in the province for the year.
  #   * `charity`: a registered charity in Ontario; a charity or non-profit employer in British Columbia.
  #   * `eligible`: false for an employer that Ontario gives no exemption, such as a public body.
  #   * `group`: `nil`, or `{total, share}`, the payroll of all the associated employers with this one, and this
  #     employer's share of the exemption: 0 if they filed no agreement.
  #   * `days`: days in the year with a permanent establishment in the province (in Ontario, while eligible), if
  #     not all.
  #   * `group_days`: with `group`, the group's days, if not all.
  @spec calculate(map) :: {:ok, result} | {:error, Error.t()}
  def calculate(r) do
    case Map.fetch(@years, r.year) do
      {:ok, a} -> calculate(r, a, days_in_year(r.year))
      :error -> {:error, error(:payroll_tax_year)}
    end
  end

  defp calculate(r, a, full) do
    with :ok <- refuse(r.payroll < 0, Error.negative(:payroll)),
         :ok <- refuse(r.days != nil and (r.days < 1 or full < r.days), error(:payroll_tax_days)),
         :ok <- check_group(r),
         :ok <- check_group_days(r, full),
         :ok <- refuse(not r.eligible and r.province != :on, error(:ineligible_outside_ontario)),
         :ok <- refuse(r.charity and r.province != :on and r.province != :bc, error(:payroll_tax_charity)) do
      # The whole year is the same as no days. British Columbia divides by 365 in every year.
      part = below(r.days, full)
      # For a group, the limits are for the group's days, and the share is within the exemption for the
      # employer's own days.
      together = if r.group, do: below(r.group_days, full), else: part
      total = if r.group, do: elem(r.group, 0), else: r.payroll
      province(r.province, r, a, full, part, together, total)
    end
  end

  defp check_group(%{group: nil}), do: :ok

  defp check_group(%{group: {total, share}} = r) do
    with :ok <- refuse(total < r.payroll, error(:group_payroll)),
         :ok <- refuse(share < 0, Error.negative(:"group.exemption_share")) do
      refuse(r.charity, error(:charity_in_group))
    end
  end

  defp check_group_days(%{group_days: nil}, _full), do: :ok

  defp check_group_days(%{group_days: d} = r, full) do
    refuse(r.group == nil or d < 1 or full < d or (r.days || full) > d, error(:group_days))
  end

  defp below(nil, _full), do: nil
  defp below(d, full), do: if(d < full, do: d, else: nil)

  defp share_of(nil, whole), do: whole
  defp share_of({_total, share}, _whole), do: share

  defp province(:on, r, a, full, part, together, total) do
    x = if together, do: ontario_prorate(a.on, together, full), else: a.on
    own = if(part, do: ontario_prorate(a.on, part, full), else: a.on).exemption
    share = if r.eligible, do: share_of(r.group, x.exemption), else: 0

    with :ok <- refuse(x.exemption < share, error(:exemption_share)) do
      {:ok, ontario_calc(x, r.charity, total, min(share, own), r.payroll)}
    end
  end

  defp province(:bc, r, a, _full, part, together, total) do
    x = if r.charity, do: a.bccharity, else: a.bc
    own = if(part, do: notch_prorate(x, part, 365), else: x).exemption
    x = if together, do: notch_prorate(x, together, 365), else: x
    share = share_of(r.group, x.exemption)

    with :ok <- refuse(x.exemption < share, error(:exemption_share)) do
      {:ok, notch_calc(x, total, min(share, own), r.payroll)}
    end
  end

  defp province(:mb, r, a, full, part, _together, _total) do
    with :ok <- refuse(r.group != nil, error(:manitoba_group)) do
      x = if part, do: notch_prorate(a.mb, part, full), else: a.mb
      {:ok, notch_alone(x, r.payroll)}
    end
  end

  defp province(:nl, r, a, _full, _part, _together, _total) do
    share = share_of(r.group, a.nl.exemption)

    with :ok <- refuse(r.days != nil or r.group_days != nil, error(:newfoundland_days)),
         :ok <- refuse(a.nl.exemption < share, error(:exemption_share)) do
      {:ok, flat_calc(a.nl, share, r.payroll)}
    end
  end

  defp province(_other, _r, _a, _full, _part, _together, _total), do: {:error, error(:no_payroll_tax)}
end
