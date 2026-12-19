defmodule PayrollCa.Summary.T4Summary do
  @moduledoc """
  The totals of one payroll account's T4 slips, and what was sent to the CRA for the year.

  Start with `new/2`, or fill the struct. Then give it to `PayrollCa.Summary.calculate/1`. Money is in cents.

      iex> s = PayrollCa.Summary.T4Summary.new(2027, cpp: 3_500_000, ei: 1_066_000)
      iex> {s.year, s.cpp, s.ei, s.ei_multiple}
      {2027, 3_500_000, 1_066_000, 14_000}

  ## Fields

    * `year`: the calendar year. Spec: `year`
    * `employment_income`: total of box 14, employment income. The default is 0. Spec: `box14`
    * `cpp`: total of box 16, the employees' CPP contributions. The default is 0. Spec: `box16`
    * `cpp2`: total of box 16A, the employees' CPP2 contributions. The default is 0. Spec: `box16A`
    * `ei`: total of box 18, the employees' EI premiums. The default is 0. Spec: `box18`
    * `pension_contributions`: total of box 20, contributions to registered pension plans. The default is 0. Spec: `box20`
    * `income_tax`: total of box 22, income tax deducted. The default is 0. Spec: `box22`
    * `pension_adjustment`: total of box 52, pension adjustments. It is in whole dollars. The default is 0. Spec: `box52`
    * `ei_multiple`: the employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. The default is 14000. Spec: `ER`
    * `paid`: line 82, what was sent to the CRA for the year. The default is 0. Spec: `paid`
  """

  @enforce_keys [:year]
  defstruct [
    :year,
    employment_income: 0,
    cpp: 0,
    cpp2: 0,
    ei: 0,
    pension_contributions: 0,
    income_tax: 0,
    pension_adjustment: 0,
    ei_multiple: 14_000,
    paid: 0
  ]

  @type t :: %__MODULE__{
          year: integer,
          employment_income: integer,
          cpp: integer,
          cpp2: integer,
          ei: integer,
          pension_contributions: integer,
          income_tax: integer,
          pension_adjustment: integer,
          ei_multiple: integer,
          paid: integer
        }

  @doc """
  A summary for a year, with nothing on it. Spec: `year`

  ## Options

    * `:employment_income`: total of box 14, employment income. Spec: `box14`
    * `:cpp`: total of box 16, the employees' CPP contributions. Spec: `box16`
    * `:cpp2`: total of box 16A, the employees' CPP2 contributions. Spec: `box16A`
    * `:ei`: total of box 18, the employees' EI premiums. Spec: `box18`
    * `:pension_contributions`: total of box 20, contributions to registered pension plans. Spec: `box20`
    * `:income_tax`: total of box 22, income tax deducted. Spec: `box22`
    * `:pension_adjustment`: total of box 52, pension adjustments. It is in whole dollars. Spec: `box52`
    * `:ei_multiple`: the employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. Spec: `ER`
    * `:paid`: line 82, what was sent to the CRA for the year. Spec: `paid`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Summary.T4Summary.new(2027, cpp: 100_000, paid: 1_200_000).paid
      1_200_000
  """
  @spec new(integer, keyword) :: t
  def new(year, options \\ []) do
    options =
      Keyword.validate!(options, [:employment_income, :cpp, :cpp2, :ei, :pension_contributions, :income_tax, :pension_adjustment, :ei_multiple, :paid])

    struct!(%__MODULE__{year: year}, options)
  end
end
