defmodule PayrollCa.Pension.PastService do
  @moduledoc """
  One employee and one past service event.

  Start with `new/2`, or fill the struct. Then give it to `PayrollCa.Pension.calculate/1`. Money is in cents.

  An amount that is `nil` is not given. An amount that belongs to another method is refused, even if it is 0.

      iex> event = PayrollCa.Pension.PastService.new(2027, years: [{2022, 40_000, 62_000}, {2023, 42_000, 62_000}], transfers: 100_000)
      iex> PayrollCa.Pension.calculate!(event).adjustment
      278_000

  ## Fields

    * `year`: the year of the event. Spec: `year`
    * `years`: the past years, each one once, as a list of `PayrollCa.Pension.PastYear`. Spec: `years`
    * `method`: how the adjustment is worked out: `:basic`, `:modified` or `:individual`. The default is `:basic`. Spec: `method`
    * `transfers`: qualifying transfers, for the basic and the modified method. Spec: `transfers`
    * `excess_transfers`: excess money purchase transfers, for the basic method. Spec: `excess`
    * `non_vested_credit`: the pension credit that the rule for the year of termination took off, for the modified method. Spec: `nonVested`
    * `benefits_paid`: benefits since 1990 already paid or transferred elsewhere, for the modified method. Spec: `paid`
    * `other_assets`: assets in the employee's RRSPs, RRIFs and money purchase plans, for an individual plan. Spec: `assets`
    * `service_years`: years of past service, for an individual plan. Spec: `service`
    * `age`: the employee's age, 19 or more, for an individual plan. Spec: `age`
    * `liability`: the actuarial liability of the past service, for an individual plan. Spec: `liability`
    * `unused_room`: unused RRSP room at the end of the year before. It can be negative. With it, the result says whether CRA can certify the adjustment. Spec: `room`
    * `accumulated_adjustments`: PSPAs already counted this year. It needs `unused_room`. Spec: `accumulated`
    * `qualifying_withdrawals`: qualifying withdrawals. It needs `unused_room`. Spec: `withdrawals`
    * `adjustment_reversal`: pension adjustment reversal. It needs `unused_room`. Spec: `reversal`

  ## Methods

    * `:basic` can have `transfers` and `excess_transfers`. Spec: `basic`
    * `:modified` is for a transfer between defined benefit plans, or a membership that ended before 1997. It can have `transfers`, `non_vested_credit` and `benefits_paid`. Spec: `modified`
    * `:individual` is for an individual pension plan. It needs `other_assets`, `service_years`, `age`, `liability` and `unused_room`. Spec: `individual`
  """

  alias PayrollCa.Pension.PastYear

  @enforce_keys [:year]
  defstruct [
    :year,
    years: [],
    method: :basic,
    transfers: nil,
    excess_transfers: nil,
    non_vested_credit: nil,
    benefits_paid: nil,
    other_assets: nil,
    service_years: nil,
    age: nil,
    liability: nil,
    unused_room: nil,
    accumulated_adjustments: nil,
    qualifying_withdrawals: nil,
    adjustment_reversal: nil
  ]

  @type method :: :basic | :modified | :individual

  @type t :: %__MODULE__{
          year: integer,
          years: [PastYear.t()],
          method: method,
          transfers: integer | nil,
          excess_transfers: integer | nil,
          non_vested_credit: integer | nil,
          benefits_paid: integer | nil,
          other_assets: integer | nil,
          service_years: integer | nil,
          age: integer | nil,
          liability: integer | nil,
          unused_room: integer | nil,
          accumulated_adjustments: integer | nil,
          qualifying_withdrawals: integer | nil,
          adjustment_reversal: integer | nil
        }

  @type option ::
          {:years, [PastYear.t() | {integer, integer, integer}]}
          | {:method, method}
          | {:transfers, integer}
          | {:excess_transfers, integer}
          | {:non_vested_credit, integer}
          | {:benefits_paid, integer}
          | {:other_assets, integer}
          | {:service_years, integer}
          | {:age, integer}
          | {:liability, integer}
          | {:unused_room, integer}
          | {:accumulated_adjustments, integer}
          | {:qualifying_withdrawals, integer}
          | {:adjustment_reversal, integer}

  @options [
    :years,
    :method,
    :transfers,
    :excess_transfers,
    :non_vested_credit,
    :benefits_paid,
    :other_assets,
    :service_years,
    :age,
    :liability,
    :unused_room,
    :accumulated_adjustments,
    :qualifying_withdrawals,
    :adjustment_reversal
  ]

  @doc """
  An event in `year` by the basic method. Spec: `year`

  ## Options

    * `:years`: the past years, each as `{year, benefit_before, benefit_after}` or a `PayrollCa.Pension.PastYear`. Spec: `years`, with `year`, `before` and `after`
    * `:method`: `:basic`, `:modified` or `:individual`. Spec: `method`
    * `:transfers`: qualifying transfers, for the basic and the modified method. Spec: `transfers`
    * `:excess_transfers`: excess money purchase transfers, for the basic method. Spec: `excess`
    * `:non_vested_credit`: the pension credit that the rule for the year of termination took off, for the modified method. Spec: `nonVested`
    * `:benefits_paid`: benefits since 1990 already paid or transferred elsewhere, for the modified method. Spec: `paid`
    * `:other_assets`: assets in the employee's RRSPs, RRIFs and money purchase plans, for an individual plan. Spec: `assets`
    * `:service_years`: years of past service, for an individual plan. Spec: `service`
    * `:age`: the employee's age, for an individual plan. Spec: `age`
    * `:liability`: the actuarial liability of the past service, for an individual plan. Spec: `liability`
    * `:unused_room`: unused RRSP room at the end of the year before. It can be negative. Spec: `room`
    * `:accumulated_adjustments`: PSPAs already counted this year. Spec: `accumulated`
    * `:qualifying_withdrawals`: qualifying withdrawals. Spec: `withdrawals`
    * `:adjustment_reversal`: pension adjustment reversal. Spec: `reversal`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Pension.PastService.new(2027, years: [{2023, 42_000, 62_000}]).years
      [%PayrollCa.Pension.PastYear{year: 2023, benefit_before: 42_000, benefit_after: 62_000}]
  """
  @spec new(integer, [option]) :: t
  def new(year, options \\ []) do
    options = Keyword.validate!(options, @options)
    event = struct!(%__MODULE__{year: year}, options)
    %{event | years: PastYear.cast_all(event.years)}
  end
end
