defmodule PayrollCa.Pension.Plan do
  @moduledoc """
  One of an employer's pension plans, with an employee's year in it.

  Start with `money_purchase/2`, `profit_sharing/2` or `defined_benefit/2`, or fill the struct. Money is in cents.

  Each type of plan has its own amounts. An amount of another type stays at its default and is not used.

    * `type`: `:money_purchase`, `:profit_sharing` for a deferred profit sharing plan, or `:defined_benefit`. Spec: `type`
    * `contributions`: for a money purchase plan, contributions by the employee and the employer. For a profit sharing plan, contributions by the employer. The default is 0. Spec: `contributions`
    * `forfeitures`: forfeited amounts allocated to the employee, for a money purchase or a profit sharing plan. The default is 0. Spec: `forfeitures`
    * `surplus`: surplus allocated to the employee, for a money purchase plan. The default is 0. Spec: `surplus`
    * `paid_out`: amounts paid out to the employee, for a profit sharing plan. The default is 0. Spec: `paidOut`
    * `benefit`: the benefit earned in the year, for a defined benefit plan. The default is 0. Spec: `benefit`
    * `offset`: $600, or this plan's share of it, for a defined benefit plan. The default is 60000. Spec: `offset`
  """

  @enforce_keys [:type]
  defstruct [:type, contributions: 0, forfeitures: 0, surplus: 0, paid_out: 0, benefit: 0, offset: 60_000]

  @type type :: :money_purchase | :profit_sharing | :defined_benefit

  @type t :: %__MODULE__{
          type: type,
          contributions: integer,
          forfeitures: integer,
          surplus: integer,
          paid_out: integer,
          benefit: integer,
          offset: integer
        }

  @doc """
  A money purchase plan with these contributions by the employee and the employer. Spec: `type` `MP` and
  `contributions`

  ## Options

    * `:forfeitures`: forfeited amounts allocated to the employee. Spec: `forfeitures`
    * `:surplus`: surplus allocated to the employee. Spec: `surplus`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Pension.Plan.money_purchase(400_000, forfeitures: 10_000)
      %PayrollCa.Pension.Plan{type: :money_purchase, contributions: 400_000, forfeitures: 10_000}
  """
  @spec money_purchase(integer, forfeitures: integer, surplus: integer) :: t
  def money_purchase(contributions, options \\ []) do
    options = Keyword.validate!(options, [:forfeitures, :surplus])
    struct!(%__MODULE__{type: :money_purchase, contributions: contributions}, options)
  end

  @doc """
  A deferred profit sharing plan with these contributions by the employer. Spec: `type` `DPSP` and
  `contributions`

  ## Options

    * `:forfeitures`: forfeited amounts allocated to the employee. Spec: `forfeitures`
    * `:paid_out`: amounts paid out to the employee. Spec: `paidOut`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Pension.Plan.profit_sharing(900_000, forfeitures: 11_000).type
      :profit_sharing
  """
  @spec profit_sharing(integer, forfeitures: integer, paid_out: integer) :: t
  def profit_sharing(contributions, options \\ []) do
    options = Keyword.validate!(options, [:forfeitures, :paid_out])
    struct!(%__MODULE__{type: :profit_sharing, contributions: contributions}, options)
  end

  @doc """
  A defined benefit plan with this benefit earned in the year. Spec: `type` `DB` and `benefit`

  ## Options

    * `:offset`: this plan's share of the $600, if the employee has more than one such plan. Spec: `offset`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Pension.Plan.defined_benefit(30_000).offset
      60_000
  """
  @spec defined_benefit(integer, offset: integer) :: t
  def defined_benefit(benefit, options \\ []) do
    options = Keyword.validate!(options, [:offset])
    struct!(%__MODULE__{type: :defined_benefit, benefit: benefit}, options)
  end

  @doc false
  # The plan as `PayrollCa.Rules.Pension` has it.
  @spec to_rule(t) :: PayrollCa.Rules.Pension.plan()
  def to_rule(%__MODULE__{type: :money_purchase} = p), do: {:money_purchase, p.contributions, p.forfeitures, p.surplus}
  def to_rule(%__MODULE__{type: :profit_sharing} = p), do: {:profit_sharing, p.contributions, p.forfeitures, p.paid_out}
  def to_rule(%__MODULE__{type: :defined_benefit} = p), do: {:defined_benefit, p.benefit, p.offset}
end
