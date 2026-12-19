defmodule PayrollCa.Clergy.Residence do
  @moduledoc """
  One employee's year, for the clergy residence deduction of form T1223.

  Start with `new/3`, or fill the struct. Then give it to `PayrollCa.Clergy.calculate/1`. Money is in cents.

    * `income`: income from the employment, with any housing benefit or allowance. Line 1 of form T1223. Spec: `income`
    * `months`: months in the employment, from 0 to 12. Line 3 of form T1223. Spec: `months`
    * `home_cost`: rent or fair rental value, with utilities, of a home that the employee rents or owns. Line 6 of form T1223. The default is 0. Spec: `cost`
    * `other_claims`: other amounts claimed for the same home. Line 7 of form T1223. The default is 0. Spec: `claimed`
    * `provided_benefit`: the benefit, if the employer provides the home. It is part of `income`. The default is 0. Spec: `provided`
  """

  @enforce_keys [:income, :months]
  defstruct [:income, :months, home_cost: 0, other_claims: 0, provided_benefit: 0]

  @type t :: %__MODULE__{income: integer, months: integer, home_cost: integer, other_claims: integer, provided_benefit: integer}

  @type option :: {:home_cost, integer} | {:other_claims, integer} | {:provided_benefit, integer}

  @doc """
  A year with `income` in cents from the employment, in `months` months. Spec: `income` and `months`

  ## Options

    * `:home_cost`: rent or fair rental value, with utilities, of a home that the employee rents or owns. Line 6 of form T1223. Spec: `cost`
    * `:other_claims`: other amounts claimed for the same home. Line 7 of form T1223. Spec: `claimed`
    * `:provided_benefit`: the benefit, if the employer provides the home. It is part of the income. Spec: `provided`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.Clergy.Residence.new(5_300_000, 12, home_cost: 1_800_000, other_claims: 200_000).other_claims
      200_000
  """
  @spec new(integer, integer, [option]) :: t
  def new(income, months, options \\ []) do
    options = Keyword.validate!(options, [:home_cost, :other_claims, :provided_benefit])
    struct!(%__MODULE__{income: income, months: months}, options)
  end
end
