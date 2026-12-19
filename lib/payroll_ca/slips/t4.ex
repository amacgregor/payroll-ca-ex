defmodule PayrollCa.Slips.T4 do
  @moduledoc """
  A T4 slip. A box that is `nil` is blank. Money is in cents.

    * `place`: box 10, the province of employment, as a lowercase atom such as `:on` or `:qc`. For work abroad, `:us` or `:other_country`. Spec: `box10`
    * `employment_income`: box 14, employment income. Spec: `box14`
    * `cpp`: box 16, the employee's CPP contributions. Spec: `box16`
    * `cpp2`: box 16A, the employee's CPP2 contributions. Spec: `box16A`
    * `qpp`: box 17, the employee's QPP contributions. Spec: `box17`
    * `qpp2`: box 17A, the employee's QPP2 contributions. Spec: `box17A`
    * `ei`: box 18, the employee's EI premiums. Spec: `box18`
    * `pension_contributions`: box 20, contributions to a registered pension plan. Spec: `box20`
    * `income_tax`: box 22, income tax deducted, without Quebec's. Spec: `box22`
    * `insurable_earnings`: box 24, EI insurable earnings, up to the maximum. It always has an amount. Spec: `box24`
    * `pensionable_earnings`: box 26, CPP or QPP pensionable earnings, up to the second maximum. It always has an amount. Spec: `box26`
    * `cpp_exempt`: box 28, the mark for CPP or QPP: no pay was subject to it. Spec: `box28`
    * `ei_exempt`: box 28, the mark for EI. Spec: `box28`
    * `qpip_exempt`: box 28, the mark for QPIP. Spec: `box28`
    * `employment_code`: box 29, the employment code, as the atom of `PayrollCa.Slips.Year`. Spec: `box29`
    * `union_dues`: box 44, union dues. Spec: `box44`
    * `dental_benefits_code`: box 45, dental benefits offered, from 1 to 5. Spec: `box45`
    * `donations`: box 46, donations. Spec: `box46`
    * `pension_adjustment`: box 52, the pension adjustment: this slip's share, in whole dollars. Spec: `box52`
    * `qpip`: box 55, the employee's QPIP premiums. Spec: `box55`
    * `qpip_insurable_earnings`: box 56, QPIP insurable earnings. Blank if the same as box 14 or over the maximum. Spec: `box56`
    * `other_information`: the amounts under "Other information", as `{code, amount}` in rising order of the code. Spec: `codes`
  """

  @enforce_keys [:place, :insurable_earnings, :pensionable_earnings]
  defstruct [
    :place,
    :employment_income,
    :cpp,
    :cpp2,
    :qpp,
    :qpp2,
    :ei,
    :pension_contributions,
    :income_tax,
    :insurable_earnings,
    :pensionable_earnings,
    :employment_code,
    :union_dues,
    :dental_benefits_code,
    :donations,
    :pension_adjustment,
    :qpip,
    :qpip_insurable_earnings,
    cpp_exempt: false,
    ei_exempt: false,
    qpip_exempt: false,
    other_information: []
  ]

  @type t :: %__MODULE__{
          place: PayrollCa.Slips.YearPay.place(),
          employment_income: integer | nil,
          cpp: integer | nil,
          cpp2: integer | nil,
          qpp: integer | nil,
          qpp2: integer | nil,
          ei: integer | nil,
          pension_contributions: integer | nil,
          income_tax: integer | nil,
          insurable_earnings: integer,
          pensionable_earnings: integer,
          cpp_exempt: boolean,
          ei_exempt: boolean,
          qpip_exempt: boolean,
          employment_code: PayrollCa.Slips.Year.employment_code() | nil,
          union_dues: integer | nil,
          dental_benefits_code: integer | nil,
          donations: integer | nil,
          pension_adjustment: integer | nil,
          qpip: integer | nil,
          qpip_insurable_earnings: integer | nil,
          other_information: [{integer, integer}]
        }

  @doc """
  The amount under "Other information" for a code, such as 40 for other taxable benefits. `nil` if the slip does
  not have the code. Spec: `codes`

      iex> slip = %PayrollCa.Slips.T4{place: :on, insurable_earnings: 0, pensionable_earnings: 0, other_information: [{40, 10_000}]}
      iex> {PayrollCa.Slips.T4.code(slip, 40), PayrollCa.Slips.T4.code(slip, 42)}
      {10_000, nil}
  """
  @spec code(t, integer) :: integer | nil
  def code(%__MODULE__{other_information: codes}, code) do
    with {_, amount} <- List.keyfind(codes, code, 0), do: amount
  end

  @doc false
  # The slip of `PayrollCa.Rules.T4`. `abroad` is the country of a year of work abroad, and `work` the year's
  # employment code.
  @spec of(map, atom | nil, atom | nil) :: t
  def of(s, abroad, work) do
    %__MODULE__{
      place: abroad || s.box10,
      employment_income: s.box14,
      cpp: s.box16,
      cpp2: s.box16a,
      qpp: s.box17,
      qpp2: s.box17a,
      ei: s.box18,
      pension_contributions: s.box20,
      income_tax: s.box22,
      insurable_earnings: s.box24,
      pensionable_earnings: s.box26,
      cpp_exempt: "CPP" in s.exempt,
      ei_exempt: "EI" in s.exempt,
      qpip_exempt: "QPIP" in s.exempt,
      employment_code: s.box29 && work,
      union_dues: s.box44,
      dental_benefits_code: s.box45,
      donations: s.box46,
      pension_adjustment: s.box52,
      qpip: s.box55,
      qpip_insurable_earnings: s.box56,
      other_information: s.other
    }
  end
end
