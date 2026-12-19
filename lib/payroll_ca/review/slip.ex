defmodule PayrollCa.Review.Slip do
  @moduledoc """
  One T4 slip to review.

  Start with `new/3`, or fill the struct. Then give it to `PayrollCa.Review.review/1`. Money is in cents.

      iex> slip = PayrollCa.Review.Slip.new(2027, :on, cpp: 300_000, pensionable_earnings: 6_500_000)
      iex> {slip.year, slip.place, slip.cpp, slip.pensionable_months}
      {2027, :on, 300_000, 12}

  ## Fields

    * `year`: the calendar year. Spec: `year`
    * `place`: box 10, the province of employment on the slip, as a lowercase atom such as `:on` or `:qc`. Spec: `province`
    * `pensionable_months`: months in the year for which CPP is required. It stays 12 for an employee hired or let go during the year. If less, give `pay_periods` and `pensionable_pays`. Not in Quebec. The default is 12. Spec: `PM`
    * `pay_periods`: pay periods in the year. Not in Quebec. The default is `nil`. Spec: `P`
    * `pensionable_pays`: pays with pensionable earnings, without a bonus paid on its own. With `nil` for it and for `pay_periods`, the whole year. Not in Quebec. The default is `nil`. Spec: `n`
    * `cpp`: box 16, the employee's CPP contributions. Not in Quebec. The default is 0. Spec: `box16`
    * `cpp2`: box 16A, the employee's CPP2 contributions. Not in Quebec. The default is 0. Spec: `box16A`
    * `ei`: box 18, the employee's EI premiums. The default is 0. Spec: `box18`
    * `insurable_earnings`: box 24, EI insurable earnings. The default is 0. Spec: `box24`
    * `pensionable_earnings`: box 26, CPP pensionable earnings. Not in Quebec. The default is 0. Spec: `box26`
    * `ei_multiple`: the employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. The default is 14000. Spec: `ER`
  """

  @enforce_keys [:year, :place]
  defstruct [
    :year,
    :place,
    pensionable_months: 12,
    pay_periods: nil,
    pensionable_pays: nil,
    cpp: 0,
    cpp2: 0,
    ei: 0,
    insurable_earnings: 0,
    pensionable_earnings: 0,
    ei_multiple: 14_000
  ]

  @type t :: %__MODULE__{
          year: integer,
          place: PayrollCa.Request.place(),
          pensionable_months: integer,
          pay_periods: integer | nil,
          pensionable_pays: integer | nil,
          cpp: integer,
          cpp2: integer,
          ei: integer,
          insurable_earnings: integer,
          pensionable_earnings: integer,
          ei_multiple: integer
        }

  @type option ::
          {:pensionable_months, integer}
          | {:pay_periods, integer}
          | {:pensionable_pays, integer}
          | {:cpp, integer}
          | {:cpp2, integer}
          | {:ei, integer}
          | {:insurable_earnings, integer}
          | {:pensionable_earnings, integer}
          | {:ei_multiple, integer}

  @doc """
  A slip with nothing on it, for a year and a province of employment. Spec: `year` and `province`

  ## Options

    * `:pensionable_months`: months in the year for which CPP is required, if not 12. Spec: `PM`
    * `:pay_periods`: pay periods in the year. Give it with `:pensionable_pays`. Spec: `P`
    * `:pensionable_pays`: pays with pensionable earnings, without a bonus paid on its own. Spec: `n`
    * `:cpp`: box 16, the employee's CPP contributions. Spec: `box16`
    * `:cpp2`: box 16A, the employee's CPP2 contributions. Spec: `box16A`
    * `:ei`: box 18, the employee's EI premiums. Spec: `box18`
    * `:insurable_earnings`: box 24, EI insurable earnings. Spec: `box24`
    * `:pensionable_earnings`: box 26, CPP pensionable earnings. Spec: `box26`
    * `:ei_multiple`: the employer's EI multiple in parts per 10,000, for an employer with a reduced rate. Spec: `ER`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Review.Slip.new(2025, :on, pensionable_months: 6, pay_periods: 26, pensionable_pays: 13).pensionable_pays
      13
  """
  @spec new(integer, PayrollCa.Request.place(), [option]) :: t
  def new(year, place, options \\ []) do
    options =
      Keyword.validate!(options, [
        :pensionable_months,
        :pay_periods,
        :pensionable_pays,
        :cpp,
        :cpp2,
        :ei,
        :insurable_earnings,
        :pensionable_earnings,
        :ei_multiple
      ])

    struct!(%__MODULE__{year: year, place: place}, options)
  end
end
