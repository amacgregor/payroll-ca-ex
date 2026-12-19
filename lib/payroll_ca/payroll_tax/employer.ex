defmodule PayrollCa.PayrollTax.Employer do
  @moduledoc """
  One employer and one calendar year, for the payroll tax of Ontario, British Columbia, Manitoba or Newfoundland
  and Labrador.

  Start with `new/4`, or fill the struct. Then give it to `PayrollCa.PayrollTax.calculate/1`. Money is in cents.

      iex> alias PayrollCa.PayrollTax.Employer
      iex> # One of three associated employers, there for 184 days of the 306 that the group was.
      iex> employer = Employer.new(2026, :bc, 60_000_000, group: [payroll: 120_000_000, exemption_share: 40_000_000], days_in_province: 184, group_days: 306)
      iex> {:ok, tax} = PayrollCa.PayrollTax.calculate(employer)
      iex> tax.tax
      1_170_000

  ## Fields

    * `year`: the calendar year. Spec: `year`
    * `province`: the province of the tax, as a lowercase atom: `:on`, `:bc`, `:mb` or `:nl`. Spec: `province`
    * `payroll`: total remuneration in the province for the year. Spec: `payroll`
    * `charity`: true for a registered charity in Ontario, or a charity or non-profit employer in British Columbia. There, give each qualifying location apart. The default is false. Spec: `charity`
    * `exemption_eligible`: false for an employer that Ontario gives no exemption, such as a public body. The default is true. Spec: `eligible`
    * `group`: a `PayrollCa.PayrollTax.Group`, if this employer is counted with associated employers. `nil` is an employer alone. Spec: `groupPayroll` and `exemptionShare`
    * `days_in_province`: days in the year with a permanent establishment in the province, if not all. In Ontario, the days while eligible. `nil` is the whole year. Spec: `days`
    * `group_days`: with `group`, the group's days, if not all of the year. In Ontario the most days of any member, and in British Columbia the days on which at least one member had a permanent establishment there. `nil` is the whole year. Spec: `groupDays`
  """

  alias PayrollCa.PayrollTax.Group

  @enforce_keys [:year, :province, :payroll]
  defstruct [:year, :province, :payroll, charity: false, exemption_eligible: true, group: nil, days_in_province: nil, group_days: nil]

  @type t :: %__MODULE__{
          year: integer,
          province: atom,
          payroll: integer,
          charity: boolean,
          exemption_eligible: boolean,
          group: Group.t() | nil,
          days_in_province: integer | nil,
          group_days: integer | nil
        }

  @type option ::
          {:charity, boolean}
          | {:exemption_eligible, boolean}
          | {:group, Group.t() | [payroll: integer, exemption_share: integer]}
          | {:days_in_province, integer}
          | {:group_days, integer}

  @doc """
  An eligible employer alone, there for the whole of `year`, with a `payroll` in cents. Spec: `year`, `province`
  and `payroll`

  ## Options

    * `:charity`: true for a registered charity in Ontario, or a charity or non-profit employer in British Columbia. Spec: `charity`
    * `:exemption_eligible`: false for an employer that Ontario gives no exemption. Spec: `eligible`
    * `:group`: `[payroll: …, exemption_share: …]`, the payroll of all the associated employers with this one, and this employer's share of the exemption. Spec: `groupPayroll` and `exemptionShare`
    * `:days_in_province`: days in the year with a permanent establishment in the province, if not all. Spec: `days`
    * `:group_days`: with `:group`, the group's days, if not all of the year. Spec: `groupDays`

  An option that is not in this list raises `ArgumentError`.

      iex> PayrollCa.PayrollTax.Employer.new(2027, :on, 130_000_000, exemption_eligible: false).exemption_eligible
      false
  """
  @spec new(integer, atom, integer, [option]) :: t
  def new(year, province, payroll, options \\ []) do
    options = Keyword.validate!(options, [:charity, :exemption_eligible, :group, :days_in_province, :group_days])
    employer = struct!(%__MODULE__{year: year, province: province, payroll: payroll}, options)
    %{employer | group: Group.cast(employer.group)}
  end
end
