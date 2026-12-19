defmodule PayrollCa.Slips.Year do
  @moduledoc """
  What one employer paid one employee in a calendar year. Money is in cents.

  Start with `new/3`, add each pay in order with `add/2`, and give the year to `PayrollCa.Slips.slips/1`.

      iex> year =
      ...>   PayrollCa.Slips.Year.new(2027, 26, dental_benefits_code: 3)
      ...>   |> PayrollCa.Slips.Year.add(PayrollCa.Slips.YearPay.new(:on, 300_000, cpp: 16_000))
      iex> {year.year, year.pay_periods, year.dental_benefits_code, length(year.pays)}
      {2027, 26, 3, 1}

  ## Fields

    * `year`: the calendar year. Spec: `year`
    * `pay_periods`: pay periods in the year. Spec: `P`
    * `pensionable_months`: months in the year for which CPP is required. It stays 12 for an employee hired or let go during the year. The default is 12. Spec: `PM`
    * `ei_multiple`: the employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. The default is 14000. Spec: `ER`
    * `pays`: every pay, in order, each a `PayrollCa.Slips.YearPay`. The default is `[]`. Spec: `pays`
    * `plans`: the employer's pension plans, with the employee's year in each, for box 52. Each is a `PayrollCa.Pension.Plan`. The default is `[]`. Spec: `plans`
    * `died`: whether the employee died in the year. Then there is no box 52. The default is false. Spec: `died`
    * `cpp_election_filed`: whether the employee filed form CPT30, or has work in types C to O of form CPT20. Then box 28 has no mark for CPP. The default is false. Spec: `CPT30`
    * `dental_benefits_code`: box 45, dental benefits offered on December 31: 1 none, 2 the employee, 3 the employee, spouse and children, 4 the employee and spouse, 5 the employee and children. The default is `nil`. Spec: `dental`
    * `employment_code`: box 29, the employment code, for every pay of the year. See below. The default is `nil`. Spec: `work`
    * `compensation`: the employee's earnings for the limit on the pension adjustment, if not the total of box 14. Only with `plans`. The default is `nil`. Spec: `compensation`

  ## Employment codes

  The first four are workers who get a T4 slip although they are not the payer's employees. Box 14 is blank for
  them, and the gross income is under "Other information".

    * `:placement_agency`, code 11: a worker that a placement or employment agency placed with a client. The
      income is in code 81.
    * `:driver`, code 12: a self-employed driver of a taxi or another passenger vehicle. The income is in code 82.
      No CPP.
    * `:barber`, code 13: a self-employed barber or hairdresser. The income is in code 83. No CPP.
    * `:fisher`, code 17: a self-employed fisher. The income is in codes 78 to 80: see `PayrollCa.Slips.Catch`.
      No CPP.
    * `:salary_deferral`, code 14: an employee paid under a prescribed salary deferral plan.
    * `:seasonal_agricultural`, code 15: an employee in the Seasonal Agricultural Workers Program.
    * `:abroad`, code 16: an employee who works abroad and stays in the CPP under a social security agreement.
      Every pay is in `:us`, or every pay is in `:other_country`.
  """

  alias PayrollCa.Slips.YearPay

  @enforce_keys [:year, :pay_periods]
  defstruct [
    :year,
    :pay_periods,
    pensionable_months: 12,
    ei_multiple: 14_000,
    pays: [],
    plans: [],
    died: false,
    cpp_election_filed: false,
    dental_benefits_code: nil,
    employment_code: nil,
    compensation: nil
  ]

  @typedoc "The employment code in box 29 of the T4 slip. Spec: `work`"
  @type employment_code :: :placement_agency | :driver | :barber | :salary_deferral | :seasonal_agricultural | :abroad | :fisher

  @type t :: %__MODULE__{
          year: integer,
          pay_periods: integer,
          pensionable_months: integer,
          ei_multiple: integer,
          pays: [YearPay.t()],
          plans: [PayrollCa.Pension.Plan.t()],
          died: boolean,
          cpp_election_filed: boolean,
          dental_benefits_code: integer | nil,
          employment_code: employment_code | nil,
          compensation: integer | nil
        }

  @type option ::
          {:pensionable_months, integer}
          | {:ei_multiple, integer}
          | {:pays, [YearPay.t()]}
          | {:plans, [PayrollCa.Pension.Plan.t()]}
          | {:died, boolean}
          | {:cpp_election_filed, boolean}
          | {:dental_benefits_code, integer}
          | {:employment_code, employment_code}
          | {:compensation, integer}

  @employment_codes [placement_agency: 11, driver: 12, barber: 13, salary_deferral: 14, seasonal_agricultural: 15, abroad: 16, fisher: 17]

  @doc """
  A calendar year with `pay_periods` pay periods, and no pays yet. Spec: `year` and `P`

  ## Options

    * `:pensionable_months`: months in the year for which CPP is required, if not 12. Spec: `PM`
    * `:ei_multiple`: the employer's EI multiple in parts per 10,000, for an employer with a reduced rate. Spec: `ER`
    * `:pays`: the pays of the year, in order, if you do not add them one by one. Spec: `pays`
    * `:plans`: the employer's pension plans, with the employee's year in each, for box 52. Spec: `plans`
    * `:died`: true if the employee died in the year. Spec: `died`
    * `:cpp_election_filed`: true if the employee filed form CPT30, or has work in types C to O of form CPT20. Spec: `CPT30`
    * `:dental_benefits_code`: box 45, dental benefits offered on December 31, from 1 to 5. Spec: `dental`
    * `:employment_code`: box 29, the employment code, such as `:barber`. Spec: `work`
    * `:compensation`: the employee's earnings for the limit on the pension adjustment, if not the total of box 14. Spec: `compensation`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Slips.Year.new(2026, 52, employment_code: :abroad).employment_code
      :abroad
  """
  @spec new(integer, integer, [option]) :: t
  def new(year, pay_periods, options \\ []) do
    options =
      Keyword.validate!(options, [
        :pensionable_months,
        :ei_multiple,
        :pays,
        :plans,
        :died,
        :cpp_election_filed,
        :dental_benefits_code,
        :employment_code,
        :compensation
      ])

    struct!(%__MODULE__{year: year, pay_periods: pay_periods}, options)
  end

  @doc """
  Adds the next pay of the year. Spec: `pays`

      iex> year = PayrollCa.Slips.Year.new(2027, 26)
      iex> year = year |> PayrollCa.Slips.Year.add(PayrollCa.Slips.YearPay.new(:on, 1)) |> PayrollCa.Slips.Year.add(PayrollCa.Slips.YearPay.new(:qc, 2))
      iex> Enum.map(year.pays, & &1.place)
      [:on, :qc]
  """
  @spec add(t, YearPay.t()) :: t
  def add(%__MODULE__{} = year, %YearPay{} = pay), do: %{year | pays: year.pays ++ [pay]}

  @doc """
  The number that box 29 has for an employment code, from 11 to 17, or `nil` for an atom that is not one.

      iex> {PayrollCa.Slips.Year.employment_code_number(:barber), PayrollCa.Slips.Year.employment_code_number(:plumber)}
      {13, nil}
  """
  @spec employment_code_number(atom) :: integer | nil
  def employment_code_number(code) when is_atom(code), do: Keyword.get(@employment_codes, code)
  def employment_code_number(_code), do: nil

  @doc """
  The employment code with this number in box 29, or `nil`.

      iex> {PayrollCa.Slips.Year.employment_code(16), PayrollCa.Slips.Year.employment_code(18)}
      {:abroad, nil}
  """
  @spec employment_code(integer) :: employment_code | nil
  def employment_code(number) do
    with {code, _} <- List.keyfind(@employment_codes, number, 1), do: code
  end
end
