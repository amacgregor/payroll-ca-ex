defmodule PayrollCa.Test.PerPay do
  @moduledoc false
  # Builds a request from a case's `input`, as the oracle of lean-payroll-ca reads it (`readRequest` in
  # `Oracle.lean`), and lists a result under the names of `schema/result.schema.json`.
  #
  # Every request goes through the public API: `PayrollCa.Request` and `PayrollCa.calculate/2`. The adapter is a
  # table of names. It refuses only what the API cannot say: a key that it does not know, a value of the wrong
  # type, `rules`, a field given without what it belongs to, and a place or an edition that does not exist. A
  # key that a later `specVersion` adds fails the tests.
  #
  # A run gives `{:ok, request, pay}`, `{:library, error}` or `{:adapter, why}`.

  alias PayrollCa.{Edition, Request}

  @counts ~w(P n N PM NTOTAL PR RETRON DEPENDANTS ER COMPCT WCBRATE)
  @money ~w(I G I1 E FA TC TCP F U1 F2 L HD F1 K3 K3P FUND FUNDP PIYTD IEYTD D D2 D1 QPIPYTD B1 F4 F5BYTD B RETRO F3 DT D2T
            IYTD FYTD F2YTD F5AYTD U1YTD M M1 PI IE IP QI CASH PEYTD IPYTD PI1 IE1 IP1 GROSS GROSS1 QE QF QQ QL QJ QK1 G1 QF1
            H1 CSA1 QM QIYTD QFYTD CSAYTD COM QPIPRYTD HSFPAYROLL HSFPAY PTPAY LASTI WCBPAY WCBYTD WCBMAX)
  @flags ~w(option2 formulaClaims CPPX EIX QPIPX PENSION)
  @others ~w(edition date province HSFSECTOR HSFEXEMPT)

  # The steps that the oracle also reports. The library does not return them.
  @factors ~w(TC TCP QE F5 F5A F5B A A1 A2 AB annualTax K1 K2 K4 T3 T1 K1P K2P K4P K5P T4 V1 V2 S T2 H CSA CSB G)

  @places %{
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
  @sectors %{"general" => :general, "primary" => :primary, "public" => :public}
  @reliefs %{"none" => :none, "half" => :half, "full" => :full}

  def factors, do: @factors

  # Every name that a case's `input` can have.
  def keys, do: @counts ++ @money ++ @flags ++ @others ++ ["rules"]

  defp opt(j, k) do
    case j[k] do
      v when is_integer(v) -> v
      _ -> nil
    end
  end

  defp int(j, k, default \\ 0), do: opt(j, k) || default
  defp flag(j, k), do: j[k] == true
  defp has(j, k), do: Map.has_key?(j, k)

  # Refuses unknown fields and values of the wrong type. A negative number is the library's to refuse.
  defp check_fields(j) do
    Enum.find_value(j, :ok, fn {k, v} ->
      cond do
        k in @counts or k in @money -> if is_integer(v), do: nil, else: {:adapter, "#{k} must be a whole number"}
        k in @flags -> if is_boolean(v), do: nil, else: {:adapter, "#{k} must be true or false"}
        k == "rules" -> {:adapter, "this library has the published rules only"}
        k in @others -> nil
        true -> {:adapter, "unknown field #{k}"}
      end
    end)
  end

  # Refuses fields that are given without what they belong to. The structs of the library rule most of these out.
  defp check_together(j) do
    varies = flag(j, "option2")
    lump = has(j, "B") or has(j, "RETRO")

    only = fn ok, ks, why ->
      case Enum.find(ks, &(has(j, &1) and not ok)) do
        nil -> nil
        k -> {:adapter, "#{k} needs #{why}"}
      end
    end

    cond do
      has(j, "G") and has(j, "I") -> {:adapter, "G cannot be given with I"}
      has(j, "B") and has(j, "RETRO") -> {:adapter, "RETRO cannot be given with B"}
      true -> nil
    end ||
      only.(has(j, "I1"), ~w(G E N FA PI1 IE1 IP1 GROSS1), "I1") ||
      only.(has(j, "G"), ~w(I1), "G") ||
      only.(varies, ~w(IYTD FYTD F2YTD F5AYTD U1YTD M M1 NTOTAL PEYTD IPYTD), "option2") ||
      only.(varies or has(j, "G"), ~w(n QM QIYTD QFYTD CSAYTD COM COMPCT), "option2 or G") ||
      only.(lump, ~w(F3 PR G1 QF1 H1 CSA1), "B or RETRO") ||
      only.(lump or varies, ~w(B1 F4 F5BYTD), "B, RETRO or option2") ||
      only.(has(j, "RETRO"), ~w(RETRON), "RETRO") ||
      only.(has(j, "HSFPAYROLL"), ~w(HSFSECTOR HSFPAY HSFEXEMPT), "HSFPAYROLL") ||
      only.(has(j, "WCBRATE"), ~w(WCBPAY WCBYTD WCBMAX), "WCBRATE") ||
      only.(opt(j, "COM") != nil or has(j, "G"), ~w(COMPCT), "COM or G") || :ok
  end

  defp edition(j) do
    case j do
      %{"edition" => name} when is_binary(name) ->
        with :error <- Edition.named(name), do: {:adapter, "unknown edition #{name}"}

      %{"edition" => _} ->
        {:adapter, "edition must be a string"}

      %{"date" => [y, m, d]} when is_integer(y) and is_integer(m) and is_integer(d) and y >= 0 and m >= 0 and d >= 0 ->
        case Date.new(y, m, d) do
          {:ok, date} -> with :error <- Edition.for_date(date), do: {:adapter, "no edition on file for that date"}
          {:error, _} -> {:adapter, "no such date"}
        end

      %{"date" => _} ->
        {:adapter, "date must be [year, month, day]"}

      _ ->
        {:adapter, "missing field edition or date"}
    end
  end

  defp pick(j, k, names, default) do
    case j do
      %{^k => v} -> with :error <- Map.fetch(names, v), do: {:adapter, "#{k} has no such value"}
      _ -> {:ok, default}
    end
  end

  defp place(j) do
    case j do
      %{"province" => name} when is_binary(name) -> with :error <- Map.fetch(@places, name), do: {:adapter, "unknown province #{name}"}
      %{"province" => _} -> {:adapter, "province must be a string"}
      _ -> {:adapter, "missing field province"}
    end
  end

  # The lump sum, by the options of the builder.
  defp lump(j) do
    cond do
      b = opt(j, "B") ->
        {:ok, [bonus: b, lump_deductions: int(j, "F3")]}

      b = opt(j, "RETRO") ->
        if b <= 0,
          do: {:adapter, "RETRO must be positive"},
          else: {:ok, [retroactive: b, lump_deductions: int(j, "F3"), lump_sum: [retro_periods: opt(j, "RETRON")]]}

      true ->
        {:ok, []}
    end
  end

  defp varies(j) do
    cond do
      not flag(j, "option2") ->
        {:ok, [period_number: opt(j, "n")]}

      opt(j, "IYTD") == nil ->
        {:adapter, "missing field IYTD"}

      true ->
        {:ok,
         [
           varies: [
             period_number: opt(j, "n"),
             pay_ytd: opt(j, "IYTD"),
             periods_total: opt(j, "NTOTAL"),
             pension_contributions_ytd: int(j, "FYTD"),
             support_payments_ytd: int(j, "F2YTD"),
             additional_cpp_ytd: int(j, "F5AYTD"),
             union_dues_ytd: int(j, "U1YTD"),
             tax_ytd: int(j, "M"),
             lump_tax_ytd: int(j, "M1"),
             pensionable_ytd: opt(j, "PEYTD"),
             insurable_ytd: opt(j, "IEYTD"),
             qpip_eligible_ytd: opt(j, "IPYTD")
           ]
         ]}
    end
  end

  # The options that every kind of pay has.
  defp options(j, sector, relief) do
    [
      pensionable_pay: opt(j, "PI"),
      insurable_pay: opt(j, "IE"),
      qpip_eligible_pay: opt(j, "IP"),
      whole_pay: opt(j, "GROSS"),
      cash_pay: opt(j, "CASH"),
      federal_claim: opt(j, "TC"),
      provincial_claim: opt(j, "TCP"),
      claims_by_formula: flag(j, "formulaClaims"),
      pension_contributions: int(j, "F"),
      support_payments: int(j, "F2"),
      union_dues: int(j, "U1"),
      additional_tax: int(j, "L"),
      extras: [
        northern_residents_deduction: int(j, "HD"),
        other_deductions: int(j, "F1"),
        federal_credits: int(j, "K3"),
        provincial_credits: int(j, "K3P"),
        federal_fund_shares: int(j, "FUND"),
        provincial_fund_shares: int(j, "FUNDP"),
        dependants: int(j, "DEPENDANTS")
      ],
      pensionable_months: int(j, "PM", 12),
      pensionable_ytd: int(j, "PIYTD"),
      cpp_ytd: int(j, "D"),
      cpp2_ytd: int(j, "D2"),
      ei_ytd: int(j, "D1"),
      insurable_ytd: opt(j, "IEYTD"),
      qpip_ytd: int(j, "QPIPYTD"),
      moved: has(j, "DT") or has(j, "D2T"),
      other_plan_cpp_ytd: int(j, "DT"),
      other_plan_cpp2_ytd: int(j, "D2T"),
      cpp_exempt: flag(j, "CPPX"),
      ei_exempt: flag(j, "EIX"),
      qpip_exempt: flag(j, "QPIPX"),
      pension_income: flag(j, "PENSION"),
      earlier_lump_sums: {int(j, "B1"), int(j, "F4"), int(j, "F5BYTD")},
      quebec: [
        claim: opt(j, "QE"),
        fund_shares: int(j, "QQ"),
        additional_tax: int(j, "QL"),
        annual_deductions: int(j, "QJ"),
        authorized_credits: int(j, "QK1"),
        pension_contributions: opt(j, "QF"),
        taxable_pay: opt(j, "QI"),
        periods_left: opt(j, "PR"),
        accrued_pay: int(j, "G1"),
        accrued_deductions: int(j, "QF1"),
        accrued_workers_deduction: int(j, "H1"),
        accrued_additional_qpp: int(j, "CSA1"),
        pay_ytd: opt(j, "QIYTD"),
        deductions_ytd: opt(j, "QFYTD"),
        additional_qpp_ytd: opt(j, "CSAYTD"),
        tax_ytd: int(j, "QM"),
        commission: opt(j, "COM"),
        commission_percent: int(j, "COMPCT", 10_000)
      ],
      employer: [
        qpip_ytd: opt(j, "QPIPRYTD"),
        health_fund_pay: opt(j, "HSFPAY"),
        workers_comp_pay: opt(j, "WCBPAY"),
        workers_comp_maximum: opt(j, "WCBMAX")
      ],
      ei_multiple: int(j, "ER", 14_000),
      health_fund: if(total = opt(j, "HSFPAYROLL"), do: {total, sector}),
      health_fund_relief: relief,
      workers_comp_rate: opt(j, "WCBRATE"),
      workers_comp_ytd: int(j, "WCBYTD"),
      territorial_pay: opt(j, "PTPAY"),
      last_regular_pay: opt(j, "LASTI")
    ]
  end

  # The start of the request: a commission with Form TD1X, a salary, or a pay with no number of pay periods.
  defp start(j, place) do
    form = has(j, "G")

    case {form, opt(j, if(form, do: "G", else: "I")), opt(j, "P")} do
      {true, nil, _} ->
        {:adapter, "missing field G"}

      {false, nil, _} ->
        {:adapter, "missing field I"}

      {true, pay, p} ->
        form = [
          days_since_last: opt(j, "N"),
          annual_pension_contributions: int(j, "FA"),
          annual_pensionable: opt(j, "PI1"),
          annual_insurable: opt(j, "IE1"),
          annual_qpip_eligible: opt(j, "IP1"),
          annual_whole: opt(j, "GROSS1")
        ]

        {:ok, Request.commission(place, pay, int(j, "I1"), int(j, "E"), commission: form, pay_periods: p)}

      {false, pay, nil} ->
        {:ok, %Request{place: place, pay: pay}}

      {false, pay, p} ->
        {:ok, Request.salary(place, p, pay)}
    end
  end

  # The edition and the request of a case's `input`.
  def read(j) when is_map(j) do
    with :ok <- check_fields(j),
         :ok <- check_together(j),
         {:ok, place} <- place(j),
         {:ok, sector} <- pick(j, "HSFSECTOR", @sectors, :general),
         {:ok, relief} <- pick(j, "HSFEXEMPT", @reliefs, :none),
         {:ok, request} <- start(j, place),
         {:ok, lump} <- lump(j),
         {:ok, varies} <- varies(j),
         {:ok, edition} <- edition(j) do
      {:ok, edition, Request.put(request, lump ++ varies ++ options(j, sector, relief))}
    end
  end

  def read(_), do: {:adapter, "a request is an object"}

  # A case's `input` to a result, or who refused it and why.
  def run(input) do
    with {:ok, edition, request} <- read(input) do
      case PayrollCa.calculate(request, edition) do
        {:ok, pay} -> {:ok, request, pay}
        {:error, error} -> {:library, error}
      end
    end
  end

  # The result under the oracle's names, from `tax` to `netPay`, as `resultJson` in `Oracle.lean` writes it.
  def named(%Request{} = r, %PayrollCa.Pay{} = x) do
    fund = x.health_fund
    wcb = x.workers_comp

    [
      {"tax", x.tax},
      {"fedTax", x.federal_tax},
      {"provTax", x.provincial_tax},
      {"bonusTax", x.lump_tax},
      {"fedBonus", x.federal_lump_tax},
      {"provBonus", x.provincial_lump_tax},
      {"C", x.cpp},
      {"C2", x.cpp2},
      {"EI", x.ei},
      {"employerC", x.employer_cpp},
      {"employerC2", x.employer_cpp2},
      {"employerEI", x.employer_ei},
      {"QPIP", if(r.place == :qc, do: x.qpip)},
      {"employerQPIP", if(r.place == :qc, do: x.employer_qpip)},
      {"HSFRATE", fund && fund.rate},
      {"HSF", fund && fund.contribution},
      {"WCBBASE", wcb && wcb.assessable},
      {"WCB", wcb && wcb.premium},
      {"payrollTax", x.territorial_tax},
      {"netPay", x.net_pay}
    ]
    |> Enum.reject(fn {_k, v} -> v == nil end)
  end

  # How a result differs from `expected`, which may also have the oracle's steps. Every key of `expected` is
  # compared, except those steps, and every amount of the result must be in `expected`.
  def differences(expected, r, x) when is_map(expected) do
    got = named(r, x)
    names = Enum.map(got, &elem(&1, 0))

    for({k, v} <- got, expected[k] != v, do: "#{k}: #{v}, expected #{inspect(Map.get(expected, k, :nothing))}") ++
      for {k, v} <- expected, k not in names, k not in @factors, do: "#{k}: nothing, expected #{inspect(v)}"
  end
end
