defmodule PayrollCa.Rules.Pier do
  @moduledoc false
  # CRA's yearly check of CPP and EI, the Pensionable and Insurable Earnings Review: `TaxLean/Pier.lean`.
  #
  # The review compares the CPP and EI on each T4 slip with what the earnings on it require:
  #
  #   * CPP: box 26 less the basic exemption for one pay times the number of pays with pensionable earnings,
  #     times the rate. For every pay of the year, or more, the exemption is the year's.
  #   * CPP2: the part of box 26 above the maximum pensionable earnings, times its rate.
  #   * EI: box 24 times the rate.
  #
  # Each is at most the year's maximum. With fewer than 12 pensionable months the CPP maximums are multiplied by
  # months / 12. The employer owes both shares of a shortfall. Quebec's slips are checked for EI only.
  #
  # A `Slip` is `%{year, quebec, pm, p, n, box16, box16a, box18, box24, box26, er}`. A `Line` is
  # `%{required, short, over}`. An `Output` is `%{cpp, ei, owed}`, where `cpp` is `{line, line}` for CPP and CPP2,
  # or `nil` for Quebec.

  import PayrollCa.Arith, only: [round_div: 2]
  import PayrollCa.Rules.Deduction, only: [cpp_exemption: 2, less_other: 3, prorate: 2]

  alias PayrollCa.Error

  @type line :: %{required: integer, short: integer, over: integer}
  @type output :: %{cpp: {line, line} | nil, ei: line, owed: integer}

  # The first edition of a year: `editions.find? (·.effective.year == year)`. Both editions of a year have the
  # same amounts for the yearly rules (`one_per_year`).
  @spec edition_of(integer) :: PayrollCa.Edition.t() | nil
  def edition_of(year), do: Enum.find(PayrollCa.Edition.all(), &(&1.effective.year == year))

  @spec no_edition() :: Error.t()
  def no_edition, do: Error.new(:no_edition, "no edition on file for that year")

  # The basic exemption for `n` pays, in a year of `p`.
  @spec exemption(map, integer, integer) :: integer
  def exemption(e, p, n), do: if(p <= n, do: e.cpp.exemption, else: n * cpp_exemption(e, p))

  # CPP that the pensionable earnings in box 26 require. `pm` is pensionable months, and `ex` the exemption.
  @spec cpp(map, integer, integer, integer) :: integer
  def cpp(e, pm, ex, box26), do: min(prorate(e.cpp.max_total, pm), max(0, round_div(e.cpp.rate * (box26 - ex), 10_000)))

  # CPP2 that they require.
  @spec cpp2(map, integer, integer) :: integer
  def cpp2(e, pm, box26) do
    min(prorate(e.cpp.max2, pm), max(0, round_div(e.cpp.rate2 * (box26 - prorate(e.cpp.ympe, pm)), 10_000)))
  end

  # EI that the insurable earnings in box 24 require.
  @spec ei(map, integer) :: integer
  def ei(e, box24), do: min(e.ei.max_premium, max(0, round_div(e.ei.rate * box24, 10_000)))

  # CPP required outside Quebec, with `dq` of QPP in the year.
  @spec cpp_with(map, integer, integer, integer, integer) :: integer
  def cpp_with(e, pm, ex, box26, dq) do
    min(max(0, less_other(e, prorate(e.cpp.max_total, pm), dq)), max(0, round_div(e.cpp.rate * (box26 - ex), 10_000)))
  end

  # CPP2 required outside Quebec. `above` is the pay there above the maximum pensionable earnings, and `d2q` the
  # QPP2 in the year.
  @spec cpp2_with(map, integer, integer, integer) :: integer
  def cpp2_with(e, pm, above, d2q), do: min(max(0, prorate(e.cpp.max2, pm) - d2q), max(0, round_div(e.cpp.rate2 * above, 10_000)))

  # One contribution: what is required, and how far the slip is below or above it.
  @spec line(integer, integer) :: line
  def line(required, reported), do: %{required: required, short: max(0, required - reported), over: max(0, reported - required)}

  @spec check(map) :: {:ok, output} | {:error, Error.t()}
  def check(s) do
    e = edition_of(s.year)

    cond do
      e == nil ->
        {:error, no_edition()}

      s.pm < 0 or 12 < s.pm ->
        {:error, Error.new(:pensionable_months, "pensionable_months must be from 0 to 12")}

      s.pm == 0 and s.box26 != 0 ->
        {:error, pensionable_earnings()}

      s.p <= 0 ->
        {:error, Error.new(:pay_periods, "pay_periods must be at least 1")}

      true ->
        e = if s.quebec, do: PayrollCa.Rules.Quebec.for_quebec(e), else: e
        c = line(cpp(e, s.pm, exemption(e, s.p, s.n), s.box26), s.box16)
        c2 = line(cpp2(e, s.pm, s.box26), s.box16a)
        i = line(ei(e, s.box24), s.box18)
        pension = if s.quebec, do: 0, else: 2 * (c.short + c2.short)
        {:ok, %{cpp: if(s.quebec, do: nil, else: {c, c2}), ei: i, owed: pension + i.short + round_div(s.er * i.short, 10_000)}}
    end
  end

  @spec pensionable_earnings() :: Error.t()
  def pensionable_earnings do
    Error.new(:pensionable_earnings, "with no pensionable months or no pensionable pays, pensionable earnings must be 0")
  end
end
