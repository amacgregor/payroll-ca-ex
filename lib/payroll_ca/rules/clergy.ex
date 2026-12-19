defmodule PayrollCa.Rules.Clergy do
  @moduledoc false
  # The clergy residence deduction: `TaxLean/Clergy.lean`.
  #
  # From Part C of form T1223. The form doesn't say how to round, so a third of the income is rounded to the cent.

  import PayrollCa.Arith, only: [round_div: 2]

  @type output :: %{
          line2: integer,
          line4: integer,
          line5: integer,
          line8: integer,
          line10: integer,
          deduction: integer,
          taxable: integer
        }

  # `y` is the `Year` of the Lean source:
  #
  #   * `income`, line 1: income from the employment, with any housing benefit or allowance.
  #   * `months`, line 3: months in the employment.
  #   * `cost`, line 6: rent or fair rental value, with utilities.
  #   * `claimed`, line 7: what is claimed for the same home.
  #   * `provided`: the benefit, if the employer provides the home.
  #
  # `taxable` is the income that tax and CPP are on.
  @spec calculate(map) :: output
  def calculate(y) do
    line2 = round_div(y.income, 3)
    line4 = min(1_000_000, 100_000 * y.months)
    line5 = max(line2, line4)
    line8 = max(0, y.cost - y.claimed)
    line10 = min(y.income, min(line5, line8))
    deduction = min(y.income, y.provided + line10)
    %{line2: line2, line4: line4, line5: line5, line8: line8, line10: line10, deduction: deduction, taxable: y.income - deduction}
  end
end
