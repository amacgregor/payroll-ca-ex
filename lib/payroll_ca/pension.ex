defmodule PayrollCa.Pension do
  @moduledoc """
  Pension adjustments and past service pension adjustments.

  `PayrollCa.Pension.Plan` is one of an employer's pension plans with an employee's year in it. The pension
  adjustment of a T4 slip is worked out from it.

  `PayrollCa.Pension.PastService` is a past service pension adjustment (PSPA), from CRA's guide T4104. A defined
  benefit plan has one when it gives an employee better benefits for past years. The plan's administrator reports
  it, and it lowers the employee's RRSP room.

      iex> # In 2027 a plan raises the benefit earned in 2023 from $1,000.00 to $1,500.00 a year.
      iex> {:ok, p} = PayrollCa.Pension.PastService.new(2027, years: [{2023, 100_000, 150_000}]) |> PayrollCa.Pension.calculate()
      iex> {p.credits_before, p.credits_after, p.adjustment}
      {840_000, 1_290_000, 450_000}

    * The pension credit of each past year is worked out with the benefits before the event and after it. Both
      use the benefit limit of the year of the event.
    * The method `:basic`: the credits after, less those before, less qualifying transfers, plus excess money
      purchase transfers.
    * The method `:modified` is for a transfer between defined benefit plans, or a membership that ended before
      1997.
    * The method `:individual` is for an individual pension plan. It compares the basic method with the
      employee's other savings.

  With the employee's RRSP room, the result also says whether CRA can certify the adjustment. CRA does if the
  adjustment is at most $8,000 more than the room.

  Money is in cents.

  ## Refusals

  `calculate/1` gives `{:error, %PayrollCa.Error{}}` with one of these codes:

    * `:negative`: an amount is negative. `field` is the name of the field, such as `:transfers`. For a past
      year it is `:"years.benefit_before"` or `:"years.benefit_after"`.
    * `:pension_limit_year`: no pension limit on file for the `year` of the event.
    * `:no_past_years`: `years` is empty.
    * `:past_year`: a past year is before 1995, or after the year of the event.
    * `:past_year_twice`: a past year is given twice.
    * `:not_for_method`: an amount belongs to another method. `field` is the name of the field, such as
      `:benefits_paid`.
    * `:needs_unused_room`: an amount is only for CRA's certification, and `unused_room` is not given. `field` is
      the name of the field.
    * `:individual_plan_needs`: an individual pension plan lacks an amount that it needs. `field` is the name of
      the field, such as `:age`.
    * `:individual_plan_age`: `age` for an individual pension plan is under 19.

  A value of the wrong type, such as a fraction for an amount or a method that does not exist, raises
  `ArgumentError`.
  """

  alias PayrollCa.Error
  alias PayrollCa.Pension.{Certification, PastService, PastServiceAdjustment, PastYear}
  alias PayrollCa.Rules.Pension, as: PensionRules
  alias PayrollCa.Rules.Pspa

  # Every amount but the room is zero or more.
  @amounts [
    :transfers,
    :excess_transfers,
    :non_vested_credit,
    :benefits_paid,
    :other_assets,
    :service_years,
    :age,
    :liability,
    :accumulated_adjustments,
    :qualifying_withdrawals,
    :adjustment_reversal
  ]

  # Each method has its own amounts, and refuses the others'.
  @own [
    transfers: [:basic, :modified],
    excess_transfers: [:basic],
    non_vested_credit: [:modified],
    benefits_paid: [:modified],
    other_assets: [:individual],
    service_years: [:individual],
    age: [:individual],
    liability: [:individual]
  ]

  @with_room [:accumulated_adjustments, :qualifying_withdrawals, :adjustment_reversal]

  @doc """
  The past service pension adjustment of one event.

      iex> alias PayrollCa.Pension.PastService
      iex> # An individual pension plan set up in 2026, for the years 2020 to 2025.
      iex> years = for year <- 2020..2025, do: {year, 0, 300_000}
      iex> event = PastService.new(2026, years: years, method: :individual, other_assets: 30_000_000, service_years: 6, age: 50, liability: 25_000_000, unused_room: 2_000_000)
      iex> {:ok, p} = PayrollCa.Pension.calculate(event)
      iex> {p.adjustment, p.required_transfer}
      {2_800_000, 13_040_000}
      iex> p.certification
      %PayrollCa.Pension.Certification{maximum: 2_800_000, certified: true, withdrawal_needed: 0}

      iex> {:error, error} = PayrollCa.Pension.PastService.new(2027, years: [{2023, 0, 100_000}], benefits_paid: 0) |> PayrollCa.Pension.calculate()
      iex> {error.code, error.field}
      {:not_for_method, :benefits_paid}
  """
  @spec calculate(PastService.t()) :: {:ok, PastServiceAdjustment.t()} | {:error, Error.t()}
  def calculate(%PastService{} = e) do
    check_types!(e)
    given = PastYear.cast_all(e.years)

    with :ok <- check_negative(e),
         {:ok, limit} <- limit(e.year),
         {:ok, years} <- past_years(given, e.year),
         :ok <- check_method(e),
         {:ok, room} <- room(e) do
      after_ = Pspa.credits(limit, & &1.after, years)
      before = Pspa.credits(limit, & &1.before, years)

      with {:ok, adjustment, required_transfer} <- adjustment(e, after_, before, room) do
        {:ok,
         %PastServiceAdjustment{
           credits_after: after_,
           credits_before: before,
           adjustment: adjustment,
           required_transfer: required_transfer,
           certification: certification(room, adjustment)
         }}
      end
    end
  end

  @doc """
  The same as `calculate/1`, but it gives the result alone and raises the `PayrollCa.Error` of a refusal.

      iex> PayrollCa.Pension.calculate!(PayrollCa.Pension.PastService.new(2027, years: [{2023, 42_000, 62_000}])).adjustment
      180_000
  """
  @spec calculate!(PastService.t()) :: PastServiceAdjustment.t()
  def calculate!(%PastService{} = event) do
    case calculate(event) do
      {:ok, adjustment} -> adjustment
      {:error, error} -> raise error
    end
  end

  defp check_types!(e) do
    if not is_integer(e.year), do: raise(ArgumentError, "year must be an integer, got: #{inspect(e.year)}")

    if e.method not in [:basic, :modified, :individual],
      do: raise(ArgumentError, "method must be :basic, :modified or :individual, got: #{inspect(e.method)}")

    Enum.each([:unused_room | @amounts], fn name ->
      v = Map.fetch!(e, name)
      if v != nil and not is_integer(v), do: raise(ArgumentError, "#{name} must be an integer or nil, got: #{inspect(v)}")
    end)
  end

  defp check_negative(e) do
    case Enum.find(@amounts, &((Map.fetch!(e, &1) || 0) < 0)) do
      nil -> :ok
      name -> {:error, Error.negative(name)}
    end
  end

  defp limit(year) do
    case PensionRules.benefit_limit(year) do
      nil -> {:error, Error.new(:pension_limit_year, "no pension limit on file for that year")}
      limit -> {:ok, limit}
    end
  end

  defp past_years([], _event), do: {:error, Error.new(:no_past_years, "years must not be empty")}
  defp past_years(given, event), do: past_years(given, event, [])

  defp past_years([], _event, done), do: {:ok, Enum.reverse(done)}

  defp past_years([y | rest], event, done) do
    cond do
      y.benefit_before < 0 -> {:error, Error.negative(:"years.benefit_before")}
      y.benefit_after < 0 -> {:error, Error.negative(:"years.benefit_after")}
      y.year < 1995 or event < y.year -> {:error, Error.new(:past_year, "a past year must be from 1995 to the year of the event")}
      Enum.any?(done, &(&1.year == y.year)) -> {:error, Error.new(:past_year_twice, "a past year is given twice")}
      true -> past_years(rest, event, [%{year: y.year, before: y.benefit_before, after: y.benefit_after} | done])
    end
  end

  defp check_method(e) do
    case Enum.find(@own, fn {name, methods} -> Map.fetch!(e, name) != nil and e.method not in methods end) do
      nil -> :ok
      {name, _} -> {:error, Error.new(:not_for_method, "#{name} is not for that method", name)}
    end
  end

  defp room(%PastService{unused_room: nil} = e) do
    case Enum.find(@with_room, &(Map.fetch!(e, &1) != nil)) do
      nil -> {:ok, nil}
      name -> {:error, Error.new(:needs_unused_room, "#{name} needs unused_room", name)}
    end
  end

  defp room(%PastService{} = e) do
    {:ok,
     %{
       unused: e.unused_room,
       accumulated: e.accumulated_adjustments || 0,
       withdrawals: e.qualifying_withdrawals || 0,
       reversal: e.adjustment_reversal || 0
     }}
  end

  defp adjustment(%PastService{method: :individual} = e, after_, before, room) do
    with {:ok, r} <- need(:unused_room, room),
         {:ok, age} <- need(:age, e.age),
         :ok <- if(age < 19, do: {:error, Error.new(:individual_plan_age, "age must be 19 or more")}, else: :ok),
         {:ok, assets} <- need(:other_assets, e.other_assets),
         {:ok, service} <- need(:service_years, e.service_years),
         {:ok, liability} <- need(:liability, e.liability) do
      plan = %{assets: assets, years: service, age: age, liability: liability}
      {transfer, pspa} = Pspa.individual(Pspa.basic(after_, before, 0, 0), plan, r)
      {:ok, pspa, transfer}
    end
  end

  defp adjustment(%PastService{method: :modified} = e, after_, before, _room) do
    {:ok, Pspa.modified(after_, before, e.non_vested_credit || 0, e.benefits_paid || 0, e.transfers || 0), nil}
  end

  defp adjustment(%PastService{method: :basic} = e, after_, before, _room) do
    {:ok, Pspa.basic(after_, before, e.transfers || 0, e.excess_transfers || 0), nil}
  end

  defp need(name, nil), do: {:error, Error.new(:individual_plan_needs, "an individual pension plan needs #{name}", name)}
  defp need(_name, v), do: {:ok, v}

  defp certification(nil, _adjustment), do: nil

  defp certification(room, adjustment) do
    most = Pspa.most(room)

    %Certification{
      maximum: most,
      certified: adjustment == 0 or adjustment <= most,
      withdrawal_needed: if(adjustment == 0, do: 0, else: max(adjustment - most, 0))
    }
  end
end
