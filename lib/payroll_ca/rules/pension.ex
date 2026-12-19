defmodule PayrollCa.Rules.Pension do
  @moduledoc false
  # The pension adjustment (box 52 of the T4): `TaxLean/Pension.lean`.
  #
  # From CRA's Pension Adjustment Guide, T4084. The adjustment is the total of the pension credits from the
  # employer's plans. Each credit is rounded to the dollar, half up. The guide doesn't say how to round 18% of the
  # earnings. It is rounded to the cent.
  #
  # A `Plan` is a tuple:
  #
  #   * `{:money_purchase, contributions, forfeitures, surplus}`
  #   * `{:profit_sharing, contributions, forfeitures, paid_out}`
  #   * `{:defined_benefit, benefit, offset}`, where `offset` is $600, or this plan's share of it.

  import PayrollCa.Arith, only: [round_div: 2, fdiv: 2]

  @type plan ::
          {:money_purchase, integer, integer, integer}
          | {:profit_sharing, integer, integer, integer}
          | {:defined_benefit, integer, integer}

  @type limits :: %{most: integer, over: integer, profit_sharing_most: integer, profit_sharing_over: integer}

  @benefit_limits Map.new(PayrollCa.Data.Amounts.all().benefit_limits, &{&1.year, &1})

  # The defined benefit limit, a ninth of the money purchase limit. Cents. `nil` for a year with none on file.
  @spec benefit_limit(integer) :: integer | nil
  def benefit_limit(year), do: with(%{limit: limit} <- Map.get(@benefit_limits, year), do: limit)

  # The money purchase limit, from CRA's table of limits. Cents. `nil` for a year with none on file.
  @spec money_purchase_limit(integer) :: integer | nil
  def money_purchase_limit(year), do: with(%{money_purchase: limit} <- Map.get(@benefit_limits, year), do: limit)

  # Rounds cents to whole dollars, half up.
  @spec to_dollar(integer) :: integer
  def to_dollar(x), do: 100 * round_div(x, 100)

  @spec credit(integer, plan) :: integer
  def credit(_limit, {:money_purchase, c, f, s}), do: to_dollar(c + f + s)
  def credit(_limit, {:profit_sharing, c, f, p}), do: to_dollar(max(0, c + f - p))
  def credit(limit, {:defined_benefit, b, o}), do: to_dollar(max(0, 9 * min(b, limit) - o))

  @spec adjustment(integer, [plan]) :: integer
  def adjustment(limit, plans), do: plans |> Enum.map(&credit(limit, &1)) |> Enum.sum()

  # 18% of the year's earnings.
  @spec eighteen(integer) :: integer
  def eighteen(earnings), do: round_div(18 * earnings, 100)

  # The most that the adjustment and the profit sharing credits can be, and how far over they are. `mp` is the
  # year's money purchase limit and `limit` its defined benefit limit.
  @spec limits(integer, integer, integer, [plan]) :: limits
  def limits(mp, limit, earnings, plans) do
    most = min(mp, eighteen(earnings))
    sharing_most = min(fdiv(mp, 2), eighteen(earnings))

    sharing =
      plans
      |> Enum.map(fn
        {:profit_sharing, _, _, _} = p -> credit(limit, p)
        _ -> 0
      end)
      |> Enum.sum()

    %{
      most: most,
      over: max(0, adjustment(limit, plans) - most),
      profit_sharing_most: sharing_most,
      profit_sharing_over: max(0, sharing - sharing_most)
    }
  end

  # Divides the adjustment between slips in proportion to `weights`, in whole dollars. Each slip has the rounded
  # running total less the one before it, so nothing is lost. `total` is the sum of the weights, and `used` the
  # weights before these.
  @spec shares(integer, integer, integer, [integer]) :: [integer]
  def shares(amount, total, used \\ 0, weights)
  def shares(_amount, _total, _used, []), do: []

  def shares(amount, total, used, [w | rest]) do
    part = to_dollar(round_div(amount * (used + w), total)) - to_dollar(round_div(amount * used, total))
    [part | shares(amount, total, used + w, rest)]
  end
end
