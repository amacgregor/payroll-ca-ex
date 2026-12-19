# Guide

Every example on this page runs as a test, so the amounts are real. Money is in cents. The pay date is in March 2027,
which uses the January 2027 edition.

For one pay, you always start the same way. Find the edition for the pay date, then build a request.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> {:ok, pay} = PayrollCa.Request.salary(:on, 26, 250_000) |> PayrollCa.calculate(edition)
iex> {pay.federal_tax, pay.provincial_tax, pay.tax}
{23_689, 12_939, 36_628}
iex> {pay.cpp, pay.ei, pay.net_pay}
{13_601, 4_100, 195_671}
```

`for_date/1` returns `:error` when no edition is on file for the date. Don't use another year's amounts then.

## Claim amounts, deductions and the year so far

Everything else about a pay goes in a keyword list. A name that does not exist raises `ArgumentError`, so a typo
cannot pass unseen.

The claim amounts come from the employee's TD1 forms. Leave them out and the employee gets the basic personal amount.

The amounts for the year so far matter too. CPP and EI stop at a yearly maximum, and the library only knows how close
the employee is if you tell it.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> request =
...>   PayrollCa.Request.salary(:bc, 26, 400_000,
...>     federal_claim: 2_000_000,
...>     provincial_claim: 1_500_000,
...>     pension_contributions: 10_000,
...>     union_dues: 2_500,
...>     pensionable_ytd: 6_000_000,
...>     cpp_ytd: 350_000,
...>     ei_ytd: 95_000
...>   )
iex> {:ok, pay} = PayrollCa.calculate(request, edition)
iex> {pay.tax, pay.cpp, pay.cpp2, pay.ei, pay.net_pay}
{70_779, 22_226, 0, 6_560, 287_935}
```

Some employees never hand in a TD1. Give `claims_by_formula: true` for them, and the library works the claim amounts
out by T4127's formulas.

## A bonus or a retroactive increase

Add the lump sum with `bonus` or `retroactive`. Its tax comes back in `lump_tax`, apart from the tax on the regular
pay. CPP and EI are worked out on the two together.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> {:ok, pay} = PayrollCa.Request.salary(:ab, 26, 250_000, bonus: 500_000) |> PayrollCa.calculate(edition)
iex> {pay.tax, pay.lump_tax, pay.net_pay}
{35_252, 143_973, 516_124}
```

A bonus paid on its own needs one more thing, the most recent regular pay. Without it the request is refused.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> alone = PayrollCa.Request.salary(:ab, 26, 0, bonus: 500_000)
iex> {:error, error} = PayrollCa.calculate(alone, edition)
iex> error.code
:last_regular_pay
iex> {:ok, pay} = alone |> PayrollCa.Request.put(last_regular_pay: 250_000) |> PayrollCa.calculate(edition)
iex> pay.lump_tax > 0
true
```

## Quebec

Use `:qc`. The result has the same fields, and some hold something else. `cpp` is QPP and `provincial_tax` is Quebec
income tax. `qpip` is the parental insurance premium, which only Quebec has.
[Quebec and the rest of Canada](quebec.md) explains the rest.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> {:ok, pay} = PayrollCa.Request.salary(:qc, 52, 120_000, quebec: [claim: 1_954_900]) |> PayrollCa.calculate(edition)
iex> {pay.federal_tax, pay.provincial_tax, pay.cpp, pay.ei, pay.qpip}
{8_996, 11_387, 7_136, 1_548, 516}
```

## A commission with Form TD1X

An employee on commission fills in Form TD1X, with the year's estimated remuneration and expenses. Pass both to
`commission`. There is no number of pay periods.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> request = PayrollCa.Request.commission(:mb, 800_000, 9_000_000, 1_200_000, days_since_last: 30)
iex> {:ok, pay} = PayrollCa.calculate(request, edition)
iex> {pay.tax, pay.net_pay}
{135_966, 606_568}
```

## Pay that varies

This is for hourly staff, and for anyone whose pay changes from one period to the next. T4127 calls the method
Option 2. It projects the year from the pay so far and takes off the tax already withheld.

