defmodule PayrollCa.Slips.Rl1 do
  @moduledoc """
  An RL-1 slip. A box that is `nil` is blank. Money is in cents.

    * `employment_income`: box A, employment income. Spec: `boxA`
    * `qpp`: box B.A, the employee's QPP contributions. Spec: `boxBA`
    * `qpp2`: box B.B, the employee's QPP2 contributions. The guide says to leave it blank if the employee did not reach the maximum of box B.A. This has what was withheld. Spec: `boxBB`
    * `ei`: box C, the employee's EI premiums. Spec: `boxC`
    * `pension_contributions`: box D, contributions to a registered pension plan. Spec: `boxD`
    * `income_tax`: box E, Quebec income tax withheld. Spec: `boxE`
    * `union_dues`: box F, union dues. Spec: `boxF`
    * `pensionable_earnings`: box G, pensionable earnings, up to the first QPP maximum, or the second if box B.B has an amount. It always has an amount. Spec: `boxG`
    * `qpip`: box H, the employee's QPIP premiums. Spec: `boxH`
    * `qpip_insurable_earnings`: box I, QPIP insurable earnings, up to the maximum. It always has an amount. Spec: `boxI`
    * `donations`: box N, donations. Spec: `boxN`
    * `other_income`: box O, other income. Spec: `boxO`
    * `other_income_code`: the code for box O: the kind of income, or `"RZ"` for more than one kind. Spec: `codeO`
    * `lettered_boxes`: boxes J to W that have an amount, as `{letter, amount}`: J, K, L, M, P, Q, R, S, T, V and W. Spec: `boxJ`, `boxK`, `boxL`, `boxM`, `boxP`, `boxQ`, `boxR`, `boxS`, `boxT`, `boxV` or `boxW`
    * `blank_box_codes`: the amounts for the blank boxes, as `{code, amount}`. Four fit on one slip. `B-1`, `B-2` and `G-2` have the CPP, the CPP2 and the pensionable earnings on the T4 slips of the other provinces. With more than one kind of income in box O, each has a code that starts with `RZ-`. Spec: `codes`
  """

  @enforce_keys [:pensionable_earnings, :qpip_insurable_earnings]
  defstruct [
    :employment_income,
    :qpp,
    :qpp2,
    :ei,
    :pension_contributions,
    :income_tax,
    :union_dues,
    :pensionable_earnings,
    :qpip,
    :qpip_insurable_earnings,
    :donations,
    :other_income,
    :other_income_code,
    lettered_boxes: [],
    blank_box_codes: []
  ]

  @type t :: %__MODULE__{
          employment_income: integer | nil,
          qpp: integer | nil,
          qpp2: integer | nil,
          ei: integer | nil,
          pension_contributions: integer | nil,
          income_tax: integer | nil,
          union_dues: integer | nil,
          pensionable_earnings: integer,
          qpip: integer | nil,
          qpip_insurable_earnings: integer,
          donations: integer | nil,
          other_income: integer | nil,
          other_income_code: String.t() | nil,
          lettered_boxes: [{String.t(), integer}],
          blank_box_codes: [{String.t(), integer}]
        }

  @doc """
  The amount in one of boxes J to W, by letter, such as `"J"` for a private health services plan. `nil` if the
  box is blank. Spec: `boxJ` to `boxW`

      iex> slip = %PayrollCa.Slips.Rl1{pensionable_earnings: 0, qpip_insurable_earnings: 0, lettered_boxes: [{"J", 5_000}]}
      iex> {PayrollCa.Slips.Rl1.lettered_box(slip, "J"), PayrollCa.Slips.Rl1.lettered_box(slip, "K")}
      {5_000, nil}
  """
  @spec lettered_box(t, String.t()) :: integer | nil
  def lettered_box(%__MODULE__{lettered_boxes: boxes}, letter), do: find(boxes, letter)

  @doc """
  The amount of one kind of income in box O, such as `"RJ"` for a retiring allowance. `nil` if the slip has none
  of that kind. Spec: `boxO` with `codeO`, or the code `RZ-` with the kind

      iex> slip = %PayrollCa.Slips.Rl1{pensionable_earnings: 0, qpip_insurable_earnings: 0, other_income: 50_000, other_income_code: "RJ"}
      iex> {PayrollCa.Slips.Rl1.box_o(slip, "RJ"), PayrollCa.Slips.Rl1.box_o(slip, "RA")}
      {50_000, nil}
  """
  @spec box_o(t, String.t()) :: integer | nil
  def box_o(%__MODULE__{} = s, kind) do
    PayrollCa.Rules.T4.filled(PayrollCa.Rules.Rl1.kind(s.other_income_code, s.other_income, s.blank_box_codes, kind))
  end

  @doc """
  The amount for a blank box, by code, such as `"A-1"`. `nil` if the slip does not have the code. Spec: `codes`

      iex> slip = %PayrollCa.Slips.Rl1{pensionable_earnings: 0, qpip_insurable_earnings: 0, blank_box_codes: [{"G-2", 500_000}]}
      iex> {PayrollCa.Slips.Rl1.code(slip, "G-2"), PayrollCa.Slips.Rl1.code(slip, "A-1")}
      {500_000, nil}
  """
  @spec code(t, String.t()) :: integer | nil
  def code(%__MODULE__{blank_box_codes: codes}, code), do: find(codes, code)

  defp find(pairs, name) do
    with {_, amount} <- List.keyfind(pairs, name, 0), do: amount
  end

  @doc false
  # The slip of `PayrollCa.Rules.Rl1`.
  @spec of(map) :: t
  def of(s) do
    %__MODULE__{
      employment_income: s.a,
      qpp: s.ba,
      qpp2: s.bb,
      ei: s.c,
      pension_contributions: s.d,
      income_tax: s.e,
      union_dues: s.f,
      pensionable_earnings: s.g,
      qpip: s.h,
      qpip_insurable_earnings: s.i,
      donations: s.n,
      other_income: s.o,
      other_income_code: s.code_o,
      lettered_boxes: s.boxes,
      blank_box_codes: s.codes
    }
  end
end
