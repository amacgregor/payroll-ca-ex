defmodule PayrollCa.Test.YearEnd do
  @moduledoc false
  # Builds the year-end requests from a case's `input`, as the oracle of lean-payroll-ca reads it (`runPier`,
  # `runT4`, `runT4Summary` and `runRl1` in `Oracle.lean`), and writes each result as the oracle does.
  #
  # Every request goes through the public API. The adapter refuses only what the typed API cannot say: a key that
  # it does not know, a value of the wrong type, a missing argument of a constructor, a name that has no atom,
  # and a default that is given where it has no place. Everything else goes to the library, which must refuse
  # what the oracle refuses.
  #
  # A run gives `{:ok, output}`, `{:library, error}` or `{:adapter, why}`.

  alias PayrollCa.Pension.Plan
  alias PayrollCa.{Review, Slips, Summary}
  alias PayrollCa.Slips.{Catch, Year, YearPay}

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
  @places Map.merge(@provinces, %{"US" => :us, "ZZ" => :other_country})
  @place_codes Map.new(@places, fn {code, place} -> {place, code} end)

  # `oracle pier`: each key with its field. The first six are for CPP, which a slip for Quebec does not have.
  @pier_fields [
    {"PM", :pensionable_months},
    {"P", :pay_periods},
    {"n", :pensionable_pays},
    {"box16", :cpp},
    {"box16A", :cpp2},
    {"box26", :pensionable_earnings},
    {"box18", :ei},
    {"box24", :insurable_earnings},
    {"ER", :ei_multiple}
  ]
  @pier_cpp ~w(PM P n box16 box16A box26)
  @pier_keys ~w(year province) ++ Enum.map(@pier_fields, &elem(&1, 0))

  # `oracle t4`.
  @t4_keys ~w(year P PM ER compensation pays plans died CPT30 dental work)
  @pay_fields [
    {"PI", :pensionable_pay},
    {"IE", :insurable_pay},
    {"IP", :qpip_eligible_pay},
    {"fedTax", :federal_tax},
    {"provTax", :provincial_tax},
    {"C", :cpp},
    {"C2", :cpp2},
    {"EI", :ei},
    {"QPIP", :qpip},
    {"RPP", :pension_contributions},
    {"U1", :union_dues},
    {"DONATIONS", :donations},
    {"QI", :quebec_income}
  ]
  @pay_lists [{"boxes", :quebec_boxes}, {"O", :other_income}, {"rl1Codes", :quebec_codes}]
  @pay_keys ~w(province I alone codes days catch) ++ Enum.map(@pay_fields ++ @pay_lists, &elem(&1, 0))
  @catch_keys ~w(type gross crew wages share)
  @plan_keys %{"MP" => ~w(contributions forfeitures surplus), "DPSP" => ~w(contributions forfeitures paidOut), "DB" => ~w(benefit offset)}

  # `oracle t4-summary`.
  @t4_summary_fields [
    {"box14", :employment_income},
    {"box16", :cpp},
    {"box16A", :cpp2},
    {"box18", :ei},
    {"box20", :pension_contributions},
    {"box22", :income_tax},
    {"box52", :pension_adjustment},
    {"ER", :ei_multiple},
    {"paid", :paid}
  ]
  @t4_summary_keys ["year" | Enum.map(@t4_summary_fields, &elem(&1, 0))]
  @t4_summary_lines [
    {"line14", :employment_income},
    {"line16", :cpp},
    {"line16A", :cpp2},
    {"line18", :ei},
    {"line19", :employer_ei},
    {"line20", :pension_contributions},
    {"line22", :income_tax},
    {"line27", :employer_cpp},
    {"line27A", :employer_cpp2},
    {"line52", :pension_adjustment},
    {"line80", :total_due},
    {"line82", :paid},
    {"line84", :overpayment},
    {"line86", :balance}
  ]

  # `oracle rl1-summary`.
  @rl1_summary_fields [
    {"BA", :qpp},
    {"BB", :qpp2},
    {"H", :qpip},
    {"I", :qpip_insurable_earnings},
    {"E", :income_tax},
    {"tax25", :rl25_income_tax},
    {"tax2", :other_income_tax},
    {"paidQPP", :qpp_paid},
    {"paidQPIP", :qpip_paid},
    {"paidTax", :income_tax_paid},
    {"paidHSF", :health_fund_paid},
    {"paidLabour", :labour_standards_paid},
    {"HSFPAY", :health_fund_pay},
    {"project", :investment_project_pay},
    {"labourType", :labour_standards_type},
    {"trainingPay", :skills_fund_payroll},
    {"training", :training_spent},
    {"trainingCarried", :training_carried}
  ]
  @rl1_summary_keys ~w(year A HSFPAYROLL HSFSECTOR HSFEXEMPT certificate labour) ++ Enum.map(@rl1_summary_fields, &elem(&1, 0))
  @rl1_summary_lines [
    {"line21", :qpp},
    {"line22", :employer_qpp},
    {"line23", :qpp2},
    {"line24", :employer_qpp2},
    {"line25", :qpp_total},
    {"line28", :qpip},
    {"line29", :employer_qpip},
    {"line30", :qpip_total},
    {"line35", :income_tax},
    {"line36", :other_income_tax},
    {"line37", :income_tax_total},
    {"line38", :deductions_total},
    {"line47", :deductions_paid},
    {"line48", :deductions_balance},
    {"line51", :health_fund_pay},
    {"line52", :health_fund_exempt_pay},
    {"code52", :health_fund_exempt_code},
    {"line53", :health_fund_subject_pay},
    {"line54", :health_fund_rate},
    {"line55", :health_fund},
    {"line57", :health_fund_balance},
    {"line63", :labour_standards},
    {"line65", :labour_standards_balance},
    {"line71", :skills_fund_payroll},
    {"line73", :skills_fund_required},
    {"line74", :skills_fund_training},
    {"line75", :skills_fund},
    {"trainingLeft", :training_left},
    {"line80", :balance}
  ]

  def pier_keys, do: @pier_keys
  def t4_keys, do: @t4_keys
  def pay_keys, do: @pay_keys
  def catch_keys, do: @catch_keys
  def plan_keys, do: @plan_keys
  def t4_summary_keys, do: @t4_summary_keys
  def rl1_summary_keys, do: @rl1_summary_keys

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

  defp place(j, places) do
    case Map.fetch(j, "province") do
      :error -> adapter("missing field province")
      {:ok, name} when is_map_key(places, name) -> Map.fetch!(places, name)
      {:ok, name} when is_binary(name) -> adapter("unknown province #{name}")
      {:ok, _} -> adapter("province must be a string")
    end
  end

  # The options that the request has, by the field of each key.
  defp options(j, fields), do: for({k, name} <- fields, (v = whole(j, k)) != nil, do: {name, v})

  # Leaves out the options that the request does not have.
  defp given(options), do: Enum.reject(options, fn {_, v} -> v == nil end)

  defp finish({:ok, result}, output), do: {:ok, output.(result)}
  defp finish({:error, %PayrollCa.Error{} = error}, _output), do: {:library, error}

  defp run(body) do
    body.()
  catch
    {:adapter, why} -> {:adapter, why}
  end

  # The pairs of a result without those that are blank.
  defp filled(pairs), do: for({k, v} <- pairs, v != nil, into: %{}, do: {k, v})

  @doc "`oracle pier`."
  def pier(input) do
    run(fn ->
      j = object(input, "a request")
      only(j, @pier_keys)
      # Types first, as the oracle checks every field before it reads one.
      Enum.each(@pier_keys -- ["province"], &whole(j, &1))
      year = need(j, "year")
      place = place(j, @provinces)
      blank = Review.Slip.new(year, place)

      # The oracle refuses a field for CPP in Quebec, even with its default. The typed API cannot tell a default
      # that is given from one that is not.
      for {k, name} <- @pier_fields, k in @pier_cpp, place == :qc, (v = whole(j, k)) != nil, v == Map.fetch!(blank, name) do
        adapter("#{k} is given for Quebec with its default")
      end

      Review.Slip.new(year, place, options(j, @pier_fields)) |> Review.review() |> finish(&review_json/1)
    end)
  end

  @doc "A review as the oracle writes it: `pierJson`."
  def review_json(%Review.Result{} = r) do
    filled([
      {"C", r.cpp_required},
      {"shortC", r.cpp_short},
      {"overC", r.cpp_over},
      {"C2", r.cpp2_required},
      {"shortC2", r.cpp2_short},
      {"overC2", r.cpp2_over},
      {"EI", r.ei_required},
      {"shortEI", r.ei_short},
      {"overEI", r.ei_over},
      {"owed", r.owed}
    ])
  end

  # An object of amounts by name, as pairs.
  defp amounts(j, field) do
    case Map.fetch(j, field) do
      :error -> nil
      {:ok, o} when is_map(o) -> Enum.map(o, fn {k, _} -> {k, whole(o, k)} end)
      {:ok, _} -> adapter("#{field} must be an object")
    end
  end

  defp catch_of(v) do
    o = object(v, "catch")
    only(o, @catch_keys)
    Enum.each(@catch_keys, &whole(o, &1))
    gross = need(o, "gross")
    options = given(share: whole(o, "share"))

    case need(o, "type") do
      1 ->
        Catch.owner(gross, options ++ given(crew: whole(o, "crew"), wages: whole(o, "wages")))

      2 ->
        # The oracle refuses these keys for the other kind of catch, even with 0. The struct cannot tell a 0 that
        # is given from one that is not.
        for k <- ~w(crew wages), whole(o, k) == 0, do: adapter("#{k} of 0 is given for type 2")
        struct!(Catch.crew(gross, options), given(crew: whole(o, "crew"), wages: whole(o, "wages")))

      _ ->
        adapter("type must be 1 or 2")
    end
  end

  defp pay(j) do
    j = object(j, "a pay")
    only(j, @pay_keys)
    Enum.each(["I", "days" | Enum.map(@pay_fields, &elem(&1, 0))], &whole(j, &1))
    place = place(j, @places)

    codes =
      case Map.fetch(j, "codes") do
        :error ->
          nil

        {:ok, o} when is_map(o) ->
          Enum.map(o, fn {k, _} ->
            # A code is a number, written without zeros in front.
            case Integer.parse(k) do
              {code, ""} when code >= 0 -> if(Integer.to_string(code) == k, do: {code, whole(o, k)}, else: adapter("unknown code #{k}"))
              _ -> adapter("unknown code #{k}")
            end
          end)

        {:ok, _} ->
          adapter("codes must be an object")
      end

    lists = for {k, name} <- @pay_lists, do: {name, amounts(j, k)}
    catch_ = if Map.has_key?(j, "catch"), do: catch_of(j["catch"])

    if place != :qc do
      # The oracle refuses these outside Quebec, even with nothing in them. The typed API cannot tell an amount
      # of 0 or an empty list that is given from one that is not.
      if whole(j, "QPIP") == 0, do: adapter("QPIP of 0 is given outside Quebec")
      for {{k, _}, {_, []}} <- Enum.zip(@pay_lists, lists), do: adapter("#{k} is given outside Quebec with nothing in it")
    end

    options =
      options(j, @pay_fields) ++
        given([lump_alone: flag(j, "alone"), other_information: codes, days_worked: whole(j, "days"), catch: catch_] ++ lists)

    YearPay.new(place, need(j, "I"), options)
  end

  defp plan(j) do
    j = object(j, "a plan")

    type =
      case Map.fetch(j, "type") do
        :error -> adapter("missing field type")
        {:ok, type} when is_map_key(@plan_keys, type) -> type
        {:ok, _} -> adapter("type must be MP, DPSP or DB")
      end

    only(j, ["type" | @plan_keys[type]])
    Enum.each(@plan_keys[type], &whole(j, &1))
    options = given(forfeitures: whole(j, "forfeitures"), surplus: whole(j, "surplus"), paid_out: whole(j, "paidOut"), offset: whole(j, "offset"))

    case type do
      "MP" -> Plan.money_purchase(whole(j, "contributions") || 0, options)
      "DPSP" -> Plan.profit_sharing(whole(j, "contributions") || 0, options)
      "DB" -> Plan.defined_benefit(need(j, "benefit"), options)
    end
  end

  defp list(j, k) do
    case Map.fetch(j, k) do
      :error -> nil
      {:ok, v} when is_list(v) -> v
      {:ok, _} -> adapter("#{k} must be a list")
    end
  end

  @doc "`oracle t4`."
  def t4(input) do
    run(fn ->
      j = object(input, "a request")
      only(j, @t4_keys)
      Enum.each(~w(year P PM ER compensation dental), &whole(j, &1))
      {year, periods} = {need(j, "year"), need(j, "P")}
      pays = list(j, "pays") || adapter("missing field pays")

      work =
        case Map.fetch(j, "work") do
          :error -> nil
          # The API has a name for each employment code, and none for another number.
          {:ok, v} -> (is_integer(v) && Year.employment_code(v)) || adapter("work must be from 11 to 17")
        end

      pays = Enum.map(pays, &pay/1)
      plans = with plans when plans != nil <- list(j, "plans"), do: Enum.map(plans, &plan/1)

      options =
        given(
          pensionable_months: whole(j, "PM"),
          ei_multiple: whole(j, "ER"),
          compensation: whole(j, "compensation"),
          dental_benefits_code: whole(j, "dental"),
          employment_code: work,
          plans: plans,
          died: flag(j, "died"),
          cpp_election_filed: flag(j, "CPT30")
        )

      Enum.reduce(pays, Year.new(year, periods, options), &Year.add(&2, &1)) |> Slips.slips() |> finish(&slips_json/1)
    end)
  end

  @doc "The slips as the oracle writes them: the end of `runT4`."
  def slips_json(%Slips.Result{} = x) do
    limits = x.pension_limits

    pension =
      limits &&
        %{
          "most" => limits.maximum,
          "over" => limits.excess,
          "profitSharingMost" => limits.profit_sharing_maximum,
          "profitSharingOver" => limits.profit_sharing_excess
        }

    filled([{"slips", Enum.map(x.t4, &t4_json/1)}, {"check", review_json(x.review)}, {"pension", pension}, {"rl1", x.rl1 && rl1_json(x.rl1)}])
  end

  # A list of amounts by name as an object, or nothing if it is empty. Every name is there once, and `find`
  # gives its amount.
  defp named([], _name, _find), do: nil

  defp named(pairs, name, find) do
    o = Map.new(pairs, fn {k, v} -> {name.(k), v} end)
    if map_size(o) != length(pairs), do: raise("a name is there twice: #{inspect(pairs)}")
    for {k, v} <- pairs, find.(k) != v, do: raise("#{inspect(k)} is not found: #{inspect(pairs)}")
    o
  end

  # A T4 slip as the oracle writes it: `slipJson`.
  defp t4_json(%Slips.T4{} = s) do
    marks = for {mark, true} <- [{"CPP", s.cpp_exempt}, {"EI", s.ei_exempt}, {"QPIP", s.qpip_exempt}], do: mark

    filled([
      {"box10", Map.fetch!(@place_codes, s.place)},
      {"box24", s.insurable_earnings},
      {"box26", s.pensionable_earnings},
      {"box14", s.employment_income},
      {"box16", s.cpp},
      {"box16A", s.cpp2},
      {"box17", s.qpp},
      {"box17A", s.qpp2},
      {"box18", s.ei},
      {"box20", s.pension_contributions},
      {"box22", s.income_tax},
      {"box44", s.union_dues},
      {"box46", s.donations},
      {"box52", s.pension_adjustment},
      {"box55", s.qpip},
      {"box56", s.qpip_insurable_earnings},
      {"box29", s.employment_code && Year.employment_code_number(s.employment_code)},
      {"box45", s.dental_benefits_code},
      {"box28", if(marks != [], do: marks)},
      {"codes", named(s.other_information, &Integer.to_string/1, &Slips.T4.code(s, &1))}
    ])
  end

  # An RL-1 slip as the oracle writes it: `rl1Json`.
  defp rl1_json(%Slips.Rl1{} = s) do
    # Box O by kind: the kinds add up to the box.
    kinds = PayrollCa.Rules.Rl1.kinds() |> Enum.map(&(Slips.Rl1.box_o(s, &1) || 0)) |> Enum.sum()
    if kinds != (s.other_income || 0), do: raise("the kinds of box O add up to #{kinds}: #{inspect(s)}")

    Map.merge(
      filled([
        {"boxG", s.pensionable_earnings},
        {"boxI", s.qpip_insurable_earnings},
        {"boxA", s.employment_income},
        {"boxBA", s.qpp},
        {"boxBB", s.qpp2},
        {"boxC", s.ei},
        {"boxD", s.pension_contributions},
        {"boxE", s.income_tax},
        {"boxF", s.union_dues},
        {"boxH", s.qpip},
        {"boxN", s.donations},
        {"boxO", s.other_income},
        {"codeO", s.other_income_code},
        {"codes", named(s.blank_box_codes, & &1, &Slips.Rl1.code(s, &1))}
      ]),
      named(s.lettered_boxes, &("box" <> &1), &Slips.Rl1.lettered_box(s, &1)) || %{}
    )
  end

  @doc "`oracle t4-summary`."
  def t4_summary(input) do
    run(fn ->
      j = object(input, "a request")
      only(j, @t4_summary_keys)
      Enum.each(@t4_summary_keys, &whole(j, &1))

      Summary.T4Summary.new(need(j, "year"), options(j, @t4_summary_fields))
      |> Summary.calculate()
      |> finish(fn s -> filled(for {k, name} <- @t4_summary_lines, do: {k, Map.fetch!(s, name)}) end)
    end)
  end

  defp choice(j, k, choices) do
    case Map.fetch(j, k) do
      :error -> nil
      {:ok, v} when is_map_key(choices, v) -> Map.fetch!(choices, v)
      {:ok, _} -> adapter("#{k} must be one of #{choices |> Map.keys() |> Enum.join(", ")}")
    end
  end

  @doc "`oracle rl1-summary`."
  def rl1_summary(input) do
    run(fn ->
      j = object(input, "a request")
      only(j, @rl1_summary_keys)
      Enum.each(["year", "A", "HSFPAYROLL" | Enum.map(@rl1_summary_fields, &elem(&1, 0))], &whole(j, &1))

      labour =
        case Map.fetch(j, "labour") do
          :error -> nil
          {:ok, x} when is_integer(x) -> x
          {:ok, xs} when is_list(xs) -> if(Enum.all?(xs, &is_integer/1), do: xs, else: adapter("labour must have whole numbers"))
          {:ok, _} -> adapter("labour must be a whole number or a list of them")
        end

      options =
        options(j, @rl1_summary_fields) ++
          given(
            sector: choice(j, "HSFSECTOR", %{"general" => :general, "primary" => :primary, "public" => :public}),
            health_fund_relief: choice(j, "HSFEXEMPT", %{"none" => :none, "half" => :half, "full" => :full}),
            labour_standards_pay: labour,
            training_certificate: flag(j, "certificate")
          )

      Summary.Rl1Summary.new(need(j, "year"), need(j, "A"), need(j, "HSFPAYROLL"), options)
      |> Summary.calculate()
      |> finish(fn s -> filled(for {k, name} <- @rl1_summary_lines, do: {k, Map.fetch!(s, name)}) end)
    end)
  end

  @doc """
  Every difference between what the oracle has and what the library gave, by key. A key on one side only is a
  difference.
  """
  def differences(expected, got), do: compare("", expected, got)

  defp compare(path, a, b) when is_map(a) and is_map(b) do
    there =
      Enum.flat_map(a, fn {k, v} ->
        case Map.fetch(b, k) do
          {:ok, w} -> compare("#{path}#{k}.", v, w)
          :error -> ["#{path}#{k}: expected #{Jason.encode!(v)}, got nothing"]
        end
      end)

    there ++ for {k, w} <- b, not Map.has_key?(a, k), do: "#{path}#{k}: expected nothing, got #{Jason.encode!(w)}"
  end

  defp compare(path, a, b) when is_list(a) and is_list(b) and length(a) == length(b) do
    Enum.zip(a, b) |> Enum.with_index() |> Enum.flat_map(fn {{v, w}, i} -> compare("#{path}#{i}.", v, w) end)
  end

  defp compare(_path, a, b) when a === b, do: []
  defp compare(path, a, b), do: ["#{String.trim_trailing(path, ".")}: expected #{Jason.encode!(a)}, got #{Jason.encode!(b)}"]

  defp cases(file) do
    cases = PayrollCa.Test.Vectors.read_cases(file)
    count = PayrollCa.Test.Vectors.count(file)
    if length(cases) != count, do: raise("#{file}: #{length(cases)} cases, but summary.json has #{inspect(count)}")
    cases
  end

  @doc "Checks every case of a file against `expected`, and that the file has the number of cases in `summary.json`. It gives the number."
  def check(file, run) do
    cases = cases(file)

    bad =
      cases
      |> Enum.with_index(1)
      |> Enum.flat_map(fn {c, line} ->
        unknown = Enum.find(Map.keys(c), &(&1 not in ["input", "expected"]))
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
    length(cases)
  end

  @doc "Checks that every request of a file is refused, and says who refused it. It gives `{library, adapter}`."
  def check_refused(file, run) do
    cases = cases(file)
    answers = Enum.map(cases, &{&1, run.(&1["input"])})
    accepted = for {c, {:ok, _}} <- answers, do: "#{c["error"]}: #{Jason.encode!(c["input"])}"
    if accepted != [], do: raise("#{file}: #{length(accepted)} of #{length(cases)} requests were not refused\n#{Enum.join(accepted, "\n")}")
    library = Enum.count(answers, &match?({_, {:library, _}}, &1))
    adapter = Enum.count(answers, &match?({_, {:adapter, _}}, &1))
    IO.puts("#{file}: #{length(cases)} requests refused, #{library} by the library and #{adapter} by the adapter")
    {library, adapter}
  end

  @doc "The keys of the objects that `pick` gives for the `expected` of each case of the files."
  def result_keys(files, pick) do
    for file <- files, c <- PayrollCa.Test.Vectors.read_cases(file), o <- List.wrap(pick.(c["expected"])), key <- Map.keys(o), uniq: true, do: key
  end

  @doc """
  Checks a file of `scripts/names/`: it lists every field of each struct, each with `request` or `result`, the
  documentation of each field ends with its spec names, the spec names of the requests cover `request_keys`, and
  those of each result struct in `result_keys` are the keys of the cases.
  """
  def check_names(file, structs, request_keys, result_keys) do
    names = Path.expand("../../scripts/names/#{file}", __DIR__) |> File.read!() |> Jason.decode!()
    last = &(&1 |> Module.split() |> List.last())
    if Enum.sort(Map.keys(names)) != structs |> Enum.map(last) |> Enum.sort(), do: raise("#{file}: not the structs")

    for module <- structs do
      rows = names[last.(module)]
      fields = module.__struct__() |> Map.keys() |> List.delete(:__struct__) |> Enum.map(&Atom.to_string/1) |> Enum.sort()
      listed = Enum.map(rows, fn [field, spec, kind] when is_list(spec) and kind in ["request", "result"] -> field end)
      if Enum.sort(listed) != fields, do: raise("#{file}: #{inspect(module)} has #{inspect(fields)}, and the file #{inspect(Enum.sort(listed))}")
      {:docs_v1, _, _, _, %{"en" => doc}, _, _} = Code.fetch_docs(module)

      for [field, spec, _] <- rows do
        if spec == [], do: raise("#{file}: #{field} of #{inspect(module)} has no spec name")
        line = Regex.run(~r/^\s*\* `#{field}`: .*$/m, doc) || raise("#{inspect(module)}: no documentation of #{field}")
        ending = "Spec: " <> spec_text(spec)
        if not String.ends_with?(hd(line), ending), do: raise("#{inspect(module)}: the documentation of #{field} does not end with #{ending}")
      end
    end

    spec = fn kind -> for {_, rows} <- names, [_, keys, ^kind] <- rows, key <- keys, uniq: true, do: key end
    if (missing = Enum.uniq(request_keys) -- spec.("request")) != [], do: raise("#{file}: no name for the request keys #{inspect(missing)}")

    for {module, keys} <- result_keys do
      have = for [_, keys, "result"] <- names[last.(module)], key <- keys, uniq: true, do: key
      if (missing = keys -- have) != [], do: raise("#{file}: #{inspect(module)} has no name for the result keys #{inspect(missing)}")
      if (extra = have -- keys) != [], do: raise("#{file}: the result keys #{inspect(extra)} of #{inspect(module)} are in no case")
    end

    :ok
  end

  # How the documentation writes the spec names of a field: `a`, `a` and `b`, or `a`, `b` or `c`.
  defp spec_text([one]), do: "`#{one}`"
  defp spec_text([a, b]), do: "`#{a}` and `#{b}`"
  defp spec_text(many), do: Enum.map_join(Enum.drop(many, -1), ", ", &"`#{&1}`") <> " or `#{List.last(many)}`"
end
