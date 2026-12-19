defmodule PayrollCa.Summary do
  @moduledoc """
  The T4 Summary and the RL-1 summary.

  An employer files a summary with its slips. The summary has the totals of the slips, the employer's own
  contributions, and what is still to pay after the remittances of the year.

      iex> # The totals of the T4 slips of one payroll account, and what was sent to the CRA for the year.
      iex> {:ok, s} = PayrollCa.Summary.T4Summary.new(2027, cpp: 100_000, ei: 50_000, income_tax: 900_000, paid: 1_200_000) |> PayrollCa.Summary.calculate()
      iex> {s.employer_cpp, s.employer_ei, s.total_due, s.balance, s.overpayment}
      {100_000, 70_000, 1_220_000, 20_000, nil}

  The RL-1 summary also has the employer's contributions to Quebec's health services fund, the contribution
  related to labour standards, and the contribution to the workforce skills development fund.

  The RL-1 summary covers 2024 to 2026. Revenu Québec has not published the guide for 2027, so a summary for 2027
  is refused with the code `:rl1_summary_year`.

      iex> # $2,500,000.00 in box A of the slips, which is also the total payroll, and $60,000.00 of QPP.
      iex> {:ok, q} =
      ...>   PayrollCa.Summary.Rl1Summary.new(2026, 250_000_000, 250_000_000, qpp: 6_000_000, qpp_paid: 12_000_000, labour_standards_pay: 240_000_000, training_spent: 2_000_000)
      ...>   |> PayrollCa.Summary.calculate()
      iex> {q.employer_qpp, q.health_fund_rate, q.health_fund, q.labour_standards, q.skills_fund, q.balance}
      {6_000_000, 223, 5_575_000, 144_000, 500_000, 6_219_000}

  Money is in cents. The rate of the health services fund is in hundredths of a percent: 223 is 2.23%.

  ## Refusals

  `calculate/1` gives `{:error, %PayrollCa.Error{}}` with one of these codes:

    * `:negative`: an amount is negative. `field` is the name of the field, such as `:income_tax`.
    * `:no_edition`: no edition on file for the calendar year.
    * `:pension_adjustment`: `pension_adjustment` of a T4 Summary is not in whole dollars.
    * `:rl1_summary_year`: the year of an RL-1 summary is not from 2024 to 2026.
    * `:labour_standards_pay`: `labour_standards_pay` is missing. It is 0 for an employer that owes no
      contribution.
    * `:labour_standards_type`: `labour_standards_type` is not from 1 to 4, or the year is not 2024.
    * `:health_fund_relief`: `health_fund_relief` in a year that has no exemption.
    * `:investment_project`: `investment_project_pay` is more than the pay that the health services fund is on,
      or is with `health_fund_relief`.

  A value of the wrong type, such as a fraction for an amount or a sector that does not exist, raises
  `ArgumentError`.
  """

  alias PayrollCa.Error
  alias PayrollCa.Rules
  alias PayrollCa.Summary.{Rl1Summary, Rl1SummaryResult, T4Summary, T4SummaryResult}

  @t4_amounts [:employment_income, :cpp, :cpp2, :ei, :pension_contributions, :income_tax, :pension_adjustment, :ei_multiple, :paid]

  # The amounts of an RL-1 summary, and whether each can be `nil`.
  @rl1_amounts [
    employment_income: false,
    qpp: false,
    qpp2: false,
    qpip: false,
    qpip_insurable_earnings: false,
    income_tax: false,
    rl25_income_tax: false,
    other_income_tax: false,
    qpp_paid: false,
    qpip_paid: false,
    income_tax_paid: false,
    health_fund_paid: false,
    labour_standards_paid: false,
    total_payroll: false,
    health_fund_pay: true,
    investment_project_pay: false,
    skills_fund_payroll: true,
    training_spent: false,
    training_carried: false
  ]

  @doc """
  The lines of the T4 Summary, or of the RL-1 summary.

      iex> {:ok, s} =
      ...>   PayrollCa.Summary.T4Summary.new(2027, cpp: 3_500_000, ei: 1_066_000, income_tax: 9_000_000, paid: 18_000_000)
      ...>   |> PayrollCa.Summary.calculate()
      iex> {s.employer_cpp, s.employer_ei, s.total_due, s.balance}
      {3_500_000, 1_492_400, 18_558_400, 558_400}

      iex> {:ok, q} = PayrollCa.Summary.Rl1Summary.new(2026, 65_000_000, 65_000_000, labour_standards_pay: 65_000_000) |> PayrollCa.Summary.calculate()
      iex> {q.health_fund_rate, q.health_fund, q.labour_standards, q.skills_fund, q.balance}
      {165, 1_072_500, 39_000, 0, 1_111_500}

      iex> {:error, error} = PayrollCa.Summary.Rl1Summary.new(2027, 65_000_000, 65_000_000, labour_standards_pay: 0) |> PayrollCa.Summary.calculate()
      iex> error.code
      :rl1_summary_year
  """
  @spec calculate(T4Summary.t()) :: {:ok, T4SummaryResult.t()} | {:error, Error.t()}
  @spec calculate(Rl1Summary.t()) :: {:ok, Rl1SummaryResult.t()} | {:error, Error.t()}
  def calculate(%T4Summary{} = s) do
    integer!(s.year, :year, false)
    Enum.each(@t4_amounts, &integer!(Map.fetch!(s, &1), &1, false))
    negative = Enum.find(@t4_amounts, &(Map.fetch!(s, &1) < 0))

    cond do
      negative != nil ->
        {:error, Error.negative(negative)}

      Rules.Pier.edition_of(s.year) == nil ->
        {:error, Rules.Pier.no_edition()}

      rem(s.pension_adjustment, 100) != 0 ->
        {:error, Error.new(:pension_adjustment, "pension_adjustment is in whole dollars")}

      true ->
        x = Rules.T4.summary(%{box16: s.cpp, box16a: s.cpp2, box18: s.ei, box22: s.income_tax, paid: s.paid, er: s.ei_multiple})

        {:ok,
         %T4SummaryResult{
           employment_income: s.employment_income,
           cpp: s.cpp,
           cpp2: s.cpp2,
           ei: s.ei,
           employer_ei: x.line19,
           pension_contributions: s.pension_contributions,
           income_tax: s.income_tax,
           employer_cpp: x.line27,
           employer_cpp2: x.line27a,
           pension_adjustment: s.pension_adjustment,
           total_due: x.line80,
           paid: s.paid,
           overpayment: x.line84,
           balance: x.line86
         }}
    end
  end

  def calculate(%Rl1Summary{} = s) do
    rl1_shape!(s)
    negative = Enum.find(@rl1_amounts, fn {name, _} -> (Map.fetch!(s, name) || 0) < 0 end)
    pay = s.labour_standards_pay

    cond do
      negative != nil ->
        {:error, Error.negative(elem(negative, 0))}

      pay == nil ->
        {:error, Error.new(:labour_standards_pay, "labour_standards_pay is needed, 0 for an employer that owes none")}

      Enum.any?(List.wrap(pay), &(&1 < 0)) ->
        {:error, Error.negative(:labour_standards_pay)}

      s.labour_standards_type != nil and s.labour_standards_type not in 1..4 ->
        {:error, Error.new(:labour_standards_type, "labour_standards_type must be from 1 to 4")}

      true ->
        labour = if is_list(pay), do: Rules.Rl1.labour_pay(Rules.Rl1.labour_max(s.year) || 0, pay), else: pay

        rule = %{
          year: s.year,
          ba: s.qpp,
          bb: s.qpp2,
          h: s.qpip,
          i: s.qpip_insurable_earnings,
          e: s.income_tax,
          tax25: s.rl25_income_tax,
          tax2: s.other_income_tax,
          paid_qpp: s.qpp_paid,
          paid_qpip: s.qpip_paid,
          paid_tax: s.income_tax_paid,
          paid_hsf: s.health_fund_paid,
          payroll: s.total_payroll,
          fund_pay: s.health_fund_pay || s.employment_income,
          training_pay: s.skills_fund_payroll || s.employment_income,
          sector: s.sector,
          relief: s.health_fund_relief,
          project: s.investment_project_pay,
          labour: labour,
          lower: s.labour_standards_type != nil,
          paid_labour: s.labour_standards_paid,
          training: s.training_spent,
          carried: s.training_carried,
          certificate: s.training_certificate
        }

        with {:ok, x} <- Rules.Rl1.summary(rule) do
          {:ok,
           %Rl1SummaryResult{
             qpp: x.line21,
             employer_qpp: x.line22,
             qpp2: x.line23,
             employer_qpp2: x.line24,
             qpp_total: x.line25,
             qpip: x.line28,
             employer_qpip: x.line29,
             qpip_total: x.line30,
             income_tax: x.line35,
             other_income_tax: x.line36,
             income_tax_total: x.line37,
             deductions_total: x.line38,
             deductions_paid: x.line47,
             deductions_balance: x.line48,
             health_fund_pay: x.line51,
             health_fund_exempt_pay: x.line52,
             health_fund_exempt_code: x.code52,
             health_fund_subject_pay: x.line53,
             health_fund_rate: x.line54,
             health_fund: x.line55,
             health_fund_balance: x.line57,
             labour_standards: x.line63,
             labour_standards_balance: x.line65,
             skills_fund_payroll: x.line71,
             skills_fund_required: x.line73,
             skills_fund_training: x.line74,
             skills_fund: x.line75,
             training_left: x.carry,
             balance: x.line80
           }}
        end
    end
  end

  @doc """
  The same as `calculate/1`, but it gives the result alone and raises the `PayrollCa.Error` of a refusal.

      iex> PayrollCa.Summary.calculate!(PayrollCa.Summary.T4Summary.new(2027, cpp: 100_000, paid: 250_000)).overpayment
      50_000
  """
  @spec calculate!(T4Summary.t()) :: T4SummaryResult.t()
  @spec calculate!(Rl1Summary.t()) :: Rl1SummaryResult.t()
  def calculate!(summary) do
    case calculate(summary) do
      {:ok, result} -> result
      {:error, error} -> raise error
    end
  end

  # Raises for a value of the wrong type.
  defp rl1_shape!(%Rl1Summary{} = s) do
    integer!(s.year, :year, false)
    Enum.each(@rl1_amounts, fn {name, optional} -> integer!(Map.fetch!(s, name), name, optional) end)
    integer!(s.labour_standards_type, :labour_standards_type, true)
    pay = s.labour_standards_pay

    if not (pay == nil or is_integer(pay) or (is_list(pay) and Enum.all?(pay, &is_integer/1))),
      do: raise(ArgumentError, "labour_standards_pay must be an integer or a list of integers, got: #{inspect(pay)}")

    if s.sector not in [:general, :primary, :public],
      do: raise(ArgumentError, "sector must be :general, :primary or :public, got: #{inspect(s.sector)}")

    if s.health_fund_relief not in [:none, :half, :full],
      do: raise(ArgumentError, "health_fund_relief must be :none, :half or :full, got: #{inspect(s.health_fund_relief)}")

    if not is_boolean(s.training_certificate),
      do: raise(ArgumentError, "training_certificate must be true or false, got: #{inspect(s.training_certificate)}")
  end

  defp integer!(v, _name, _optional) when is_integer(v), do: :ok
  defp integer!(nil, _name, true), do: :ok
  defp integer!(v, name, _optional), do: raise(ArgumentError, "#{name} must be an integer, got: #{inspect(v)}")
end
