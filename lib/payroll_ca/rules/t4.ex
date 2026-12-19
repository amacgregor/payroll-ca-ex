defmodule PayrollCa.Rules.T4 do
  @moduledoc false
  # T4 slips from a year of pays, and the T4 Summary: `TaxLean/T4.lean`.
  #
  # Adds up what one employer paid one employee and withheld in a calendar year:
  #
  #   * One slip for each province of employment.
  #   * Boxes 24 (EI) and 26 (CPP or QPP) have earnings up to the year's maximum. The slips share it, and the
  #     earliest pays use it first. For box 26 it is the second CPP maximum.
  #   * Box 22 is income tax without Quebec's.
  #   * Box 56 (QPIP) is blank if it is the same as box 14 or over the maximum.
  #   * A box with nothing in it is blank, but 24 and 26, and 56 in Quebec, show 0.
  #   * Box 28 marks CPP or QPP, EI and QPIP exempt if no pay was subject to it.
  #   * Box 52 is the pension adjustment, divided between the slips by income.
  #
  # Then it makes CRA's yearly check (`pier.ex`). The check for Quebec is for EI only.
  #
  # A `Pay` is a map: `place`, `income` (employment income for box 14), `pi`, `ie` and `ip` (pensionable, EI
  # insurable and QPIP insurable earnings), `tax` (income tax without Quebec's), `c`, `c2`, `ei`, `qpip`, `rpp`,
  # `dues`, `donations`, `alone` (a bonus or retroactive increase paid on its own), `pensionable`, `insurable` and
  # `eligible` (whether there were such earnings, which the maximums do not change) and `codes`, the amounts for
  # "Other information" as `{code, amount}`. `PayrollCa.Rules.Rl1` adds its own keys to the same map.
  #
  # A `Year` is `%{year, p, pm, er, pays, kept, plans, died, work, dental}`. A `Slip` is a map of its boxes, where
  # `nil` is blank.

  import PayrollCa.Arith, only: [round_div: 2]

  alias PayrollCa.Error
  alias PayrollCa.Rules.{Deduction, Pension, Pier, SelfEmployed}

  # The amount for one code.
  @spec code(map, integer) :: integer
  def code(x, c), do: amount(x.codes, c)

  @spec amount([{term, integer}], term) :: integer
  def amount(xs, k), do: xs |> Enum.filter(&(elem(&1, 0) == k)) |> Enum.map(&elem(&1, 1)) |> Enum.sum()

  # Amounts that are in box 14 too.
  @spec in_box14() :: [integer]
  def in_box14, do: [30, 32, 34, 36, 38, 40, 42, 43, 90]

  # Amounts that are not in box 14, or in box 20 (74, 75, 94) or 44 (95).
  @spec apart() :: [integer]
  def apart, do: [31, 33, 39, 41, 66, 67, 69, 71, 74, 75, 77, 85, 86, 87, 91, 92, 94, 95]

  # Every code that a slip can have here. 96 is in box 14, in code 71, or in both.
  @spec codes() :: [integer]
  def codes, do: in_box14() ++ apart() ++ [96] ++ SelfEmployed.all()

  # What is left of a maximum for an amount.
  @spec room(integer, integer, integer) :: integer
  def room(top, used, amount), do: max(0, min(amount, top - used))

  # Cuts insurable and pensionable earnings at the year's maximums, in the order of the pays.
  @spec limit(integer, integer, integer, integer, [map]) :: [map]
  def limit(_top_e, _top_p, _e, _p, []), do: []

  def limit(top_e, top_p, e, p, [x | rest]) do
    {ie, pi} = {room(top_e, e, x.ie), room(top_p, p, x.pi)}
    [%{x | ie: ie, pi: pi} | limit(top_e, top_p, e + ie, p + pi, rest)]
  end

  # One group for each province: `{place, pays}`. As in the Lean source, the pays of a group are in reverse
  # order, and only their totals are used.
  @spec insert(map, [{atom, [map]}]) :: [{atom, [map]}]
  def insert(x, []), do: [{x.place, [x]}]
  def insert(x, [{place, pays} | rest]) when place == x.place, do: [{place, [x | pays]} | rest]
  def insert(x, [g | rest]), do: [g | insert(x, rest)]

  @spec groups([map]) :: [{atom, [map]}]
  def groups(pays), do: Enum.reduce(pays, [], &insert/2)

  @spec sum((map -> integer), [map]) :: integer
  def sum(f, pays), do: pays |> Enum.map(f) |> Enum.sum()

  @spec filled(integer) :: integer | nil
  def filled(0), do: nil
  def filled(x), do: x

  # What is wrong with the codes on a slip, if anything. `box14` and `box20` are its amounts, and `c` gives the
  # amount of a code.
  @spec code_problem(integer, atom, integer, integer, (integer -> integer)) :: Error.t() | nil
  def code_problem(year, place, box14, box20, c) do
    part = Enum.find(in_box14(), &(box14 < c.(&1)))

    cond do
      part != nil ->
        wrong_code(part, "code #{part} is part of box 14, so employment_income must include it")

      box14 + c.(71) < c.(96) ->
        wrong_code(96, "code 96 is part of box 14 or code 71")

      c.(32) < c.(33) ->
        wrong_code(33, "code 33 is part of code 32")

      c.(38) < c.(39) + c.(41) ->
        wrong_code(38, "codes 39 and 41 are part of code 38")

      c.(90) < c.(91) + c.(92) ->
        wrong_code(90, "codes 91 and 92 are part of code 90")

      box20 < c.(74) + c.(75) ->
        wrong_code(74, "codes 74 and 75 are part of box 20, so pension_contributions must include them")

      100_000 < c.(87) ->
        wrong_code(87, "code 87 is at most $1,000")

      c.(90) != 0 and year != 2024 and year != 2025 ->
        wrong_code(90, "codes 90 to 92 are for 2024 and 2025 only")

      c.(96) != 0 and (year < 2026 or 2030 < year) ->
        wrong_code(96, "code 96 is for 2026 to 2030 only")

      c.(96) != 0 and place in [:bc, :nl, :nt] ->
        wrong_code(96, "code 96 is not for British Columbia, Newfoundland and Labrador or the Northwest Territories")

      true ->
        nil
    end
  end

  defp wrong_code(code, message), do: Error.new(:code, message, code)

  # Box 28: the marks for CPP or QPP, EI and QPIP. `kept` is whether the employee filed form CPT30, or has work
  # in types C to O of form CPT20: then CPP is not marked. Nor is it for a slip with only retiring allowances.
  # With a code in box 29 it is marked unless there is CPP.
  @spec marks(boolean, integer | nil, {atom, [map]}) :: [String.t()]
  def marks(kept, work, {place, pays}) do
    none = fn f -> Enum.all?(pays, &(not f.(&1))) end
    only_retiring = Enum.all?(pays, fn x -> x.income == 0 and Enum.all?(x.codes, &(elem(&1, 0) in [66, 67, 69])) end)

    cpp = none.(& &1.pensionable) and sum(& &1.c, pays) == 0 and sum(& &1.c2, pays) == 0 and (work != nil or (not kept and not only_retiring))
    ei = none.(& &1.insurable) and sum(& &1.ei, pays) == 0
    qpip = place == :qc and none.(& &1.eligible) and sum(& &1.qpip, pays) == 0
    if(cpp, do: ["CPP"], else: []) ++ if(ei, do: ["EI"], else: []) ++ if(qpip, do: ["QPIP"], else: [])
  end

  @spec slip(map, boolean, integer | nil, integer | nil, {atom, [map]}) :: map
  def slip(e, kept, work, dental, {place, pays} = g) do
    s = fn f -> sum(f, pays) end
    quebec = place == :qc
    in_quebec = fn x -> if quebec, do: x end
    outside = fn x -> if quebec, do: nil, else: x end
    ip = s.(& &1.ip)

    %{
      box10: place,
      box14: filled(s.(& &1.income)),
      box16: outside.(filled(s.(& &1.c))),
      box16a: outside.(filled(s.(& &1.c2))),
      box17: in_quebec.(filled(s.(& &1.c))),
      box17a: in_quebec.(filled(s.(& &1.c2))),
      box18: filled(s.(& &1.ei)),
      box20: filled(s.(& &1.rpp)),
      box22: filled(s.(& &1.tax)),
      box24: s.(& &1.ie),
      box26: s.(& &1.pi),
      box44: filled(s.(& &1.dues)),
      box46: filled(s.(& &1.donations)),
      box55: in_quebec.(filled(s.(& &1.qpip))),
      box56: in_quebec.(if(ip != 0 and (ip == s.(& &1.income) or e.quebec.qpip_max_insurable < ip), do: nil, else: ip)),
      exempt: marks(kept, work, g),
      box52: nil,
      other: for(c <- Enum.sort(codes()), x = filled(s.(&code(&1, c))), do: {c, x}),
      box29: work,
      box45: dental
    }
  end

  # What is wrong with a pay for the code in box 29, if anything.
  @spec work_problem(integer | nil, map) :: Error.t() | nil
  def work_problem(nil, x) do
    case Enum.find(x.codes, &(elem(&1, 0) in SelfEmployed.all())) do
      nil -> nil
      {c, _} -> Error.new(:code_not_for_work, "code #{c} is for self-employed workers", c)
    end
  end

  def work_problem(w, x) do
    other = Enum.find(x.codes, fn {c, _} -> c in SelfEmployed.all() and c not in SelfEmployed.codes_for(w) end)

    cond do
      other != nil ->
        Error.new(:code_not_for_work, "code #{elem(other, 0)} is not for this work", elem(other, 0))

      w in SelfEmployed.not_employees() and x.income != 0 ->
        Error.new(
          :work_income,
          "for a worker who is not an employee, box 14 is blank: give the income in other_information, and employment_income as 0"
        )

      w in [12, 13, 17] and (x.pi != 0 or x.c != 0 or x.c2 != 0) ->
        Error.new(:work_cpp, "CPP is not withheld for a self-employed driver, barber, hairdresser or fisher")

      true ->
        nil
    end
  end

  # The part of the pays outside Quebec that is above `top`, when `p` was paid before them.
  @spec above(integer, integer, [map]) :: integer
  def above(_top, _p, []), do: 0

  def above(top, p, [x | rest]) do
    if(x.place == :qc, do: 0, else: p + x.pi - min(p + x.pi, max(p, top))) + above(top, p + x.pi, rest)
  end

  # The check of CPP outside Quebec, for an employee who worked in Quebec too.
  @spec both_cpp(map, map, [map], [map], [map], integer) :: {Pier.line(), Pier.line()}
  def both_cpp(e, y, pays, inside, outside, n) do
    {Pier.line(Pier.cpp_with(e, y.pm, Pier.exemption(e, y.p, n), sum(& &1.pi, outside), sum(& &1.c, inside)), sum(& &1.c, outside)),
     Pier.line(Pier.cpp2_with(e, y.pm, above(Deduction.prorate(e.cpp.ympe, y.pm), 0, pays), sum(& &1.c2, inside)), sum(& &1.c2, outside))}
  end

  # The slips, and CRA's check of them.
  @spec calculate(map) :: {:ok, {[map], Pier.output()}} | {:error, Error.t()}
  def calculate(y) do
    e = Pier.edition_of(y.year)

    cond do
      e == nil -> {:error, Pier.no_edition()}
      y.pays == [] -> {:error, Error.new(:no_pays, "pays must not be empty")}
      problem = Enum.find_value(y.pays, &work_problem(y.work, &1)) -> {:error, problem}
      true -> with_edition(e, y)
    end
  end

  defp with_edition(e, y) do
    pays = limit(e.ei.max_insurable, e.cpp.yampe, 0, 0, y.pays)
    {inside, outside} = Enum.split_with(pays, &(&1.place == :qc))
    count = fn xs -> Enum.count(xs, &(0 < &1.pi and not &1.alone)) end

    check = fn quebec, xs ->
      Pier.check(%{
        year: y.year,
        quebec: quebec,
        pm: y.pm,
        p: y.p,
        er: y.er,
        n: count.(xs),
        box16: sum(& &1.c, xs),
        box16a: sum(& &1.c2, xs),
        box18: sum(& &1.ei, xs),
        box24: sum(& &1.ie, xs),
        box26: sum(& &1.pi, xs)
      })
    end

    # The check for Quebec is for EI only.
    with {:ok, a} <- check.(false, outside),
         {:ok, b} <- check.(true, Enum.map(inside, &%{&1 | pi: 0})) do
      ei = %{required: a.ei.required + b.ei.required, short: a.ei.short + b.ei.short, over: a.ei.over + b.ei.over}
      ei_owed = fn l -> l.short + round_div(y.er * l.short, 10_000) end

      cpp =
        cond do
          inside == [] -> a.cpp
          outside == [] -> nil
          true -> both_cpp(e, y, pays, inside, outside, count.(outside))
        end

      cpp_owed = if cpp == nil, do: 0, else: 2 * (elem(cpp, 0).short + elem(cpp, 1).short)
      out = %{cpp: cpp, ei: ei, owed: cpp_owed + ei_owed.(a.ei) + ei_owed.(b.ei)}
      slips = pays |> groups() |> Enum.map(&slip(e, y.kept, y.work, y.dental, &1))
      problem = Enum.find_value(slips, fn s -> code_problem(y.year, s.box10, s.box14 || 0, s.box20 || 0, &amount(s.other, &1)) end)
      limit = Pension.benefit_limit(y.year)
      offsets = y.plans |> Enum.map(&offset/1) |> Enum.sum()

      cond do
        problem != nil ->
          {:error, problem}

        limit == nil ->
          {:error, Error.new(:no_edition, "no pension limit on file for that year")}

        60_000 < offsets ->
          {:error, Error.new(:plan_offsets, "the offsets of the plans add up to more than $600")}

        true ->
          pa = if y.died, do: 0, else: Pension.adjustment(limit, y.plans)
          weights = Enum.map(slips, &(&1.box14 || 0))
          total = Enum.sum(weights)
          parts = if total == 0, do: [pa | tl(weights)], else: Pension.shares(pa, total, 0, weights)
          {:ok, {Enum.zip_with(slips, parts, fn s, p -> %{s | box52: filled(p)} end), out}}
      end
    end
  end

  defp offset({:defined_benefit, _benefit, offset}), do: offset
  defp offset(_plan), do: 0

  # The T4 Summary. An `Account` is the totals of one payroll account's slips, and what was sent to CRA for the
  # year: `%{box16, box16a, box18, box22, paid, er}`. The lines that are worked out are `line27`, `line27a`,
  # `line19`, `line80`, `line84` (the overpayment) and `line86` (the balance due). QPP is not in them.
  @spec summary(map) :: map
  def summary(x) do
    line19 = round_div(x.er * x.box18, 10_000)
    line80 = 2 * x.box16 + 2 * x.box16a + x.box18 + line19 + x.box22

    %{
      line27: x.box16,
      line27a: x.box16a,
      line19: line19,
      line80: line80,
      line84: if(line80 < x.paid, do: x.paid - line80),
      line86: if(x.paid < line80, do: line80 - x.paid)
    }
  end
end