Give the number of this pay period and the year before it.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> request =
...>   PayrollCa.Request.salary(:ns, 52, 130_000,
...>     varies: [period_number: 10, pay_ytd: 900_000, tax_ytd: 157_000],
...>     pensionable_ytd: 900_000,
...>     cpp_ytd: 49_500,
...>     ei_ytd: 14_760
...>   )
iex> {:ok, pay} = PayrollCa.calculate(request, edition)
iex> {pay.tax, pay.federal_tax}
{18_091, nil}
```

Outside Quebec there is one amount of tax, with no federal part and no provincial part. That is why `federal_tax` is
`nil` here.

## The employer's share

Every result has the employer's CPP and EI.

Two more amounts need a figure from you. Workers' compensation needs the employer's rate. Quebec's health services
fund needs the employer's total payroll for the year.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> {:ok, pay} = PayrollCa.Request.salary(:sk, 24, 300_000, workers_comp_rate: 1_250) |> PayrollCa.calculate(edition)
iex> {pay.employer_cpp, pay.employer_ei, pay.workers_comp.premium}
{16_411, 6_888, 3_750}
iex> {:ok, pay} = PayrollCa.Request.salary(:qc, 26, 300_000, health_fund: {250_000_000, :general}) |> PayrollCa.calculate(edition)
iex> is_integer(pay.health_fund.contribution)
true
```

## Refusals

Some requests have no meaning under the rules. `calculate` returns a `PayrollCa.Error` for those and does not guess.
Match on the `code`, because the message can change. [Limits](limits.md) lists the refusals that surprise people.

```elixir
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> {:error, error} = PayrollCa.Request.salary(:on, 26, 250_000, pensionable_months: 13) |> PayrollCa.calculate(edition)
iex> error.code
:pensionable_months
```

`PayrollCa.calculate!/2` returns the pay and raises the error.

## After the year

The sections above are for one pay. The rest of this page is for the work that comes after the last pay of the year.
Each kind of work has its own module.

### T4 and RL-1 slips

Keep the request and the result of every pay. At the end of the year, add them to a `PayrollCa.Slips.Year`.

```elixir
iex> alias PayrollCa.Slips.{Year, YearPay}
iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
iex> # 26 pays of $2,500.00 in Ontario.
iex> {year, _so_far} =
...>   Enum.reduce(1..26, {Year.new(2027, 26), {0, 0, 0}}, fn _, {year, {earned, cpp, ei}} ->
...>     request = PayrollCa.Request.salary(:on, 26, 250_000, pensionable_ytd: earned, cpp_ytd: cpp, ei_ytd: ei)
...>     pay = PayrollCa.calculate!(request, edition)
...>     {Year.add(year, YearPay.from_pay(request, pay)), {earned + 250_000, cpp + pay.cpp, ei + pay.ei}}
...>   end)
iex> {:ok, out} = PayrollCa.Slips.slips(year)
iex> [t4] = out.t4
iex> # Boxes 14, 16, 18 and 22.
iex> {t4.employment_income, t4.cpp, t4.ei, t4.income_tax}
{6_500_000, 353_626, 106_600, 952_328}
iex> out.rl1
nil
```

You get one T4 for each province that the employee worked in. `out.rl1` has the RL-1 slip when there was a pay in
Quebec.

`YearPay.from_pay/2` copies what a pay holds. It cannot know everything that a slip needs.

* It has no "Other information" codes. Add them yourself, such as code 40 for a taxable benefit.
* Its `pension_contributions` is the deduction from the pay, which can include RRSP contributions. Box 20 is for a
  registered pension plan only, so set the field yourself if the two differ.
* For pay that varies outside Quebec, the tax is one amount, and all of it goes to `federal_tax`.

You can also build a pay yourself with `YearPay.new/3`, when the year's pays come from another system.

### The CRA's yearly review

Each year the CRA checks the CPP and EI on every T4 slip. `out.review` has the same check for the slips above.

