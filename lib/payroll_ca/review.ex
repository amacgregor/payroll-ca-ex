defmodule PayrollCa.Review do
  @moduledoc """
  The CRA's yearly review of the CPP and EI on a T4 slip.

  After the T4 slips are filed, the CRA compares the CPP and EI on each one with what the earnings on it require.
  It calls this the Pensionable and Insurable Earnings Review (PIER). The employer owes both shares of a
  shortfall. This module makes the same comparison, so that you can find a shortfall before you file.

      iex> # An employee who turned 18 in June 2025: 6 pensionable months, and 13 of the year's 26 pays.
      iex> {:ok, r} =
      ...>   PayrollCa.Review.Slip.new(2025, :on, pensionable_months: 6, pay_periods: 26, pensionable_pays: 13, cpp: 66_937, pensionable_earnings: 1_300_000)
      ...>   |> PayrollCa.Review.review()
      iex> {r.cpp_required, r.cpp_short, r.cpp_over}
      {66_938, 1, 0}
      iex> # The employer owes the employee's cent and its own.
      iex> r.owed
      2

  ## What the review requires

    * CPP: the pensionable earnings, less the basic exemption for one pay times the number of pays with
      pensionable earnings, times the rate. With a pay in every period of the year, the exemption is the year's.
    * CPP2: the part of the pensionable earnings above the year's maximum, times its rate.
    * EI: the insurable earnings times the rate.

  Each is at most the year's maximum. With fewer than 12 pensionable months, the CPP maximums are multiplied by
  months / 12. Being hired during the year does not change the months.

  A correct year can come out a few cents short or over, because each pay rounds to the cent. The exemption for
  one pay also drops a fraction of a cent. A shortfall from correct deductions is at most half a cent for each
  pay, and half a cent.

  A slip for Quebec is checked for EI only. QPP goes to Revenu Québec.

  ## Refusals

  `review/1` gives `{:error, %PayrollCa.Error{}}` with one of these codes:

    * `:negative`: an amount is negative. `field` is the name of the field, such as `:insurable_earnings`.
    * `:no_edition`: no edition on file for the calendar year.
    * `:pensionable_months`: `pensionable_months` is over 12.
    * `:pensionable_earnings`: pensionable earnings with `pensionable_months` of 0, or with `pensionable_pays`
      of 0.
    * `:pensionable_pays`: only one of `pay_periods` and `pensionable_pays` is given, or neither is given for
      pensionable earnings with fewer than 12 `pensionable_months`.
    * `:pay_periods`: `pay_periods` is 0.
    * `:not_in_quebec`: a field for CPP on a slip for Quebec. `field` is the name of the field, such as
      `:pensionable_earnings`.

  A value of the wrong type, such as a fraction for an amount or a place that is not a province, raises
  `ArgumentError`.
  """

  alias PayrollCa.Error
  alias PayrollCa.Review.{Result, Slip}
  alias PayrollCa.Rules.Pier

  @places [:ab, :bc, :mb, :nb, :nl, :ns, :nt, :nu, :on, :pe, :qc, :sk, :yt]

  @amounts [:pensionable_months, :pay_periods, :pensionable_pays, :cpp, :cpp2, :pensionable_earnings, :ei, :insurable_earnings, :ei_multiple]

  # The first six of `@amounts` are for CPP, with the value that is the same as none.
  @for_cpp [pensionable_months: 12, pay_periods: nil, pensionable_pays: nil, cpp: 0, cpp2: 0, pensionable_earnings: 0]

  @doc """
  What the earnings on the slip require, and how far the slip is from it.

      iex> {:ok, r} =
      ...>   PayrollCa.Review.Slip.new(2027, :on, cpp: 300_000, pensionable_earnings: 6_500_000, ei: 100_000, insurable_earnings: 6_500_000)
      ...>   |> PayrollCa.Review.review()
      iex> {r.cpp_required, r.cpp_short, r.cpp_over}
      {353_625, 53_625, 0}
      iex> {r.ei_required, r.ei_short, r.owed}
      {106_600, 6_600, 123_090}

      iex> # A slip for Quebec is checked for EI only, at Quebec's rate.
      iex> {:ok, r} = PayrollCa.Review.Slip.new(2026, :qc, ei: 32_637, insurable_earnings: 2_510_490) |> PayrollCa.Review.review()
      iex> {r.cpp_required, r.ei_required, r.ei_over, r.owed}
      {nil, 32_636, 1, 0}

      iex> {:error, error} = PayrollCa.Review.Slip.new(2027, :qc, pensionable_earnings: 100) |> PayrollCa.Review.review()
      iex> {error.code, error.field}
      {:not_in_quebec, :pensionable_earnings}
  """
  @spec review(Slip.t()) :: {:ok, Result.t()} | {:error, Error.t()}
  def review(%Slip{} = s) do
    if not is_integer(s.year), do: raise(ArgumentError, "year must be an integer, got: #{inspect(s.year)}")
    if s.place not in @places, do: raise(ArgumentError, "place must be one of #{inspect(@places)}, got: #{inspect(s.place)}")

    Enum.each(@amounts, fn name ->
      v = Map.fetch!(s, name)
      optional = name in [:pay_periods, :pensionable_pays]
      if not (is_integer(v) or (optional and v == nil)), do: raise(ArgumentError, "#{name} must be an integer, got: #{inspect(v)}")
    end)

    quebec = s.place == :qc
    negative = Enum.find(@amounts, &((Map.fetch!(s, &1) || 0) < 0))
    for_cpp = Enum.find(@for_cpp, fn {name, none} -> Map.fetch!(s, name) != none end)

    cond do
      negative != nil ->
        {:error, Error.negative(negative)}

      quebec and for_cpp != nil ->
        name = elem(for_cpp, 0)
        {:error, Error.new(:not_in_quebec, "#{name} is for CPP, which Quebec does not have", name)}

      s.pay_periods == nil != (s.pensionable_pays == nil) ->
        {:error, pensionable_pays()}

      s.pensionable_months < 12 and s.pensionable_earnings != 0 and s.pensionable_pays == nil ->
        {:error, pensionable_pays()}

      s.pensionable_pays == 0 and s.pay_periods != 0 and s.pensionable_earnings != 0 ->
        {:error, Pier.pensionable_earnings()}

      true ->
        rule = %{
          year: s.year,
          quebec: quebec,
          pm: s.pensionable_months,
          p: s.pay_periods || 1,
          n: s.pensionable_pays || 1,
          box16: s.cpp,
          box16a: s.cpp2,
          box18: s.ei,
          box24: s.insurable_earnings,
          box26: s.pensionable_earnings,
          er: s.ei_multiple
        }

        with {:ok, x} <- Pier.check(rule), do: {:ok, Result.of(x)}
    end
  end

  @doc """
  The same as `review/1`, but it gives the result alone and raises the `PayrollCa.Error` of a refusal.

      iex> PayrollCa.Review.review!(PayrollCa.Review.Slip.new(2026, :ab, pensionable_earnings: 9_000_000, cpp: 423_045)).cpp2_short
      41_600
  """
  @spec review!(Slip.t()) :: Result.t()
  def review!(%Slip{} = slip) do
    case review(slip) do
      {:ok, result} -> result
      {:error, error} -> raise error
    end
  end

  defp pensionable_pays do
    Error.new(:pensionable_pays, "pay_periods and pensionable_pays are given together; with fewer than 12 pensionable months, give them")
  end
end
