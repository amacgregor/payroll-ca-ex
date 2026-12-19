defmodule PayrollCa.Rules.Payroll do
  @moduledoc false
  # One pay: one request and one result (`TaxLean/Payroll.lean`).
  #
  # The other modules of `PayrollCa.Rules` have the formulas. This one decides which of them apply and what each
  # missing amount means. It has the published rules only: every switch of `Quirks` in the Lean source is off.
  #
  # `r` is a `PayrollCa.Request` and `e` a `PayrollCa.Edition`. The names of the functions are those of the Lean
  # source, in snake case.

  alias PayrollCa.{Error, Pay, Request}
  alias PayrollCa.Rules.{Bonus, Commission, Cumulative, Deduction, Employer, Exempt, Quebec, QuebecTax}
  import PayrollCa.Arith, only: [round_div: 2]

  @places [:ab, :bc, :mb, :nb, :nl, :ns, :nt, :nu, :on, :pe, :qc, :sk, :yt]
  @flags [:formula_claims, :moved, :cpp_exempt, :ei_exempt, :qpip_exempt, :pension_income]

  # One pay: everything to withhold and to remit, or why not.
  @spec calculate(Request.t(), PayrollCa.Edition.t()) :: {:ok, Pay.t()} | {:error, Error.t()}
  def calculate(%Request{} = request, %PayrollCa.Edition{} = e) do
    types!(request)
    r = drop_exempt(request)

    case check(e, r) do
      :ok -> {:ok, compute(e, r)}
      {:error, _} = refused -> refused
    end
  end

  # ## The request

  def qc?(r), do: r.place == :qc

  # Whether the territory has a payroll tax on employees.
  def has_payroll_tax?(r), do: r.place in [:nt, :nu]

  # The province for the rules. Those for Quebec ignore it.
  def province(r), do: if(qc?(r), do: :on, else: r.place)

  # The edition without the plans that the employee is exempt from.
  def edition(r, e) do
    e = if r.cpp_exempt, do: Exempt.no_cpp(e), else: e
    e = if r.ei_exempt, do: Exempt.no_ei(e), else: e
    e = if r.qpip_exempt, do: Exempt.no_qpip(e), else: e
    if r.pension_income, do: Exempt.pension(e), else: e
  end

  # The edition with the employee's own pension plan and EI rate.
  def plan(r, e), do: if(qc?(r), do: Quebec.for_quebec(edition(r, e)), else: edition(r, e))

  # Year-to-date amounts of a plan that the employee is exempt from do not count.
  def drop_exempt(r) do
    r =
      if r.cpp_exempt or r.pension_income do
        %{r | cpp_ytd: 0, cpp2_ytd: 0, other_plan_cpp_ytd: 0, other_plan_cpp2_ytd: 0, pensionable_ytd: 0}
      else
        r
      end

    r = if r.ei_exempt or r.pension_income, do: %{r | ei_ytd: 0, insurable_ytd: 0}, else: r
    if r.qpip_exempt or r.pension_income, do: %{r | qpip_ytd: 0, employer: %{r.employer | qpip_ytd: nil}}, else: r
  end

  # ## The parts of the pay

  def pensionable(r), do: r.pensionable_pay || r.pay
  def insurable(r), do: r.insurable_pay || r.pay
  def eligible(r), do: r.qpip_eligible_pay || insurable(r)
  def quebec_pay(r), do: r.quebec.taxable_pay || r.pay

  # `B` and `F3`.
  def b(r), do: if(r.lump_sum, do: r.lump_sum.amount, else: 0)
  def f3(r), do: if(r.lump_sum, do: r.lump_sum.deductions, else: 0)

  # ## The request as input for each set of rules

  # As a salaried pay, with the claim amounts not yet worked out.
  def salary0(r, e) do
    prov = province(r)

    %{
      Deduction.input(prov, r.pay_periods || 1, r.pay, r.federal_claim || e.fed.bpa_max, r.provincial_claim || e.provinces[prov].basic_amount)
      | f: r.pension_contributions,
        u1: r.union_dues,
        f2: r.support_payments,
        l: r.additional_tax,
        extras: r.extras,
        piytd: r.pensionable_ytd,
        d: r.cpp_ytd,
        d2: r.cpp2_ytd,
        dt: r.other_plan_cpp_ytd,
        d2t: r.other_plan_cpp2_ytd,
        d1: r.ei_ytd,
        ieytd: r.insurable_ytd || 0,
        pm: r.pensionable_months,
        moved: r.moved,
        qpipytd: r.qpip_ytd,
        no_exemption: pensionable(r) == 0 and 0 < b(r),
        adj_pi: pensionable(r) - r.pay,
        adj_ie: insurable(r) - r.pay,
        adj_ip: eligible(r) - r.pay,
        adj_gross: pensionable(r) - r.pay
    }
  end

  # As a salaried pay.
  def salary(r, e) do
    x = salary0(r, e)

    if r.formula_claims do
      p = plan(r, e)
      %{x | tc: r.federal_claim || Deduction.formula_tc(p, x), tcp: r.provincial_claim || Deduction.formula_tcp(p, x)}
    else
      x
    end
  end

  # As a pay with a lump sum, which is zero if there is none.
  def bonus(r, e) do
    %{
      pay: salary(r, e),
      b: b(r),
      f3: f3(r),
      b1: r.earlier_lump_sums,
      f4: r.earlier_lump_deductions,
      f5bytd: r.earlier_lump_additional_cpp,
      last: r.last_regular_pay || 0
    }
  end

  # Whether there is a lump sum and no regular pay, of any kind, with it.
  def lump_alone?(r), do: r.lump_sum != nil and r.varies == nil and r.pay == 0 and pensionable(r) == 0 and insurable(r) == 0

  # The year's maximum for workers' compensation.
  def wcb_maximum(e, r), do: r.employer.workers_comp_maximum || Employer.wcb_maximum(e.effective.year, r.place)

  # As pay that varies.
  def cumulative(r, e, v) do
    %{
      now: bonus(r, e),
      n: r.period_number || 1,
      total: v.periods_total || r.pay_periods || 1,
      iytd: v.pay_ytd,
      fytd: v.pension_contributions_ytd,
      f2ytd: v.support_payments_ytd,
      f5aytd: v.additional_cpp_ytd,
      u1ytd: v.union_dues_ytd,
      m: v.tax_ytd,
      m1: v.lump_tax_ytd,
      adj_piytd: (v.pensionable_ytd || v.pay_ytd) - v.pay_ytd,
      adj_ieytd: (v.insurable_ytd || v.pay_ytd) - v.pay_ytd,
      adj_ipytd: (v.qpip_eligible_ytd || v.insurable_ytd || v.pay_ytd) - v.pay_ytd
    }
  end

  # As a commission. TP-1015.F has the exemption over `P`; T4127 has the days since the last payment.
  def to_commission(r, e, c) do
    prov = province(r)
    ie1 = c.annual_insurable || c.annual_remuneration

    x = %{
      province: prov,
      i1: c.annual_remuneration,
      e: c.annual_expenses,
      g: r.pay,
      n: c.days_since_last,
      p: if(qc?(r), do: r.pay_periods, else: nil),
      fa: c.annual_pension_contributions,
      tc: r.federal_claim || e.fed.bpa_max,
      tcp: r.provincial_claim || e.provinces[prov].basic_amount,
      piytd: r.pensionable_ytd,
      d: r.cpp_ytd,
      d2: r.cpp2_ytd,
      dt: r.other_plan_cpp_ytd,
      d2t: r.other_plan_cpp2_ytd,
      d1: r.ei_ytd,
      moved: r.moved,
      ieytd: r.insurable_ytd || 0,
      pm: r.pensionable_months,
      f2: r.support_payments,
      u1: r.union_dues,
      l: r.additional_tax,
      extras: r.extras,
      adj_pi: pensionable(r) - r.pay,
      adj_ie: insurable(r) - r.pay,
      adj_gross: pensionable(r) - r.pay,
      adj_pi1: (c.annual_pensionable || c.annual_remuneration) - c.annual_remuneration,
      adj_ie1: ie1 - c.annual_remuneration,
      adj_ip1: (c.annual_qpip_eligible || ie1) - c.annual_remuneration
    }

    if r.formula_claims do
      p = plan(r, e)
      %{x | tc: r.federal_claim || Commission.formula_tc(p, x), tcp: r.provincial_claim || Commission.formula_tcp(p, x)}
    else
      x
    end
  end

  # ## Contributions

  # `C`: CPP, or QPP in Quebec.
  def c(r, e) do
    case r.commission do
      nil -> Bonus.c(plan(r, e), bonus(r, e))
      c -> Commission.c(plan(r, e), to_commission(r, e, c))
    end
  end

  # `C2`.
  def c2(r, e) do
    case r.commission do
      nil -> Bonus.c2(plan(r, e), bonus(r, e))
      c -> Commission.c2(plan(r, e), to_commission(r, e, c))
    end
  end

  # `EI`.
  def ei(r, e) do
    case r.commission do
      nil -> Bonus.ei(plan(r, e), bonus(r, e))
      c -> Commission.ei(plan(r, e), to_commission(r, e, c))
    end
  end

  # `QPIP`.
  def qpip(r, e), do: if(qc?(r), do: QuebecTax.qpip(edition(r, e), eligible(r) + b(r), r.qpip_ytd), else: 0)

  # ## Quebec income tax

  def claims(r, e) do
    q = r.quebec
    %{e: q.claim || e.quebec.basic_amount, q: q.fund_shares, l: q.additional_tax, j: q.annual_deductions, k1: q.authorized_credits}
  end

  # The pay as Quebec's calculation sees it: `I` is what Quebec tax is on.
  def for_quebec_tax(r, e) do
    y = bonus(r, e)

    %{
      y
      | pay: %{
          y.pay
          | f: r.quebec.pension_contributions || r.pension_contributions,
            i: quebec_pay(r),
            adj_pi: pensionable(r) - quebec_pay(r),
            adj_gross: pensionable(r) - quebec_pay(r)
        }
    }
  end

  # The commission in this pay: all of it for Form TD1X, unless it is given.
  def commission_part(r), do: r.quebec.commission || if(r.commission, do: r.pay, else: 0)

  # What this pay adds to `G` in section 2.2.
  def variable_pay(r) do
    quebec_pay(r) - commission_part(r) + QuebecTax.commission_pay(commission_part(r), r.quebec.commission_percent)
  end

  # The year's totals for section 2.2, with this pay.
  def totals(r, e, p, n) do
    q = edition(r, e)
    y = for_quebec_tax(r, e)
    v = r.varies
    iytd = r.quebec.pay_ytd || if(v, do: v.pay_ytd, else: 0)
    fytd = r.quebec.deductions_ytd || if(v, do: v.pension_contributions_ytd, else: 0)
    csa = r.quebec.additional_qpp_ytd || if(v, do: v.additional_cpp_ytd, else: 0)

    %{
      p: p,
      n: n,
      g: iytd + variable_pay(r),
      f: fytd + (r.quebec.pension_contributions || r.pension_contributions) + r.earlier_lump_deductions + f3(r),
      csa: csa + QuebecTax.csa(q, y),
      b: r.earlier_lump_sums + b(r),
      csb: r.earlier_lump_additional_cpp + QuebecTax.csb(q, y),
      m: r.quebec.tax_ytd
    }
  end

  # Quebec tax by section 2.2. With a lump sum, method 1 gives one amount for the two together, unless the year's
  # total is under the basic amount: then the lump sum has 7%.
  def quebec_varies(e, r, p, n) do
    q = edition(r, e)
    u = totals(r, e, p, n)
    y = for_quebec_tax(r, e)

    if 0 < b(r) and round_div(p * u.g, n) + u.b <= q.quebec.basic_amount do
      w = %{QuebecTax.without(u, b(r), QuebecTax.csb(q, y)) | f: u.f - f3(r)}
      %{pay: QuebecTax.tax_varies(q, claims(r, e), w), lump: QuebecTax.flat(y)}
    else
      %{pay: QuebecTax.tax_varies(q, claims(r, e), u), lump: 0}
    end
  end

  # Quebec tax by section 2.1.
  def quebec_fixed(e, r) do
    q = edition(r, e)
    y = for_quebec_tax(r, e)

    g = %{
      pr: r.quebec.periods_left || y.pay.p,
      g1: r.quebec.accrued_pay,
      f1: r.quebec.accrued_deductions,
      h1: r.quebec.accrued_workers_deduction,
      csa1: r.quebec.accrued_additional_qpp
    }

    %{
      pay: QuebecTax.tax_on_pay(q, claims(r, e), y),
      lump: if(r.lump_sum, do: QuebecTax.tax_on_lump(q, claims(r, e), y, g), else: 0)
    }
  end

  # Quebec income tax. `nil` for a commission with no `P` and `n`.
  def quebec_tax(e, r) do
    cond do
      r.commission == nil and r.varies == nil -> quebec_fixed(e, r)
      r.pay_periods != nil and r.period_number != nil -> quebec_varies(e, r, r.pay_periods, r.period_number)
      true -> nil
    end
  end

  # ## Federal tax, and the tax of a province other than Quebec

  @none %{pay: 0, lump: 0}

  # The tax parts: federal, provincial, and whether there are two parts.
  def taxes(e, r) do
    q = edition(r, e)

    cond do
      r.commission != nil ->
        x = to_commission(r, e, r.commission)

        if qc?(r) do
          {%{pay: Quebec.commission_fed(q, x), lump: 0}, @none, true}
        else
          {%{pay: Commission.fed_tax(q, x), lump: 0}, %{pay: Commission.prov_tax(q, x), lump: 0}, true}
        end

      r.varies != nil ->
        z = cumulative(r, e, r.varies)

        if qc?(r) do
          {%{pay: Cumulative.quebec_tax(q, z), lump: Cumulative.quebec_bonus_tax(q, z)}, @none, true}
        else
          {%{pay: Cumulative.tax(q, z), lump: Cumulative.bonus_tax(q, z)}, @none, false}
        end

      r.lump_sum == nil ->
        x = salary(r, e)

        if qc?(r) do
          {%{pay: round_div(Quebec.salary_t1(q, x), x.p), lump: 0}, @none, true}
        else
          {%{pay: Deduction.fed_tax(q, x), lump: 0}, %{pay: Deduction.prov_tax(q, x), lump: 0}, true}
        end

      true ->
        y = bonus(r, e)

        if qc?(r) do
          d = Quebec.bonus(q, y)
          {%{pay: d.fed, lump: d.fed_b}, @none, true}
        else
          d = Bonus.deductions(q, y)
          {%{pay: d.fed, lump: d.fed_b}, %{pay: d.prov, lump: d.prov_b}, true}
        end
    end
  end

  # ## The whole calculation, for a request that `check` accepts

  def compute(e, r) do
    q = edition(r, e)
    {fed, other, split} = taxes(e, r)
    prov = if qc?(r), do: quebec_tax(e, r), else: other
    lump = r.lump_sum != nil
    ein = r.employer
    c = c(r, e)
    c2 = c2(r, e)
    ei = ei(r, e)
    qpip = qpip(r, e)
    due = eligible(r) + b(r)
    all = max(r.pay, max(pensionable(r), max(insurable(r), quebec_pay(r)))) + b(r)
    subject = if r.pension_income, do: 0, else: all

    fund =
      case {qc?(r), ein.health_fund} do
        {true, {total, sector}} ->
          %Pay.HealthFund{
            rate: Employer.hsf_rate(q, sector, total),
            contribution: Employer.hsf_after(ein.health_fund_relief, q, sector, total, ein.health_fund_pay || subject)
          }

        _ ->
          nil
      end

    wcb =
      with rate when rate != nil <- ein.workers_comp_rate, top when top != nil <- wcb_maximum(e, r) do
        a = Employer.wcb_assessable(top, ein.workers_comp_pay || subject, ein.workers_comp_ytd)
        %Pay.WorkersComp{assessable: a, premium: Employer.wcb_premium(rate, a)}
      end

    payroll_tax =
      cond do
        r.territorial_pay != nil -> Employer.territorial_tax(r.territorial_pay)
        has_payroll_tax?(r) -> Employer.territorial_tax(subject)
        true -> nil
      end

    # On Form TD1X these deductions are for the year, not from this payment.
    taken = if r.commission, do: 0, else: r.pension_contributions + r.support_payments + r.union_dues + f3(r)

    %Pay{
      tax: prov && fed.pay + prov.pay,
      lump_tax: if(lump, do: prov && fed.lump + prov.lump),
      federal_tax: if(split, do: fed.pay),
      provincial_tax: if(split, do: prov && prov.pay),
      federal_lump_tax: if(split and lump, do: fed.lump),
      provincial_lump_tax: if(split and lump, do: prov && prov.lump),
      cpp: c,
      cpp2: c2,
      ei: ei,
      qpip: qpip,
      employer_cpp: c,
      employer_cpp2: c2,
      employer_ei: Employer.ei(ein.ei_multiple, ei),
      employer_qpip: if(qc?(r), do: Employer.qpip(q, due, ein.qpip_ytd || Employer.qpip_ytd(q, r.qpip_ytd)), else: 0),
      health_fund: fund,
      workers_comp: wcb,
      territorial_tax: payroll_tax,
      net_pay:
        prov &&
          (r.cash_pay || r.pay) + b(r) - taken - r.additional_tax - (fed.pay + prov.pay) - (fed.lump + prov.lump) - c - c2 - ei - qpip -
            (payroll_tax || 0)
    }
  end

  # ## What is refused

  # Every amount in the request, by field, in the order of `amounts` in the Lean source. A field of a struct in
  # the request has the struct's field in front, such as `:"quebec.claim"`.
  def amounts(r) do
    x = r.extras
    q = r.quebec
    m = r.employer

    [
      pay: r.pay,
      pension_contributions: r.pension_contributions,
      support_payments: r.support_payments,
      union_dues: r.union_dues,
      additional_tax: r.additional_tax,
      pensionable_months: r.pensionable_months,
      pensionable_ytd: r.pensionable_ytd,
      cpp_ytd: r.cpp_ytd,
      cpp2_ytd: r.cpp2_ytd,
      ei_ytd: r.ei_ytd,
      other_plan_cpp_ytd: r.other_plan_cpp_ytd,
      other_plan_cpp2_ytd: r.other_plan_cpp2_ytd,
      qpip_ytd: r.qpip_ytd,
      earlier_lump_sums: r.earlier_lump_sums,
      earlier_lump_deductions: r.earlier_lump_deductions,
      earlier_lump_additional_cpp: r.earlier_lump_additional_cpp,
      "extras.northern_residents_deduction": x.northern_residents_deduction,
      "extras.other_deductions": x.other_deductions,
      "extras.federal_credits": x.federal_credits,
      "extras.provincial_credits": x.provincial_credits,
      "extras.federal_fund_shares": x.federal_fund_shares,
      "extras.provincial_fund_shares": x.provincial_fund_shares,
      "extras.dependants": x.dependants,
      "quebec.fund_shares": q.fund_shares,
      "quebec.additional_tax": q.additional_tax,
      "quebec.annual_deductions": q.annual_deductions,
      "quebec.authorized_credits": q.authorized_credits,
      "quebec.accrued_pay": q.accrued_pay,
      "quebec.accrued_deductions": q.accrued_deductions,
      "quebec.accrued_workers_deduction": q.accrued_workers_deduction,
      "quebec.accrued_additional_qpp": q.accrued_additional_qpp,
      "quebec.tax_ytd": q.tax_ytd,
      "quebec.commission_percent": q.commission_percent,
      "employer.ei_multiple": m.ei_multiple
    ] ++
      given(
        pay_periods: r.pay_periods,
        period_number: r.period_number,
        pensionable_pay: r.pensionable_pay,
        insurable_pay: r.insurable_pay,
        qpip_eligible_pay: r.qpip_eligible_pay,
        whole_pay: r.whole_pay,
        cash_pay: r.cash_pay,
        federal_claim: r.federal_claim,
        provincial_claim: r.provincial_claim,
        insurable_ytd: r.insurable_ytd,
        "quebec.claim": q.claim,
        "quebec.pension_contributions": q.pension_contributions,
        "quebec.taxable_pay": q.taxable_pay,
        "quebec.periods_left": q.periods_left,
        "quebec.pay_ytd": q.pay_ytd,
        "quebec.deductions_ytd": q.deductions_ytd,
        "quebec.additional_qpp_ytd": q.additional_qpp_ytd,
        "quebec.commission": q.commission,
        "employer.qpip_ytd": m.qpip_ytd,
        "employer.health_fund": fund_payroll(m.health_fund),
        "employer.health_fund_pay": m.health_fund_pay,
        territorial_pay: r.territorial_pay,
        last_regular_pay: r.last_regular_pay,
        "employer.workers_comp_rate": m.workers_comp_rate,
        "employer.workers_comp_pay": m.workers_comp_pay
      ) ++
      ["employer.workers_comp_ytd": m.workers_comp_ytd] ++
      given("employer.workers_comp_maximum": m.workers_comp_maximum) ++
      lump_amounts(r.lump_sum) ++ varies_amounts(r.varies) ++ commission_amounts(r.commission)
  end

  defp given(pairs), do: Enum.reject(pairs, fn {_k, v} -> v == nil end)

  defp fund_payroll({total, _sector}), do: total
  defp fund_payroll(nil), do: nil

  defp lump_amounts(nil), do: []
  defp lump_amounts(l), do: ["lump_sum.amount": l.amount, "lump_sum.deductions": l.deductions] ++ given("lump_sum.retro_periods": l.retro_periods)

  defp varies_amounts(nil), do: []

  defp varies_amounts(v) do
    [
      "varies.pay_ytd": v.pay_ytd,
      "varies.pension_contributions_ytd": v.pension_contributions_ytd,
      "varies.support_payments_ytd": v.support_payments_ytd,
      "varies.additional_cpp_ytd": v.additional_cpp_ytd,
      "varies.union_dues_ytd": v.union_dues_ytd,
      "varies.tax_ytd": v.tax_ytd,
      "varies.lump_tax_ytd": v.lump_tax_ytd
    ] ++
      given(
        "varies.periods_total": v.periods_total,
        "varies.pensionable_ytd": v.pensionable_ytd,
        "varies.insurable_ytd": v.insurable_ytd,
        "varies.qpip_eligible_ytd": v.qpip_eligible_ytd
      )
  end

  defp commission_amounts(nil), do: []

  defp commission_amounts(c) do
    [
      "commission.annual_remuneration": c.annual_remuneration,
      "commission.annual_expenses": c.annual_expenses,
      "commission.annual_pension_contributions": c.annual_pension_contributions
    ] ++
      given(
        "commission.days_since_last": c.days_since_last,
        "commission.annual_pensionable": c.annual_pensionable,
        "commission.annual_insurable": c.annual_insurable,
        "commission.annual_qpip_eligible": c.annual_qpip_eligible,
        "commission.annual_whole": c.annual_whole
      )
  end

  # A request of the wrong shape is the caller's mistake, and not a pay that the rules refuse: it raises.
  defp types!(r) do
    if r.place not in @places, do: raise(ArgumentError, "place must be one of #{inspect(@places)}, and is #{inspect(r.place)}")

    for {name, module} <- [extras: Request.Extras, quebec: Request.Quebec, employer: Request.Employer] do
      if not is_struct(Map.fetch!(r, name), module), do: raise(ArgumentError, "#{name} must be a #{inspect(module)}")
    end

    for {name, module} <- [lump_sum: Request.LumpSum, varies: Request.Varies, commission: Request.Commission] do
      value = Map.fetch!(r, name)
      if value != nil and not is_struct(value, module), do: raise(ArgumentError, "#{name} must be a #{inspect(module)} or nil")
    end

    for k <- @flags, not is_boolean(Map.fetch!(r, k)), do: raise(ArgumentError, "#{k} must be true or false")

    case r.employer.health_fund do
      nil -> :ok
      {total, sector} when is_integer(total) and sector in [:general, :primary, :public] -> :ok
      other -> raise ArgumentError, "employer.health_fund must be {annual_payroll, :general | :primary | :public} or nil, and is #{inspect(other)}"
    end

    if r.employer.health_fund_relief not in [:none, :half, :full] do
      raise ArgumentError, "employer.health_fund_relief must be :none, :half or :full, and is #{inspect(r.employer.health_fund_relief)}"
    end

    for {k, v} <- amounts(r), not is_integer(v), do: raise(ArgumentError, "#{k} must be an integer, and is #{inspect(v)}")
    :ok
  end

  defp refuse(true, error), do: throw({:refused, error})
  defp refuse(false, _error), do: :ok

  defp err(code, message), do: Error.new(code, message)

  # Refuses a request that the rules have no meaning for. The order is that of `check` in the Lean source.
  @spec check(PayrollCa.Edition.t(), Request.t()) :: :ok | {:error, Error.t()}
  def check(e, r) do
    checks(e, r)
    :ok
  catch
    {:refused, error} -> {:error, error}
  end

  defp checks(e, r) do
    for {k, v} <- amounts(r), do: refuse(v < 0, Error.negative(k))
    refuse(12 < r.pensionable_months, err(:pensionable_months, "pensionable_months must be from 0 to 12"))
    refuse(Employer.ei_multiple() < r.employer.ei_multiple, err(:ei_multiple, "employer.ei_multiple must be at most 14000"))
    refuse(10_000 < r.quebec.commission_percent, err(:commission_percent, "quebec.commission_percent must be at most 10000"))
    refuse((r.whole_pay || pensionable(r)) < pensionable(r), whole_pay())

    refuse(
      r.earlier_lump_sums < r.earlier_lump_deductions,
      err(:earlier_lump_deductions, "earlier_lump_deductions must not be more than earlier_lump_sums")
    )

    refuse(quebec_pay(r) < (r.quebec.commission || 0), quebec_commission())

    if p = r.pay_periods do
      refuse(p <= 0 or 366 < p, pay_periods())
      if n = r.period_number, do: refuse(n <= 0 or p < n, period_number())
    end

    refuse(
      r.last_regular_pay != nil != lump_alone?(r),
      err(:last_regular_pay, "last_regular_pay is needed for a lump sum with no pay, and only then")
    )

    refuse(
      r.employer.health_fund_relief != :none and e.effective.year not in Employer.relief_years(),
      err(:health_fund_relief, "the health services fund exemption is for 2026 and 2027 only")
    )

    refuse(
      r.employer.workers_comp_rate != nil and wcb_maximum(e, r) == nil,
      err(:workers_comp_maximum, "no maximum on file for workers' compensation there in that year: give employer.workers_comp_maximum")
    )

    if not qc?(r) do
      refuse(
        r.qpip_eligible_pay != nil or r.quebec.taxable_pay != nil or r.qpip_exempt,
        err(:quebec_only, "qpip_eligible_pay, quebec.taxable_pay and qpip_exempt are for Quebec only")
      )

      refuse(r.quebec.commission != nil, quebec_commission())
    end

    refuse(
      r.moved and r.insurable_ytd == nil,
      err(:insurable_ytd, "after a move between Quebec and another province insurable_ytd is needed, 0 if there is none")
    )

    case r.commission do
      nil -> check_pay(e, r)
      c -> check_commission(r, c)
    end
  end

  defp check_commission(r, c) do
    refuse(r.lump_sum != nil or r.varies != nil, commission())
    refuse(c.annual_remuneration <= 0, commission())
    refuse(366 < (c.days_since_last || 0), commission())
    pensionable = c.annual_pensionable || c.annual_remuneration
    refuse((c.annual_whole || pensionable) < pensionable, whole_pay())
    refuse(r.period_number != nil != (r.pay_periods != nil), pay_periods())
    refuse(r.pay_periods != nil and not qc?(r), pay_periods())
  end

  defp check_pay(e, r) do
    refuse(r.pay_periods == nil, pay_periods())

    if v = r.varies do
      refuse(r.period_number == nil, period_number())
      refuse((v.periods_total || r.period_number) < r.period_number, period_number())
      refuse(r.formula_claims, formula_claims())
      refuse(r.lump_sum != nil and r.lump_sum.retro_periods != nil, lump_sum())
      refuse(b(r) < f3(r), lump_deductions())
    else
      refuse(r.quebec.commission != nil, quebec_commission())
    end

    if l = r.lump_sum do
      refuse(r.formula_claims, formula_claims())
      if n = l.retro_periods, do: refuse(n <= 0 or l.amount <= 0, lump_sum())
      refuse(r.pay + l.amount <= 0, lump_sum())
      pr = r.quebec.periods_left || 1
      refuse(pr <= 0 or r.pay_periods < pr, err(:periods_left, "quebec.periods_left must be from 1 to pay_periods"))

      if r.varies == nil do
        {fed, other, _split} = taxes(e, r)
        alone = %{r | lump_sum: nil}
        rest = l.amount - (c(r, e) - c(alone, e)) - (ei(r, e) - ei(alone, e)) - fed.lump - other.lump
        refuse(0 < l.deductions and rest < l.deductions, lump_deductions())
      end
    end
  end

  defp whole_pay, do: err(:whole_pay, "the whole pay must not be less than the pensionable pay")

  defp quebec_commission do
    err(:quebec_commission, "quebec.commission must not be more than the pay, and needs pay that varies or a commission in Quebec")
  end

  defp pay_periods, do: err(:pay_periods, "pay_periods must be from 1 to 366; with a commission it is for Quebec only, with period_number")
  defp period_number, do: err(:period_number, "period_number must be from 1 to pay_periods, and at most varies.periods_total")

  defp commission do
    err(:commission, "a commission needs annual_remuneration above zero, days_since_last of at most 366, and no lump sum or pay that varies")
  end

  defp formula_claims, do: err(:formula_claims, "formula_claims does not cover a lump sum or pay that varies")
  defp lump_sum, do: err(:lump_sum, "the lump sum must be positive, and a retroactive increase cannot be with pay that varies")
  defp lump_deductions, do: err(:lump_deductions, "the lump sum's deductions must not be more than the lump sum less the CPP, EI and tax on it")
end
