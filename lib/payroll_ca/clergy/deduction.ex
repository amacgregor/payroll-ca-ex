defmodule PayrollCa.Clergy.Deduction do
  @moduledoc """
  The clergy residence deduction, with the lines of form T1223 that lead to it.

  Money is in cents.

    * `third_of_income`: a third of the income. Line 2 of form T1223. Spec: `line2`
    * `monthly_allowance`: $1,000 a month, up to $10,000. Line 4 of form T1223. Spec: `line4`
    * `deduction_limit`: the most for a home that the employee rents or owns: the larger of the two. Line 5 of form T1223. Spec: `line5`
    * `net_cost`: the cost less what is claimed. Line 8 of form T1223. Spec: `line8`
    * `own_home_deduction`: the deduction for a home that the employee rents or owns. Line 10 of form T1223. Spec: `line10`
    * `deduction`: the whole deduction. Spec: `deduction`
    * `taxable`: the year's income that tax and CPP are on. Spec: `taxable`
  """

  @enforce_keys [:third_of_income, :monthly_allowance, :deduction_limit, :net_cost, :own_home_deduction, :deduction, :taxable]
  defstruct [:third_of_income, :monthly_allowance, :deduction_limit, :net_cost, :own_home_deduction, :deduction, :taxable]

  @type t :: %__MODULE__{
          third_of_income: integer,
          monthly_allowance: integer,
          deduction_limit: integer,
          net_cost: integer,
          own_home_deduction: integer,
          deduction: integer,
          taxable: integer
        }
end