```elixir
iex> # A slip with $65,000.00 of earnings, $3,000.00 of CPP and $1,000.00 of EI.
iex> slip =
...>   PayrollCa.Review.Slip.new(2027, :on,
...>     pensionable_earnings: 6_500_000,
...>     cpp: 300_000,
...>     insurable_earnings: 6_500_000,
...>     ei: 100_000
...>   )
iex> {:ok, review} = PayrollCa.Review.review(slip)
iex> {review.cpp_required, review.cpp_short, review.ei_short}
{353_625, 53_625, 6_600}
iex> # The employee's part and the employer's.
iex> review.owed
123_090
```

A correct year can still come out a few cents short or over. Each pay rounds to the cent, and the review works on the
whole year at once. In the slips example above, the review finds 1 cent of CPP over. Expect differences of that size,
and don't treat them as mistakes.

### The T4 Summary and the RL-1 summary

Give the totals of the slips. The result has the employer's share and what is still owed.

```elixir
iex> {:ok, s} =
...>   PayrollCa.Summary.T4Summary.new(2027,
...>     employment_income: 65_000_000,
...>     cpp: 3_500_000,
...>     ei: 1_066_000,
...>     income_tax: 9_000_000,
...>     paid: 18_000_000
...>   )
...>   |> PayrollCa.Summary.calculate()
iex> {s.employer_cpp, s.employer_ei}
{3_500_000, 1_492_400}
iex> # Lines 80 and 86.
iex> {s.total_due, s.balance}
{18_558_400, 558_400}
```

The RL-1 summary also works out the health services fund, the contribution for labour standards and the workforce
skills fund. It covers 2024 to 2026. Revenu Québec has not published the guide for 2027, so that year is refused.

```elixir
iex> # $650,000.00 on the RL-1 slips, which is also the employer's total payroll.
iex> {:ok, q} =
...>   PayrollCa.Summary.Rl1Summary.new(2026, 65_000_000, 65_000_000, labour_standards_pay: 65_000_000)
...>   |> PayrollCa.Summary.calculate()
iex> # A rate of 165 is 1.65%.
iex> {q.health_fund_rate, q.health_fund, q.labour_standards, q.balance}
{165, 1_072_500, 39_000, 1_111_500}
```

### Yearly payroll taxes on employers

British Columbia, Manitoba, Newfoundland and Labrador, and Ontario tax an employer's payroll for the year. Quebec's
health services fund is with each pay, and in the RL-1 summary.

```elixir
iex> # A payroll of $1,500,000.00 in Ontario. A rate of 1,950 is 1.95%.
iex> {:ok, t} = PayrollCa.PayrollTax.Employer.new(2027, :on, 150_000_000) |> PayrollCa.PayrollTax.calculate()
iex> {t.exemption, t.taxable, t.rate, t.tax}
{100_000_000, 50_000_000, 1_950, 975_000}
```

The options include `charity`, `group` for associated employers, and `days_in_province` for an employer that was in
the province for part of the year.

The Northwest Territories and Nunavut tax the employee. `PayrollCa.calculate/2` takes that tax from each pay. For an
employee who works outside the territory too, `TerritorialYear` works out the year.

```elixir
iex> # $90,000.00 in the year, with 60 of 240 days worked in the territory.
iex> year = PayrollCa.PayrollTax.TerritorialYear.new(9_000_000, days: [worked: 60, employed: 240])
iex> {:ok, t} = PayrollCa.PayrollTax.calculate(year)
iex> {t.taxable, t.tax}
{2_250_000, 45_000}
```

### The clergy residence deduction

This is Part C of form T1223. Take the deduction off the pay before you call `PayrollCa.calculate/2`.

```elixir
iex> # Income of $53,000.00 in 12 months, and a home that costs $18,000.00 with utilities.
iex> {:ok, d} = PayrollCa.Clergy.Residence.new(5_300_000, 12, home_cost: 1_800_000) |> PayrollCa.Clergy.calculate()
iex> {d.deduction, d.taxable}
{1_766_667, 3_533_333}
```

### A past service pension adjustment

A pension plan sometimes improves the benefits for years that are already over. Give the benefit earned in each of
those years, before and after the change.

```elixir
iex> # The benefit for 2023 goes from $1,000.00 to $1,500.00.
iex> {:ok, p} = PayrollCa.Pension.PastService.new(2027, years: [{2023, 100_000, 150_000}]) |> PayrollCa.Pension.calculate()
iex> p.adjustment
450_000
```
