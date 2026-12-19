defmodule PayrollCa.Rules.Rl1 do
  @moduledoc false
  # The RL-1 slip and the employer's RL-1 summary: `TaxLean/RL1.lean`.
  #
  # From Revenu Québec's guides for 2024 to 2026, RL-1.G-V (the slip) and RLZ-1.S.G-V (the summary), and its forms
  # RLZ-1.S-V and LE-39.0.2-V. The slip has the pays in Quebec of one employee:
  #
  #   * Box A is employment income for Quebec, and boxes J, K, L, P, V and W the taxable benefits in it.
  #     Commissions (M) and tips (S and T) are in it too.
  #   * Box G is pensionable earnings, up to the first QPP maximum, or the second if box B.B has an amount. What
  #     was paid outside Quebec before a pay uses the maximum first.
  #   * Box I is QPIP insurable earnings, up to the maximum.
  #   * Box O is other income. With more than one kind its code is RZ, and each has a code RZ-.
  #   * For an employee who worked outside Quebec too, codes B-1, B-2 and G-2 have the CPP, the CPP2 and the
  #     pensionable earnings on those T4 slips.
  #
  # A `Pay` is the map of `PayrollCa.Rules.T4` with `income_a` (income for box A, `income'` in the Lean source),
  # `quebec_tax`, and `boxes`, `other_income` and `quebec_codes`: amounts by box, kind or code, as
  # `{name, amount}`.

  import PayrollCa.Arith, only: [round_div: 2]

  alias PayrollCa.Error
  alias PayrollCa.Rules.{Employer, Pier, T4}

  # Boxes that have their own amount in a pay.
  @spec box_names() :: [String.t()]
  def box_names, do: ~w(J K L M P Q R S T V W)

  # Taxable benefits, which are part of box A.
  @spec benefits() :: [String.t()]
  def benefits, do: ~w(J K L P V W)

  # Kinds of income in box O. CE is for payments to a corporation.
  @spec kinds() :: [String.t()]
  def kinds, do: ~w(CA CB CC CD RA RB RC RD RG RH RI RJ RK RL RM RN RO RP RQ RR RS RT RU RV RX)

  # Codes with an amount. B-1, B-2, G-2 and the RZ- codes are worked out here.
  @spec code_names() :: [String.t()]
  def code_names do
    ~w(A-1 A-2 A-3 A-4 A-5 A-7 A-9 A-10 A-11 A-12 A-13 D-1 D-2 D-3 G-1 G-3 K-1 L-2 L-3 L-4 L-7 L-8 L-9 L-10 O-2 O-3 O-4 R-1 V-1 201 211 235)
  end

  @spec amount([{String.t(), integer}], String.t()) :: integer
  def amount(xs, k), do: T4.amount(xs, k)

  # The total of each name over the pays, without those that are 0.
  @spec totals([String.t()], (map -> [{String.t(), integer}]), [map]) :: [{String.t(), integer}]
  def totals(names, f, pays) do
    for k <- names, x = T4.filled(pays |> Enum.map(&amount(f.(&1), k)) |> Enum.sum()), do: {k, x}
  end

  # Box G: the part of pensionable earnings that is under `top`, for the pays in Quebec.
  @spec box_g(map, integer, [map]) :: integer
  def box_g(e, top, pays) do
    T4.limit(e.ei.max_insurable, top, 0, 0, pays) |> Enum.filter(&(&1.place == :qc)) |> then(&T4.sum(fn x -> x.pi end, &1))
  end

  # A `Slip` is `%{a, ba, bb, c, d, e, f, g, h, i, n, o, code_o, boxes, codes}`. `nil` is blank. `boxes` has boxes
  # J to W.
  @spec slip(map, [map]) :: map
  def slip(e, pays) do
    here = Enum.filter(pays, &(&1.place == :qc))
    s = fn f -> T4.sum(f, here) end
    away = T4.limit(e.ei.max_insurable, e.cpp.yampe, 0, 0, pays) |> Enum.filter(&(&1.place != :qc))
    kinds = totals(kinds(), & &1.other_income, here)
    one = fn k, x -> if x == 0, do: [], else: [{k, x}] end

    %{
      a: T4.filled(s.(& &1.income_a)),
      ba: T4.filled(s.(& &1.c)),
      bb: T4.filled(s.(& &1.c2)),
      c: T4.filled(s.(& &1.ei)),
      d: T4.filled(s.(& &1.rpp)),
      e: T4.filled(s.(& &1.quebec_tax)),
      f: T4.filled(s.(& &1.dues)),
      g: box_g(e, if(s.(& &1.c2) == 0, do: e.cpp.ympe, else: e.cpp.yampe), pays),
      h: T4.filled(s.(& &1.qpip)),
      i: min(e.quebec.qpip_max_insurable, s.(& &1.ip)),
      n: T4.filled(s.(& &1.donations)),
      o: T4.filled(kinds |> Enum.map(&elem(&1, 1)) |> Enum.sum()),
      code_o:
        case kinds do
          [] -> nil
          [{k, _}] -> k
          _ -> "RZ"
        end,
      boxes: totals(box_names(), & &1.boxes, here),
      codes:
        totals(code_names(), & &1.quebec_codes, here) ++
          one.("B-1", T4.sum(& &1.c, away)) ++
          one.("B-2", T4.sum(& &1.c2, away)) ++
          one.("G-2", T4.sum(& &1.pi, away)) ++
          if(length(kinds) <= 1, do: [], else: Enum.map(kinds, fn {k, x} -> {"RZ-" <> k, x} end))
    }
  end

  # What a slip has of one kind of income in box O.
  @spec kind(String.t() | nil, integer | nil, [{String.t(), integer}], String.t()) :: integer
  def kind(code_o, o, codes, k), do: if(code_o == k, do: o || 0, else: amount(codes, "RZ-" <> k))

  # What is wrong with the amounts given for a slip, if anything.
  @spec problem(map) :: Error.t() | nil
  def problem(s) do
    box = &amount(s.boxes, &1)
    code = &amount(s.codes, &1)
    kind = &kind(s.code_o, s.o, s.codes, &1)
    a = s.a || 0
    in_a = benefits() |> Enum.map(box) |> Enum.sum()

    cond do
      box.("R") < code.("R-1") or code.("R-1") + kind.("RJ") + kind.("RN") < box.("R") ->
        wrong("R", "box R is code R-1 with any retiring allowance (RJ) and wage loss benefits (RN) on a reserve")

      a + code.("R-1") < in_a + box.("M") + box.("S") + box.("T") ->
        wrong("A", "boxes J, K, L, M, P, S, T, V and W are part of box A, so quebec_income must include them")

      a < code.("A-1") + code.("A-2") ->
        wrong("A-1", "codes A-1 and A-2 are part of box A")

      (s.d || 0) < code.("D-1") + code.("D-2") + code.("D-3") ->
        wrong("D", "codes D-1 to D-3 are part of box D, so pension_contributions must include them")

      code.("211") != 0 and (code.("211") != a or a != in_a) ->
        wrong("211", "code 211 is for a slip with only benefits in box A, and is the same amount")

      true ->
        nil
    end
  end

  defp wrong(name, message), do: Error.new(:rl1_amount, message, name)

  # The slip for a year of pays, or nothing if none was in Quebec.
  @spec calculate(integer, [map]) :: {:ok, map | nil} | {:error, Error.t()}
  def calculate(year, pays) do
    e = Pier.edition_of(year)

    cond do
      e == nil ->
        {:error, Pier.no_edition()}

      Enum.all?(pays, &(&1.place != :qc)) ->
        {:ok, nil}

      true ->
        s = slip(e, pays)
        if m = problem(s), do: {:error, m}, else: {:ok, s}
    end
  end

  # What is wrong with a pay in Quebec to a worker who is not an employee, if anything.
  @spec work_problem(integer, map) :: Error.t() | nil
  def work_problem(work, x) do
    cond do
      x.quebec_tax == 0 and x.other_income == [] -> nil
      work == 11 -> rl1_work("the RL-1 guide doesn't say how to report a placement agency's worker")
      Enum.any?(x.other_income, fn {k, _} -> k != "RD" and k != "RM" end) -> rl1_work("for a worker who is not an employee, box O has only RD and RM")
      x.other_income |> Enum.map(&elem(&1, 1)) |> Enum.sum() == 0 -> rl1_work("with Quebec tax, give the income in other_income")
      true -> nil
    end
  end

  defp rl1_work(message), do: Error.new(:rl1_work, message)

  # The slip for a worker who is not an employee. There is one if fees had Quebec tax withheld (RD) or there were
  # commissions (RM). QPIP earnings are on it only if there was a premium.
  @spec worker(integer, integer, [map]) :: {:ok, map | nil} | {:error, Error.t()}
  def worker(year, work, pays) do
    here = Enum.filter(pays, &(&1.place == :qc))

    cond do
      m = Enum.find_value(here, &work_problem(work, &1)) -> {:error, m}
      Enum.all?(here, &(&1.other_income == [])) -> {:ok, nil}
      true -> calculate(year, Enum.map(pays, fn x -> if x.qpip == 0, do: %{x | ip: 0}, else: x end))
    end
  end

  # The summary. An `Employer` is one employer's year, in cents: `year`; `a`, `ba`, `bb`, `h`, `i` and `e`, the
  # totals of those boxes of the RL-1 slips; `tax25` and `tax2`, Quebec tax on RL-25 slips, and on RL-2 and RL-32
  # slips; `paid_qpp`, `paid_qpip`, `paid_tax` and `paid_hsf`, lines 44, 45, 46 and 56; `payroll` (line 50.1),
  # `fund_pay` (line 51) and `training_pay` (line 71); `sector` and `relief`; `project`, line 52 with code 06;
  # `labour` (line 61) and `paid_labour`; `lower`, whether line 60.1 has a code; `training` and `carried`,
  # eligible training expenditures this year and from earlier years; and `certificate`.

  # The years whose guides we have.
  @spec summary_years() :: [integer]
  def summary_years, do: [2024, 2025, 2026]

  # The most that counts for one employee for labour standards (line 29 of form LE-39.0.2-V). It is the maximum
  # for workers' compensation in every year.
  @spec labour_max(integer) :: integer | nil
  def labour_max(2024), do: 9_400_000
  def labour_max(2025), do: 9_800_000
  def labour_max(2026), do: 10_300_000
  def labour_max(2027), do: 10_600_000
  def labour_max(_), do: nil

  # Line 33 of the form: each employee's pay, up to the maximum.
  @spec labour_pay(integer, [integer]) :: integer
  def labour_pay(top, pays), do: pays |> Enum.map(&min(&1, top)) |> Enum.sum()

  # The form's own steps: the total, less what the employees over the maximum have above it.
  @spec labour_form(integer, [integer]) :: integer
  def labour_form(top, pays) do
    over = Enum.filter(pays, &(top < &1))
    Enum.sum(pays) - (Enum.sum(over) - top * length(over))
  end

  # The contribution related to labour standards: 0.06%, or 0.05% in 2024 for public employers and daycare
  # centres (line 60.1).
  @spec labour_standards(boolean, integer) :: integer
  def labour_standards(lower, x), do: round_div(if(lower, do: 5, else: 6) * x, 10_000)

  # The payroll above which an employer must spend on training or pay.
  @spec training_threshold() :: integer
  def training_threshold, do: 200_000_000

  # Lines 71, 73 and 74, and what is left for later years.
  @spec training(integer, integer, integer) :: %{payroll: integer, required: integer, used: integer, left: integer}
  def training(payroll, spent, carried) do
    required = round_div(payroll, 100)
    used = min(required, spent + carried)
    %{payroll: payroll, required: required, used: used, left: spent + carried - used}
  end

  # Line 52: pay that has no contribution.
  @spec exempt_pay(:none | :half | :full, integer, integer) :: integer
  def exempt_pay(:none, project, _pay), do: project
  def exempt_pay(:half, _project, pay), do: round_div(pay, 2)
  def exempt_pay(:full, _project, pay), do: pay

  @spec summary(map) :: {:ok, map} | {:error, Error.t()}
  def summary(x) do
    e = Pier.edition_of(x.year)

    cond do
      x.year not in summary_years() ->
        {:error, Error.new(:rl1_summary_year, "the RL-1 summary is for 2024 to 2026 only")}

      x.lower and x.year != 2024 ->
        {:error, Error.new(:labour_standards_type, "labour_standards_type is for 2024 only")}

      e == nil ->
        {:error, Pier.no_edition()}

      x.relief != :none and x.year not in Employer.relief_years() ->
        {:error, Error.new(:health_fund_relief, "the health services fund exemption is for 2026 and 2027 only")}

      x.relief != :none and x.project != 0 ->
        {:error, Error.new(:investment_project, "for both health_fund_relief and investment_project_pay, the guide says to contact Revenu Québec")}

      x.fund_pay < x.project ->
        {:error, Error.new(:investment_project, "investment_project_pay is part of the pay for the health services fund")}

      true ->
        {:ok, lines(e, x)}
    end
  end

  defp lines(e, x) do
    line29 = round_div(e.quebec.qpip_employer_rate_per100000 * x.i, 100_000)
    line25 = 2 * x.ba + 2 * x.bb
    line30 = x.h + line29
    line35 = x.e + x.tax25
    line37 = line35 + x.tax2
    line38 = line25 + line30 + line37
    line47 = x.paid_qpp + x.paid_qpip + x.paid_tax
    line52 = exempt_pay(x.relief, x.project, x.fund_pay)
    # `hsfRateGuide`: the rate as the guide's formula gives it.
    rate = Employer.hsf_rate(e, x.sector, x.payroll)
    line55 = round_div(rate * (x.fund_pay - line52), 10_000)
    line63 = labour_standards(x.lower, x.labour)
    t = if x.certificate or x.training_pay <= training_threshold(), do: nil, else: training(x.training_pay, x.training, x.carried)
    line75 = if t, do: t.required - t.used, else: 0
    # An employer under the threshold can use this year's expenditures next year, but not older ones.
    carry = if x.certificate, do: nil, else: if(t, do: t.left, else: x.training)

    %{
      line21: x.ba,
      line22: x.ba,
      line23: x.bb,
      line24: x.bb,
      line25: line25,
      line28: x.h,
      line29: line29,
      line30: line30,
      line35: line35,
      line36: x.tax2,
      line37: line37,
      line38: line38,
      line47: line47,
      line48: line38 - line47,
      line51: x.fund_pay,
      line52: line52,
      code52:
        case x.relief do
          :full -> "01"
          :half -> "02"
          :none -> if x.project == 0, do: nil, else: "06"
        end,
      line53: x.fund_pay - line52,
      line54: rate,
      line55: line55,
      line57: line55 - x.paid_hsf,
      line63: line63,
      line65: line63 - x.paid_labour,
      line71: t && t.payroll,
      line73: t && t.required,
      line74: t && t.used,
      line75: line75,
      carry: carry,
      line80: line38 - line47 + (line55 - x.paid_hsf) + (line63 - x.paid_labour) + line75
    }
  end
end
