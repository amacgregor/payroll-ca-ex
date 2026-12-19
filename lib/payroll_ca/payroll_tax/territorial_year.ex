defmodule PayrollCa.PayrollTax.TerritorialYear do
  @moduledoc """
  One employee's year with one employer, for the 2% payroll tax of the Northwest Territories and Nunavut.

  An employee who normally works in the territory pays the tax on all the remuneration. One who normally works
  outside pays it on the share for the days worked there, and pays nothing if that share is $5,000 or less.

  Start with `new/2`, or fill the struct. Then give it to `PayrollCa.PayrollTax.calculate/1`. Money is in cents.

      iex> alias PayrollCa.PayrollTax.TerritorialYear
      iex> # $40,008.00 in the year, with 30 of 240 days worked in the territory.
      iex> {:ok, t} = TerritorialYear.new(4_000_800, days: [worked: 30, employed: 240]) |> PayrollCa.PayrollTax.calculate()
      iex> {t.taxable, t.tax}
      {500_100, 10_002}
      iex> # With $8.00 less, the share is $5,000.00 and no tax is owed.
      iex> {:ok, t} = TerritorialYear.new(4_000_000, days: [worked: 30, employed: 240]) |> PayrollCa.PayrollTax.calculate()
      iex> {t.taxable, t.tax}
      {500_000, 0}

  ## Fields

    * `remuneration`: all the remuneration from that employer in the year. Spec: `remuneration`
    * `days`: a `PayrollCa.PayrollTax.TerritoryDays`, the days worked in the territory and the days employed. `nil` is an employee who worked there all year. Spec: `days` and `employed`
    * `outside`: whether the employee normally works outside the territory: the position requires it for more than half of the days. `nil` is yes when `worked` is less than half of `employed`. Spec: `outside`
  """

  alias PayrollCa.PayrollTax.TerritoryDays

  @enforce_keys [:remuneration]
  defstruct [:remuneration, days: nil, outside: nil]

  @type t :: %__MODULE__{remuneration: integer, days: TerritoryDays.t() | nil, outside: boolean | nil}

  @type option :: {:days, TerritoryDays.t() | [worked: integer, employed: integer]} | {:outside, boolean}

  @doc """
  A year with this remuneration in cents, for an employee who worked in the territory all year. Spec:
  `remuneration`

  ## Options

    * `:days`: `[worked: …, employed: …]`, the days worked in the territory and the days employed by that employer in the year. Spec: `days` and `employed`
    * `:outside`: whether the employee normally works outside the territory. True needs `:days`. Spec: `outside`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.PayrollTax.TerritorialYear.new(9_000_000, days: [worked: 200, employed: 240], outside: true).days
      %PayrollCa.PayrollTax.TerritoryDays{worked: 200, employed: 240}
  """
  @spec new(integer, [option]) :: t
  def new(remuneration, options \\ []) do
    options = Keyword.validate!(options, [:days, :outside])
    year = struct!(%__MODULE__{remuneration: remuneration}, options)
    %{year | days: TerritoryDays.cast(year.days)}
  end
end
