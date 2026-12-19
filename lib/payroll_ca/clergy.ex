defmodule PayrollCa.Clergy do
  @moduledoc """
  The clergy residence deduction.

  A member of the clergy or of a religious order, or a regular minister, can deduct the cost of a home. This is
  Part C of form T1223, for one employee and one year.

      iex> # Income of $53,000.00 in 12 months, and a home that costs $18,000.00 with utilities.
      iex> {:ok, d} = PayrollCa.Clergy.Residence.new(5_300_000, 12, home_cost: 1_800_000) |> PayrollCa.Clergy.calculate()
      iex> {d.deduction, d.taxable}
      {1_766_667, 3_533_333}

    * If the employer provides the home, the deduction is the benefit, which is code 30 of the T4.
    * If the employee owns or rents it, it is the rent or the fair rental value, with utilities. The most is a
      third of the income, or $1,000 for each month up to 10 if that is more.

  It is never more than the income. Take it off the income that tax and CPP are on, and not off EI insurable
  earnings. The form doesn't say how to round, so the third of the income is rounded to the cent.

  Money is in cents.

  ## Refusals

  `calculate/1` gives `{:error, %PayrollCa.Error{}}` with one of these codes:

    * `:negative`: an amount is negative. `field` is the name of the field, such as `:home_cost`.
    * `:residence_months`: `months` is over 12.
    * `:provided_benefit`: `provided_benefit` is more than `income`, which it is part of.

  A value of the wrong type, such as a fraction for an amount, raises `ArgumentError`.
  """

  alias PayrollCa.Clergy.{Deduction, Residence}
  alias PayrollCa.Error
  alias PayrollCa.Rules

  @amounts [:income, :months, :home_cost, :other_claims, :provided_benefit]

  @doc """
  The deduction for one employee's year.

      iex> # Pay of $35,000.00, with housing of $18,000.00 and utilities of $1,500.00 that the employer provides.
      iex> {:ok, d} = PayrollCa.Clergy.Residence.new(5_450_000, 12, provided_benefit: 1_950_000) |> PayrollCa.Clergy.calculate()
      iex> {d.deduction, d.taxable}
      {1_950_000, 3_500_000}

      iex> {:error, error} = PayrollCa.Clergy.Residence.new(5_300_000, 13) |> PayrollCa.Clergy.calculate()
      iex> error.code
      :residence_months
  """
  @spec calculate(Residence.t()) :: {:ok, Deduction.t()} | {:error, Error.t()}
  def calculate(%Residence{} = r) do
    Enum.each(@amounts, fn name ->
      v = Map.fetch!(r, name)
      if not is_integer(v), do: raise(ArgumentError, "#{name} must be an integer, got: #{inspect(v)}")
    end)

    negative = Enum.find(@amounts, &(Map.fetch!(r, &1) < 0))

    cond do
      negative != nil ->
        {:error, Error.negative(negative)}

      12 < r.months ->
        {:error, Error.new(:residence_months, "months must be from 0 to 12")}

      r.income < r.provided_benefit ->
        {:error, Error.new(:provided_benefit, "provided_benefit is part of income, and must not be more")}

      true ->
        o = Rules.Clergy.calculate(%{income: r.income, months: r.months, cost: r.home_cost, claimed: r.other_claims, provided: r.provided_benefit})

        {:ok,
         %Deduction{
           third_of_income: o.line2,
           monthly_allowance: o.line4,
           deduction_limit: o.line5,
           net_cost: o.line8,
           own_home_deduction: o.line10,
           deduction: o.deduction,
           taxable: o.taxable
         }}
    end
  end

  @doc """
  The same as `calculate/1`, but it gives the result alone and raises the `PayrollCa.Error` of a refusal.

      iex> PayrollCa.Clergy.calculate!(PayrollCa.Clergy.Residence.new(3_500_000, 12, home_cost: 1_000_000)).taxable
      2_500_000
  """
  @spec calculate!(Residence.t()) :: Deduction.t()
  def calculate!(%Residence{} = residence) do
    case calculate(residence) do
      {:ok, deduction} -> deduction
      {:error, error} -> raise error
    end
  end
end
