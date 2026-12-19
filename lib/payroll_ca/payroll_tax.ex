defmodule PayrollCa.PayrollTax do
  @moduledoc """
  Yearly payroll taxes.

  Ontario, British Columbia, Manitoba and Newfoundland and Labrador tax an employer's payroll for the calendar
  year. One `PayrollCa.PayrollTax.Employer` is one employer and one year in one of those provinces.

      iex> {:ok, tax} = PayrollCa.PayrollTax.Employer.new(2027, :on, 150_000_000, charity: true) |> PayrollCa.PayrollTax.calculate()
      iex> {tax.exemption, tax.taxable, tax.rate, tax.tax}
      {100_000_000, 50_000_000, 1_950, 975_000}

  Money is in cents. A rate is in thousandths of a percent, so 1950 is 1.95%.

    * **Ontario**, Employer Health Tax. The rate depends on the payroll before the exemption. The exemption is
      lost if the payroll is more than $5,000,000, except by a registered charity.
    * **British Columbia**, Employer Health Tax, and **Manitoba**, Health and Post Secondary Education Tax Levy.
      Both have a band above the exemption with a higher rate, up to a payroll from which the ordinary rate is on
      everything. Manitoba counts associated employers as one employer, so give their payroll together.
    * **Newfoundland and Labrador**, Health and Post Secondary Education Tax.

  Quebec's health services fund is worked out with each pay. The other provinces have no such tax, and a request
  for one is refused with the code `:no_payroll_tax`.

  The Northwest Territories and Nunavut tax employees, at 2% of their remuneration. One
  `PayrollCa.PayrollTax.TerritorialYear` is one employee's year with one employer.

      iex> {:ok, t} = PayrollCa.PayrollTax.TerritorialYear.new(9_000_000, days: [worked: 60, employed: 240]) |> PayrollCa.PayrollTax.calculate()
      iex> {t.taxable, t.tax}
      {2_250_000, 45_000}

  None of the Acts says how to round. A part-year exemption and a share of remuneration are rounded to the cent,
  and then the tax.

  ## Refusals

  `calculate/1` gives `{:error, %PayrollCa.Error{}}` with one of these codes:

    * `:negative`: an amount is negative. `field` is `:payroll`, `:"group.payroll"`, `:"group.exemption_share"` or
      `:remuneration`.
    * `:payroll_tax_year`: no payroll tax amounts on file for the `year`.
    * `:no_payroll_tax`: the province has no yearly payroll tax on employers.
    * `:payroll_tax_days`: `days_in_province` is not from 1 to the days in the year.
    * `:group_payroll`: the payroll of the group is less than `payroll`.
    * `:exemption_share`: the share of the group's exemption is more than the exemption.
    * `:charity_in_group`: a charity with a `group`. A charity is not counted with associated employers.
    * `:group_days`: `group_days` without a `group`, not from 1 to the days in the year, or less than
      `days_in_province`.
    * `:ineligible_outside_ontario`: `exemption_eligible` is false outside Ontario.
    * `:payroll_tax_charity`: `charity` outside Ontario and British Columbia.
    * `:manitoba_group`: a `group` in Manitoba. Give the payroll of the associated employers together.
    * `:newfoundland_days`: `days_in_province` or `group_days` in Newfoundland and Labrador, where the Act does not
      divide the exemption by days.
    * `:territory_days`: `days` of a territorial year has `employed` under 1, or `worked` not from 0 to `employed`.
    * `:outside_needs_days`: `outside` of a territorial year is true, and `days` is not given.

  A value of the wrong type, such as a fraction for an amount, raises `ArgumentError`.
  """

  alias PayrollCa.Error
  alias PayrollCa.PayrollTax.{Employer, Group, Tax, TerritorialTax, TerritorialYear, TerritoryDays}
  alias PayrollCa.Rules

  @doc """
  The tax of one employer for one year, or the territorial payroll tax of one employee's year.

      iex> PayrollCa.PayrollTax.Employer.new(2026, :bc, 250_000_000, charity: true) |> PayrollCa.PayrollTax.calculate()
      {:ok, %PayrollCa.PayrollTax.Tax{exemption: 150_000_000, taxable: 100_000_000, rate: 2_925, tax: 2_925_000}}

      iex> {:error, error} = PayrollCa.PayrollTax.Employer.new(2027, :ab, 150_000_000) |> PayrollCa.PayrollTax.calculate()
      iex> error.code
      :no_payroll_tax
  """
  @spec calculate(Employer.t()) :: {:ok, Tax.t()} | {:error, Error.t()}
  @spec calculate(TerritorialYear.t()) :: {:ok, TerritorialTax.t()} | {:error, Error.t()}
  def calculate(%Employer{} = e) do
    group = Group.cast(e.group)
    integer!(e.year, :year)
    integer!(e.payroll, :payroll)
    boolean!(e.charity, :charity)
    boolean!(e.exemption_eligible, :exemption_eligible)
    optional_integer!(e.days_in_province, :days_in_province)
    optional_integer!(e.group_days, :group_days)
    if not is_atom(e.province) or e.province == nil, do: raise(ArgumentError, "province must be an atom such as :on, got: #{inspect(e.province)}")

    if group != nil and group.payroll < 0 do
      {:error, Error.negative(:"group.payroll")}
    else
      request = %{
        year: e.year,
        province: e.province,
        payroll: e.payroll,
        charity: e.charity,
        eligible: e.exemption_eligible,
        group: group && {group.payroll, group.exemption_share},
        days: e.days_in_province,
        group_days: e.group_days
      }

      with {:ok, x} <- Rules.PayrollTax.calculate(request) do
        {:ok, %Tax{exemption: x.exemption, taxable: x.taxable, rate: x.rate, tax: x.tax}}
      end
    end
  end

  def calculate(%TerritorialYear{} = y) do
    days = TerritoryDays.cast(y.days)
    integer!(y.remuneration, :remuneration)
    if y.outside != nil, do: boolean!(y.outside, :outside)

    cond do
      y.remuneration < 0 ->
        {:error, Error.negative(:remuneration)}

      days == nil and y.outside == true ->
        {:error, Error.new(:outside_needs_days, "outside needs days")}

      days == nil ->
        territorial(y.remuneration, 1, 1, false)

      days.employed < 1 or days.worked < 0 or days.employed < days.worked ->
        {:error, Error.new(:territory_days, "employed must be at least 1, and worked from 0 to employed")}

      true ->
        outside = if y.outside == nil, do: 2 * days.worked < days.employed, else: y.outside
        territorial(y.remuneration, days.worked, days.employed, outside)
    end
  end

  @doc """
  The same as `calculate/1`, but it gives the result alone and raises the `PayrollCa.Error` of a refusal.

      iex> PayrollCa.PayrollTax.calculate!(PayrollCa.PayrollTax.Employer.new(2027, :on, 130_000_000)).tax
      585_000
  """
  @spec calculate!(Employer.t()) :: Tax.t()
  @spec calculate!(TerritorialYear.t()) :: TerritorialTax.t()
  def calculate!(request) do
    case calculate(request) do
      {:ok, result} -> result
      {:error, error} -> raise error
    end
  end

  defp territorial(remuneration, days, employed, outside) do
    o = Rules.TerritorialYear.year(%{remuneration: remuneration, days: days, employed: employed, outside: outside})
    {:ok, %TerritorialTax{taxable: o.share, tax: o.tax}}
  end

  defp integer!(v, _name) when is_integer(v), do: :ok
  defp integer!(v, name), do: raise(ArgumentError, "#{name} must be an integer, got: #{inspect(v)}")

  defp optional_integer!(nil, _name), do: :ok
  defp optional_integer!(v, name), do: integer!(v, name)

  defp boolean!(v, _name) when is_boolean(v), do: :ok
  defp boolean!(v, name), do: raise(ArgumentError, "#{name} must be true or false, got: #{inspect(v)}")
end
