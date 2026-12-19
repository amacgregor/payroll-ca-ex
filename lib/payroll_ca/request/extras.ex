defmodule PayrollCa.Request.Extras do
  @moduledoc """
  Annual deductions and credits that most employees do not have. Money is in cents, and every amount is for the
  whole year.

  ## Fields

  | Field | Default | What it is |
  |---|---|---|
  | `northern_residents_deduction` | 0 | Deduction for living in a prescribed zone, from Form TD1. Spec: `HD` |
  | `other_deductions` | 0 | Other annual deductions that a tax services office authorized, such as child care. Spec: `F1` |
  | `federal_credits` | 0 | Other federal credits that a tax services office authorized, as amounts of tax. Spec: `K3` |
  | `provincial_credits` | 0 | Other provincial credits, as amounts of tax. Spec: `K3P` |
  | `federal_fund_shares` | 0 | Cost for the year of labour-sponsored fund shares with a federal credit. Spec: `FUND` |
  | `provincial_fund_shares` | 0 | Cost for the year of labour-sponsored fund shares with a provincial credit. Spec: `FUNDP` |
  | `dependants` | 0 | Dependants under 19 plus dependants with a disability, for Ontario. Spec: `DEPENDANTS` |
  """

  defstruct northern_residents_deduction: 0,
            other_deductions: 0,
            federal_credits: 0,
            provincial_credits: 0,
            federal_fund_shares: 0,
            provincial_fund_shares: 0,
            dependants: 0

  @type t :: %__MODULE__{
          northern_residents_deduction: integer,
          other_deductions: integer,
          federal_credits: integer,
          provincial_credits: integer,
          federal_fund_shares: integer,
          provincial_fund_shares: integer,
          dependants: integer
        }
end
