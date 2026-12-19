defmodule PayrollCa.Test.Yearly do
  @moduledoc false
  # Builds the requests of the yearly calculations from a case's `input`, as the oracle of lean-payroll-ca reads
  # it (`runPayrollTax`, `runTerritorial`, `runClergy` and `runPspa` in `Oracle.lean`), and writes each result as
  # the oracle does.
  #
  # Every request goes through the public API. The adapter refuses only what the typed API cannot say: a field
  # that is missing, of the wrong type or unknown, a province that does not exist, and half of a pair.
  #
  # A run gives `{:ok, output}`, `{:library, error}` or `{:adapter, why}`.

  alias PayrollCa.{Clergy, Pension, PayrollTax}

  @provinces %{
    "AB" => :ab,
    "BC" => :bc,
    "MB" => :mb,
    "NB" => :nb,
    "NL" => :nl,
    "NS" => :ns,
    "NT" => :nt,
    "NU" => :nu,
    "ON" => :on,
    "PE" => :pe,
    "QC" => :qc,
    "SK" => :sk,
    "YT" => :yt
  }

  # The request keys of each oracle command.
  @payroll_tax_keys ~w(year province payroll charity eligible groupPayroll exemptionShare days groupDays)
  @territorial_keys ~w(remuneration days employed outside)
  @clergy_keys ~w(income months cost claimed provided)
  @pspa_amounts [
    {"transfers", :transfers},
    {"excess", :excess_transfers},
    {"nonVested", :non_vested_credit},
    {"paid", :benefits_paid},
    {"assets", :other_assets},
    {"service", :service_years},
    {"age", :age},
    {"liability", :liability},
    {"accumulated", :accumulated_adjustments},
    {"withdrawals", :qualifying_withdrawals},
    {"reversal", :adjustment_reversal}
  ]
  @pspa_keys ~w(year years method room) ++ Enum.map(@pspa_amounts, &elem(&1, 0))
  @pspa_year_keys ~w(year before after)

  def payroll_tax_keys, do: @payroll_tax_keys
  def territorial_keys, do: @territorial_keys
  def clergy_keys, do: @clergy_keys
  def pspa_keys, do: @pspa_keys
  def pspa_year_keys, do: @pspa_year_keys

  defp adapter(why), do: throw({:adapter, why})

  defp object(j, _what) when is_map(j), do: j
  defp object(_j, what), do: adapter("#{what} must be an object")

  # A whole number, of any sign. The library refuses the negative ones.
  defp whole(j, k) do
    case Map.fetch(j, k) do
      :error -> nil
      {:ok, v} when is_integer(v) -> v
      {:ok, _} -> adapter("#{k} must be a whole number")
    end
  end

  defp need(j, k), do: whole(j, k) || adapter("missing field #{k}")

  defp flag(j, k) do
    case Map.fetch(j, k) do
      :error -> nil
      {:ok, v} when is_boolean(v) -> v
      {:ok, _} -> adapter("#{k} must be true or false")
    end
  end

  # Refuses a key that is not in `known`, so that a field that a later `specVersion` adds fails the tests.
  defp only(j, known) do
    case Enum.find(Map.keys(j), &(&1 not in known)) do
      nil -> :ok
      k -> adapter("unknown field #{k}")
    end
  end

  # Leaves out the options that the request does not have.
  defp given(options), do: Enum.reject(options, fn {_, v} -> v == nil end)

  defp finish({:ok, result}, output), do: {:ok, output.(result)}
  defp finish({:error, %PayrollCa.Error{} = error}, _output), do: {:library, error}

  defp run(body) do
    body.()
  catch
    {:adapter, why} -> {:adapter, why}
  end

  @doc "`oracle payroll-tax`."
  def payroll_tax(input) do
    run(fn ->
      j = object(input, "a request")
      only(j, @payroll_tax_keys)
      # Types first, as the oracle checks every field before it reads one.
      Enum.each(~w(year payroll groupPayroll exemptionShare days groupDays), &whole(j, &1))
      {charity, eligible} = {flag(j, "charity"), flag(j, "eligible")}

      province =
        case Map.fetch(j, "province") do
          :error -> adapter("missing field province")
          {:ok, name} when is_map_key(@provinces, name) -> Map.fetch!(@provinces, name)
          {:ok, name} when is_binary(name) -> adapter("unknown province #{name}")
          {:ok, _} -> adapter("province must be a string")
        end

      group =
        case {whole(j, "groupPayroll"), whole(j, "exemptionShare")} do
          {nil, nil} -> nil
          {payroll, share} when payroll != nil and share != nil -> [payroll: payroll, exemption_share: share]
          # A group has both.
          _ -> adapter("groupPayroll and exemptionShare are given together")
        end

      options =
        given(charity: charity, exemption_eligible: eligible, group: group, days_in_province: whole(j, "days"), group_days: whole(j, "groupDays"))

      PayrollTax.Employer.new(need(j, "year"), province, need(j, "payroll"), options)
      |> PayrollTax.calculate()
      |> finish(&%{"exemption" => &1.exemption, "taxable" => &1.taxable, "rate" => &1.rate, "tax" => &1.tax})
    end)
  end

  @doc "`oracle territorial`."
  def territorial(input) do
    run(fn ->
      j = object(input, "a request")
      only(j, @territorial_keys)
      Enum.each(~w(remuneration days employed), &whole(j, &1))
      outside = flag(j, "outside")

      days =
        case {whole(j, "days"), whole(j, "employed")} do
          {nil, nil} -> nil
          {days, employed} when days != nil and employed != nil -> [worked: days, employed: employed]
          # The typed API has the two as one pair.
          _ -> adapter("give days and employed together")
        end

      PayrollTax.TerritorialYear.new(need(j, "remuneration"), given(days: days, outside: outside))
      |> PayrollTax.calculate()
      |> finish(&%{"share" => &1.taxable, "tax" => &1.tax})
    end)
  end

  @doc "`oracle clergy`."
  def clergy(input) do
    run(fn ->
      j = object(input, "a request")
      only(j, @clergy_keys)
      Enum.each(@clergy_keys, &whole(j, &1))
      options = given(home_cost: whole(j, "cost"), other_claims: whole(j, "claimed"), provided_benefit: whole(j, "provided"))

      Clergy.Residence.new(need(j, "income"), need(j, "months"), options)
      |> Clergy.calculate()
      |> finish(
        &%{
          "line2" => &1.third_of_income,
          "line4" => &1.monthly_allowance,
          "line5" => &1.deduction_limit,
          "line8" => &1.net_cost,
          "line10" => &1.own_home_deduction,
          "deduction" => &1.deduction,
          "taxable" => &1.taxable
        }
      )
    end)
  end

  @doc "`oracle pspa`."
  def pspa(input) do
    run(fn ->
      j = object(input, "a request")
      only(j, @pspa_keys)
      Enum.each(@pspa_amounts, fn {k, _} -> whole(j, k) end)
      year = need(j, "year")

      # No `years` is a request with no past years, which the library refuses.
      years =
        case Map.fetch(j, "years") do
          :error ->
            []

          {:ok, ys} when is_list(ys) ->
            Enum.map(ys, fn y ->
              y = object(y, "a past year")
              only(y, @pspa_year_keys)
              {need(y, "year"), whole(y, "before") || 0, whole(y, "after") || 0}
            end)

          {:ok, _} ->
            adapter("years must be a list")
        end

      method =
        case Map.fetch(j, "method") do
          :error -> nil
          {:ok, "basic"} -> :basic
          {:ok, "modified"} -> :modified
          {:ok, "individual"} -> :individual
          {:ok, _} -> adapter("method must be basic, modified or individual")
        end

      amounts = Enum.map(@pspa_amounts, fn {k, name} -> {name, whole(j, k)} end)
      options = given([years: years, method: method, unused_room: whole(j, "room")] ++ amounts)

      Pension.PastService.new(year, options)
      |> Pension.calculate()
      |> finish(fn p ->
        output = %{"after" => p.credits_after, "before" => p.credits_before, "pspa" => p.adjustment}
        output = if p.required_transfer == nil, do: output, else: Map.put(output, "transfer", p.required_transfer)

        case p.certification do
          nil -> output
          c -> Map.merge(output, %{"most" => c.maximum, "certified" => c.certified, "withdrawal" => c.withdrawal_needed})
        end
      end)
    end)
  end

  @doc """
  Where a result is not `expected`: a key with another value, a key that is missing, and a key that `expected`
  does not have.
  """
  def differences(expected, got) when is_map(expected) and is_map(got) do
    wrong =
      for {k, want} <- expected, Map.get(got, k, :missing) !== want do
        case Map.fetch(got, k) do
          {:ok, have} -> "#{k}: #{inspect(have)}, expected #{inspect(want)}"
          :error -> "#{k}: missing, expected #{inspect(want)}"
        end
      end

    extra = for {k, have} <- got, not Map.has_key?(expected, k), do: "#{k}: #{inspect(have)}, which expected does not have"
    wrong ++ extra
  end

  @doc """
  Checks every case of a file against `expected`, and that the file has the number of cases in `summary.json`.
  A case can have `input`, `expected` and the keys in `beside`. It gives the cases.
  """
  def check(file, run, beside \\ []) do
    cases = PayrollCa.Test.Vectors.read_cases(file)
    count = PayrollCa.Test.Vectors.count(file)
    if length(cases) != count, do: raise("#{file}: #{length(cases)} cases, but summary.json has #{inspect(count)}")

    bad =
      cases
      |> Enum.with_index(1)
      |> Enum.flat_map(fn {c, line} ->
        unknown = Enum.find(Map.keys(c), &(&1 not in ["input", "expected" | beside]))
        known = if unknown, do: ["line #{line}: a case has the key #{unknown}, which this test does not know"], else: []

        known ++
          case run.(c["input"]) do
            {:ok, got} ->
              case differences(c["expected"], got) do
                [] -> []
                diff -> ["line #{line}: #{Enum.join(diff, "; ")}\n  #{Jason.encode!(c["input"])}"]
              end

            {who, why} ->
              ["line #{line}: refused by the #{who}: #{inspect(why)}\n  #{Jason.encode!(c["input"])}"]
          end
      end)

    if bad != [], do: raise("#{file}: #{length(bad)} of #{length(cases)} cases differ\n#{bad |> Enum.take(12) |> Enum.join("\n")}")
    IO.puts("#{file}: #{length(cases)} cases match")
    cases
  end

  @doc "Checks that every request of a file is refused, and says who refused it. It gives `{library, adapter}`."
  def check_refused(file, run) do
    cases = PayrollCa.Test.Vectors.read_cases(file)
    count = PayrollCa.Test.Vectors.count(file)
    if length(cases) != count, do: raise("#{file}: #{length(cases)} cases, but summary.json has #{inspect(count)}")
    answers = Enum.map(cases, &{&1, run.(&1["input"])})
    accepted = for {c, {:ok, _}} <- answers, do: "#{c["error"]}: #{Jason.encode!(c["input"])}"
    if accepted != [], do: raise("#{file}: #{length(accepted)} of #{length(cases)} requests were not refused\n#{Enum.join(accepted, "\n")}")
    library = Enum.count(answers, &match?({_, {:library, _}}, &1))
    adapter = Enum.count(answers, &match?({_, {:adapter, _}}, &1))
    IO.puts("#{file}: #{length(cases)} requests refused, #{library} by the library and #{adapter} by the adapter")
    {library, adapter}
  end

  @doc """
  Checks a file of `scripts/names/`: it lists every field of each struct, each with `request` or `result`, and
  its spec names cover `request_keys` and every key of `expected` in the `vectors` files.
  """
  def check_names(file, structs, request_keys, vectors) do
    names = Path.expand("../../scripts/names/#{file}", __DIR__) |> File.read!() |> Jason.decode!()
    if Enum.sort(Map.keys(names)) != structs |> Enum.map(&(&1 |> Module.split() |> List.last())) |> Enum.sort(), do: raise("#{file}: not the structs")

    for module <- structs do
      rows = names[module |> Module.split() |> List.last()]
      fields = module.__struct__() |> Map.keys() |> List.delete(:__struct__) |> Enum.map(&Atom.to_string/1) |> Enum.sort()
      listed = Enum.map(rows, fn [field, spec, kind] when is_list(spec) and kind in ["request", "result"] -> field end)
      if Enum.sort(listed) != fields, do: raise("#{file}: #{inspect(module)} has #{inspect(fields)}, and the file #{inspect(Enum.sort(listed))}")
      {:docs_v1, _, _, _, %{"en" => doc}, _, _} = Code.fetch_docs(module)

      for [field, spec, _] <- rows, key <- spec do
        if not Regex.match?(~r/^\s*\* `#{field}`: .*Spec: .*`#{key}`/m, doc),
          do: raise("#{inspect(module)}: the documentation of #{field} lacks Spec: `#{key}`")
      end
    end

    spec = fn kind -> for {_, rows} <- names, [_, keys, ^kind] <- rows, key <- keys, uniq: true, do: key end
    result_keys = for v <- vectors, c <- PayrollCa.Test.Vectors.read_cases(v), key <- Map.keys(c["expected"]), uniq: true, do: key
    if (missing = Enum.uniq(request_keys) -- spec.("request")) != [], do: raise("#{file}: no name for the request keys #{inspect(missing)}")
    if (missing = result_keys -- spec.("result")) != [], do: raise("#{file}: no name for the result keys #{inspect(missing)}")
    if (extra = spec.("result") -- result_keys) != [], do: raise("#{file}: the result keys #{inspect(extra)} are in no case")
    :ok
  end
end
