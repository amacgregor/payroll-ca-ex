# Field reference

Every field of a request and of a result, with its name in
[lean-payroll-ca](https://github.com/amacgregor/lean-payroll-ca). That name is the symbol of the CRA's T4127 or Revenu
Québec's TP-1015.F where the guide has one, and it is the key in the test cases. `Q` in front of a symbol is for
Quebec's own one: `QE` is `E` in TP-1015.F.

`scripts/field_reference.py` writes this file. Do not edit it.

Money is in cents.

## One pay

### `PayrollCa.Request`

| Field | Spec | What it is |
|---|---|---|
| `place` | `province` | Where the employee reports for work: `:ab`, `:bc`, `:mb`, `:nb`, `:nl`, `:ns`, `:nt`, `:nu`, `:on`, `:pe`, `:qc`, `:sk` or `:yt`. |
| `pay_periods` | `P` | Pay periods in the year. A commission needs it only for Quebec income tax. |
| `period_number` | `n` | The number of this pay period, from 1, for pay that varies. |
| `pay` | `I`, `G` | The pay that income tax is on. |
| `pensionable_pay` | `PI` | The pensionable part, without any lump sum, if not `pay`. |
| `insurable_pay` | `IE` | The insurable part, if not `pay`. |
| `qpip_eligible_pay` | `IP` | The part eligible for QPIP, if not the insurable part. |
| `whole_pay` | `GROSS` | The whole pay, if more than the pensionable part. The published rules do not use it. |
| `cash_pay` | `CASH` | The part that is paid in money, if not all. |
| `federal_claim` | `TC` | The federal claim amount from Form TD1, if not the basic personal amount. |
| `provincial_claim` | `TCP` | The provincial claim amount from the provincial TD1, if not the basic amount. |
| `formula_claims` | `formulaClaims` | Work out the claim amounts that are not given by T4127's formulas, as for an employee with no TD1. |
| `pension_contributions` | `F` | Contributions to a registered pension plan, RRSP or similar plan, from this pay. |
| `support_payments` | `F2` | Alimony or maintenance by court order. |
| `union_dues` | `U1` | Union dues. |
| `additional_tax` | `L` | Additional tax the employee asked for. |
| `extras` |  | The less common deductions and credits: a `PayrollCa.Request.Extras` |
| `pensionable_months` | `PM` | Months in the year that CPP or QPP applies. |
| `pensionable_ytd` | `PIYTD` | Pensionable earnings so far this year. |
| `cpp_ytd` | `D` | CPP or QPP contributions so far. |
| `cpp2_ytd` | `D2` | Second contributions (CPP2 or QPP2) so far. |
| `ei_ytd` | `D1` | EI premiums so far. |
| `insurable_ytd` | `IEYTD` | Insurable earnings so far. Needed after a move. |
| `qpip_ytd` | `QPIPYTD` | QPIP premiums so far. |
| `moved` |  | A move between Quebec and another province this year, with the same employer |
| `other_plan_cpp_ytd` | `DT` | Contributions this year to the other plan, QPP or CPP, before the move. |
| `other_plan_cpp2_ytd` | `D2T` | Second contributions this year to the other plan. |
| `cpp_exempt` | `CPPX` | Exempt from CPP or QPP. |
| `ei_exempt` | `EIX` | Exempt from EI. |
| `qpip_exempt` | `QPIPX` | Exempt from QPIP. |
| `pension_income` | `PENSION` | Pension income: no contributions. |
| `lump_sum` |  | A bonus or a retroactive increase: a `PayrollCa.Request.LumpSum` |
| `last_regular_pay` | `LASTI` | The most recent regular pay, for a lump sum with no regular pay. |
| `earlier_lump_sums` | `B1` | Earlier lump sums this year. |
| `earlier_lump_deductions` | `F4` | Deductions from the earlier lump sums. |
| `earlier_lump_additional_cpp` | `F5BYTD` | Additional CPP on the earlier lump sums. |
| `varies` | `option2` | Pay that varies: a `PayrollCa.Request.Varies`. |
| `commission` |  | A commission with Form TD1X: a `PayrollCa.Request.Commission` |
| `quebec` |  | What only Quebec's calculation uses: a `PayrollCa.Request.Quebec` |
| `employer` |  | What the employer's share needs: a `PayrollCa.Request.Employer` |
| `territorial_pay` | `PTPAY` | The pay that the payroll tax of the Northwest Territories or Nunavut is on, if not all of it. Elsewhere, what an employee earned in either one. |

### `PayrollCa.Request.LumpSum`

| Field | Spec | What it is |
|---|---|---|
| `amount` | `B`, `RETRO` | The bonus or the retroactive increase. |
| `deductions` | `F3` | Deductions taken from it, such as a pension contribution. |
| `retro_periods` | `RETRON` | For a retroactive increase, the pay periods that it is for. The published rules do not use the number. |

### `PayrollCa.Request.Varies`

| Field | Spec | What it is |
|---|---|---|
| `pay_ytd` | `IYTD` | Pay so far this year. |
| `periods_total` | `NTOTAL` | Pay periods in the year for the projection, if not `pay_periods`. |
| `pension_contributions_ytd` | `FYTD` | Pension contributions so far. |
| `support_payments_ytd` | `F2YTD` | Support payments so far. |
| `additional_cpp_ytd` | `F5AYTD` | Additional CPP on regular pay so far. |
| `union_dues_ytd` | `U1YTD` | Union dues so far. |
| `tax_ytd` | `M` | Tax withheld so far. In Quebec, the federal tax only. |
| `lump_tax_ytd` | `M1` | Tax withheld on lump sums so far. |
| `pensionable_ytd` | `PEYTD` | Pensionable earnings so far, if not `pay_ytd`. |
| `insurable_ytd` | `IEYTD` | Insurable earnings so far, if not `pay_ytd`. |
| `qpip_eligible_ytd` | `IPYTD` | Earnings eligible for QPIP so far, if not the insurable earnings. |

### `PayrollCa.Request.Commission`

| Field | Spec | What it is |
|---|---|---|
| `annual_remuneration` | `I1` | Total remuneration for the year. It must be more than zero. |
| `annual_expenses` | `E` | Expenses for the year. |
| `days_since_last` | `N` | Days since the last commission payment. |
| `annual_pension_contributions` | `FA` | Pension contributions for the year. |
| `annual_pensionable` | `PI1` | The pensionable part of the year's remuneration, if not all of it. |
| `annual_insurable` | `IE1` | The insurable part of the year's remuneration, if not all of it. |
| `annual_qpip_eligible` | `IP1` | The part of the year's remuneration eligible for QPIP, if not the insurable part. |
| `annual_whole` | `GROSS1` | The whole of the year's pay. The published rules do not use it. |

### `PayrollCa.Request.Extras`

| Field | Spec | What it is |
|---|---|---|
| `northern_residents_deduction` | `HD` | Deduction for living in a prescribed zone, from Form TD1. |
| `other_deductions` | `F1` | Other annual deductions that a tax services office authorized, such as child care. |
| `federal_credits` | `K3` | Other federal credits that a tax services office authorized, as amounts of tax. |
| `provincial_credits` | `K3P` | Other provincial credits, as amounts of tax. |
| `federal_fund_shares` | `FUND` | Cost for the year of labour-sponsored fund shares with a federal credit. |
| `provincial_fund_shares` | `FUNDP` | Cost for the year of labour-sponsored fund shares with a provincial credit. |
| `dependants` | `DEPENDANTS` | Dependants under 19 plus dependants with a disability, for Ontario. |

### `PayrollCa.Request.Quebec`

| Field | Spec | What it is |
|---|---|---|
| `claim` | `QE` | Personal tax credits from form TP-1015.3-V, if not the basic amount. |
| `fund_shares` | `QQ` | Amounts withheld this period for labour-sponsored fund shares. |
| `additional_tax` | `QL` | Additional Quebec tax the employee asked for. |
| `annual_deductions` | `QJ` | Annual deductions. |
| `authorized_credits` | `QK1` | Annual credits that Revenu Québec authorized. |
| `pension_contributions` | `QF` | Deductions from this pay for Quebec tax, if not the request's `pension_contributions`. |
| `taxable_pay` | `QI` | The part of the pay that Quebec income tax is on, if not all of it. |
| `periods_left` | `PR` | Pay periods left in the year, with this one, for a lump sum. |
| `accrued_pay` | `G1` | Pay accrued before this period, for a lump sum. |
| `accrued_deductions` | `QF1` | Deductions accrued. |
| `accrued_workers_deduction` | `H1` | Deduction for workers accrued. |
| `accrued_additional_qpp` | `CSA1` | Additional QPP on regular pay accrued. |
| `pay_ytd` | `QIYTD` | Pay so far for Quebec tax, for pay that varies, if not the federal figure. |
| `deductions_ytd` | `QFYTD` | Deductions so far for Quebec tax, if not the federal figure. |
| `additional_qpp_ytd` | `CSAYTD` | Additional QPP on regular pay so far, if not the federal figure. |
| `tax_ytd` | `QM` | Quebec tax withheld so far, for pay that varies. |
| `commission` | `COM` | The commission in this pay. |
| `commission_percent` | `COMPCT` | The percentage of the commission that counts, in hundredths of a percent, from form TP-1015.R.13.1-V. |

### `PayrollCa.Request.Employer`

| Field | Spec | What it is |
|---|---|---|
| `ei_multiple` | `ER` | The employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. |
| `qpip_ytd` | `QPIPRYTD` | The employer's QPIP premiums so far, if known. |
| `health_fund` | `HSFPAYROLL`, `HSFSECTOR` | For Quebec's health services fund: `{annual_payroll, sector}`. The first is the total payroll for the year. The second is `:general`, `:primary` (more than half of the payroll is in the primary and manufacturing sectors) or `:public`. |
| `health_fund_pay` | `HSFPAY` | The pay that the fund is on, if not all of it. |
| `health_fund_relief` | `HSFEXEMPT` | The fund's exemption for agriculture, forestry and fishing: `:none`, `:half` or `:full`. |
| `workers_comp_rate` | `WCBRATE` | The workers' compensation rate, in thousandths of a percent, so $1.30 for each $100 is 1300. |
| `workers_comp_pay` | `WCBPAY` | The assessable part of this pay, if not all of it. |
| `workers_comp_ytd` | `WCBYTD` | Assessable earnings so far this year. |
| `workers_comp_maximum` | `WCBMAX` | The maximum assessable earnings, if not the one on file. |

### `PayrollCa.Pay`

| Field | Spec | What it is |
|---|---|---|
| `tax` | `tax` | All income tax on the pay, without the additional tax that the employee asked for. `nil` if Quebec income tax could not be worked out: a commission in Quebec with no `pay_periods` and `period_number`. |
| `lump_tax` | `bonusTax` | All income tax on the lump sum. `nil` with no lump sum. |
| `federal_tax` | `fedTax` | The federal part. Pay that varies has only the total outside Quebec. |
| `provincial_tax` | `provTax` | The provincial part. In Quebec it is Quebec income tax. |
| `federal_lump_tax` | `fedBonus` | The federal part of the tax on the lump sum. |
| `provincial_lump_tax` | `provBonus` | The provincial part of the tax on the lump sum. |
| `cpp` | `C` | CPP, or QPP in Quebec. |
| `cpp2` | `C2` | The second contribution, CPP2 or QPP2. |
| `ei` | `EI` | EI. |
| `qpip` | `QPIP` | QPIP. Zero outside Quebec. |
| `employer_cpp` | `employerC` | The employer's CPP or QPP. |
| `employer_cpp2` | `employerC2` | The employer's second contribution. |
| `employer_ei` | `employerEI` | The employer's EI. |
| `employer_qpip` | `employerQPIP` | The employer's QPIP. Zero outside Quebec. |
| `health_fund` | `HSFRATE`, `HSF` | Quebec's health services fund, which the employer pays: a `PayrollCa.Pay.HealthFund`. `nil` unless the request has `employer.health_fund`. |
| `workers_comp` | `WCBBASE`, `WCB` | Workers' compensation, which the employer pays: a `PayrollCa.Pay.WorkersComp`. `nil` unless the request has `employer.workers_comp_rate`. |
| `territorial_tax` | `payrollTax` | The payroll tax of the Northwest Territories or Nunavut, which the employee pays. |
| `net_pay` | `netPay` | What the employee takes home. `nil` when `tax` is. |

### `PayrollCa.Pay.HealthFund`

| Field | Spec | What it is |
|---|---|---|
| `rate` | `HSFRATE` | The contribution rate in hundredths of a percent. |
| `contribution` | `HSF` | The contribution, in cents. |

### `PayrollCa.Pay.WorkersComp`

| Field | Spec | What it is |
|---|---|---|
| `assessable` | `WCBBASE` | The assessable earnings in this pay. |
| `premium` | `WCB` | The premium. |

### Options that set other fields

| Option | What it sets |
|---|---|
| `bonus` | `lump_sum.amount` |
| `retroactive` | `lump_sum.amount` |
| `lump_deductions` | `lump_sum.deductions` |
| `earlier_lump_sums` | `earlier_lump_sums`, `earlier_lump_deductions`, `earlier_lump_additional_cpp` |
| `varies` | `period_number`, `varies` |
| `moved` | `moved`, `other_plan_cpp_ytd`, `other_plan_cpp2_ytd`, `insurable_ytd` |
| `claims_by_formula` | `formula_claims` |
| `days_since_last` | `commission.days_since_last` |
| `quebec_periods` | `pay_periods`, `period_number` |
| `quebec_claim` | `quebec.claim` |
| `workers_comp_rate` | `employer.workers_comp_rate` |
| `workers_comp_ytd` | `employer.workers_comp_ytd` |
| `ei_multiple` | `employer.ei_multiple` |
| `health_fund` | `employer.health_fund` |
| `health_fund_relief` | `employer.health_fund_relief` |

### In another form

| Spec | Here |
|---|---|
| `edition` | PayrollCa.Edition.named/1, then pass the edition to PayrollCa.calculate/2 |
| `date` | PayrollCa.Edition.for_date/1, then pass the edition to PayrollCa.calculate/2 |
| `rules` | Not in this library, which has the published rules only |

## T4 and RL-1 slips

### `PayrollCa.Slips.Year`

| Field | Spec | What it is |
|---|---|---|
| `year` | `year` | The calendar year. |
| `pay_periods` | `P` | Pay periods in the year. |
| `pensionable_months` | `PM` | Months in the year for which CPP is required. It stays 12 for an employee hired or let go during the year. The default is 12. |
| `ei_multiple` | `ER` | The employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. The default is 14000. |
| `pays` | `pays` | Every pay, in order, each a `PayrollCa.Slips.YearPay`. The default is `[]`. |
| `plans` | `plans` | The employer's pension plans, with the employee's year in each, for box 52. Each is a `PayrollCa.Pension.Plan`. The default is `[]`. |
| `died` | `died` | Whether the employee died in the year. Then there is no box 52. The default is false. |
| `cpp_election_filed` | `CPT30` | Whether the employee filed form CPT30, or has work in types C to O of form CPT20. Then box 28 has no mark for CPP. The default is false. |
| `dental_benefits_code` | `dental` | Box 45, dental benefits offered on December 31: 1 none, 2 the employee, 3 the employee, spouse and children, 4 the employee and spouse, 5 the employee and children. The default is `nil`. |
| `employment_code` | `work` | Box 29, the employment code, for every pay of the year. See below. The default is `nil`. |
| `compensation` | `compensation` | The employee's earnings for the limit on the pension adjustment, if not the total of box 14. Only with `plans`. The default is `nil`. |

### `PayrollCa.Slips.YearPay`

| Field | Spec | What it is |
|---|---|---|
| `place` | `province` | Where the employee worked, as a lowercase atom such as `:on` or `:qc`. For an employee who works abroad it is `:us` for the United States or `:other_country`. |
| `employment_income` | `I` | Employment income for box 14, with taxable benefits and any bonus. |
| `pensionable_pay` | `PI` | Pensionable earnings, if not `employment_income`. The default is `nil`. |
| `insurable_pay` | `IE` | EI insurable earnings, if not `employment_income`. The default is `nil`. |
| `qpip_eligible_pay` | `IP` | QPIP insurable earnings, if not the EI insurable earnings. Quebec only. The default is `nil`. |
| `federal_tax` | `fedTax` | Federal income tax withheld, with the tax on any bonus. The default is 0. |
| `provincial_tax` | `provTax` | Provincial income tax withheld, with the tax on any bonus. Quebec's goes on the RL-1 slip and not on the T4 slip. The default is 0. |
| `cpp` | `C` | CPP withheld, or QPP in Quebec. The default is 0. |
| `cpp2` | `C2` | CPP2 withheld, or QPP2 in Quebec. The default is 0. |
| `ei` | `EI` | EI premium withheld. The default is 0. |
| `qpip` | `QPIP` | QPIP premium withheld. Quebec only. The default is 0. |
| `pension_contributions` | `RPP` | The employee's contributions to a registered pension plan. The default is 0. |
| `union_dues` | `U1` | Union dues. The default is 0. |
| `donations` | `DONATIONS` | Donations to registered charities, taken from the pay. The default is 0. |
| `lump_alone` | `alone` | Whether this is a bonus or a retroactive increase paid with no regular pay. The default is false. |
| `other_information` | `codes` | Amounts for "Other information" of the T4 slip, as `{code, amount}` or a map, such as `[{40, 10_000}]`. `employment_income` includes those that are in box 14 too. The default is `[]`. |
| `quebec_income` | `QI` | Income for box A of the RL-1 slip, if not `employment_income`. Quebec only. The default is `nil`. |
| `quebec_boxes` | `boxes` | Amounts for boxes J to W of the RL-1 slip, as `{letter, amount}` or a map, such as `[{"J", 5_000}]`. Quebec only. The default is `[]`. |
| `other_income` | `O` | Amounts for box O of the RL-1 slip, as `{kind, amount}` or a map, such as `[{"RJ", 50_000}]` for a retiring allowance. Quebec only. The default is `[]`. |
| `quebec_codes` | `rl1Codes` | Amounts for the blank boxes of the RL-1 slip, as `{code, amount}` or a map, such as `[{"A-1", 2_000}]`. Quebec only. The default is `[]`. |
| `days_worked` | `days` | Days worked in the week by a driver, barber or hairdresser, to estimate the insurable earnings. The default is `nil`. |
| `catch` | `catch` | A fisher's part of a catch, a `PayrollCa.Slips.Catch`. The default is `nil`. |

### `PayrollCa.Slips.Catch`

| Field | Spec | What it is |
|---|---|---|
| `type` | `type` | `:owner` for a fisher who owns or leases the boat or gear, or employs others. A quarter of the gross value comes off, then what the other crew members get, then wages. Code 78 has `gross`, and code 79 the fisher's part. `:crew` for any other fisher. Code 80 has the share of `gross`. |
| `gross` | `gross` | The gross value of the catch. For `:crew`, the value that the share is of. |
| `crew` | `crew` | What the other crew members get. For `:owner` only. The default is 0. |
| `wages` | `wages` | What employees get. For `:owner` only. The default is 0. |
| `share` | `share` | This fisher's share. The default is 10000. |

### `PayrollCa.Pension.Plan`

| Field | Spec | What it is |
|---|---|---|
| `type` | `type` | `:money_purchase`, `:profit_sharing` for a deferred profit sharing plan, or `:defined_benefit`. |
| `contributions` | `contributions` | For a money purchase plan, contributions by the employee and the employer. For a profit sharing plan, contributions by the employer. The default is 0. |
| `forfeitures` | `forfeitures` | Forfeited amounts allocated to the employee, for a money purchase or a profit sharing plan. The default is 0. |
| `surplus` | `surplus` | Surplus allocated to the employee, for a money purchase plan. The default is 0. |
| `paid_out` | `paidOut` | Amounts paid out to the employee, for a profit sharing plan. The default is 0. |
| `benefit` | `benefit` | The benefit earned in the year, for a defined benefit plan. The default is 0. |
| `offset` | `offset` | $600, or this plan's share of it, for a defined benefit plan. The default is 60000. |

### `PayrollCa.Slips.Result`

| Field | Spec | What it is |
|---|---|---|
| `t4` | `slips` | One `PayrollCa.Slips.T4` for each province of employment, in the order that the provinces first have a pay. |
| `rl1` | `rl1` | The `PayrollCa.Slips.Rl1`, if there was a pay in Quebec. `nil` if not. A worker who is not an employee has one only with fees that had Quebec income tax withheld, or commissions. |
| `review` | `check` | The CRA's yearly check of the slips together, a `PayrollCa.Review.Result`. For the pays in Quebec it is for EI only. |
| `pension_limits` | `pension` | The limits on the pension adjustment, a `PayrollCa.Slips.PensionLimits`. With `plans`, unless the employee died. `nil` if not. |

### `PayrollCa.Slips.T4`

| Field | Spec | What it is |
|---|---|---|
| `place` | `box10` | Box 10, the province of employment, as a lowercase atom such as `:on` or `:qc`. For work abroad, `:us` or `:other_country`. |
| `employment_income` | `box14` | Box 14, employment income. |
| `cpp` | `box16` | Box 16, the employee's CPP contributions. |
| `cpp2` | `box16A` | Box 16A, the employee's CPP2 contributions. |
| `qpp` | `box17` | Box 17, the employee's QPP contributions. |
| `qpp2` | `box17A` | Box 17A, the employee's QPP2 contributions. |
| `ei` | `box18` | Box 18, the employee's EI premiums. |
| `pension_contributions` | `box20` | Box 20, contributions to a registered pension plan. |
| `income_tax` | `box22` | Box 22, income tax deducted, without Quebec's. |
| `insurable_earnings` | `box24` | Box 24, EI insurable earnings, up to the maximum. It always has an amount. |
| `pensionable_earnings` | `box26` | Box 26, CPP or QPP pensionable earnings, up to the second maximum. It always has an amount. |
| `cpp_exempt` | `box28` | Box 28, the mark for CPP or QPP: no pay was subject to it. |
| `ei_exempt` | `box28` | Box 28, the mark for EI. |
| `qpip_exempt` | `box28` | Box 28, the mark for QPIP. |
| `employment_code` | `box29` | Box 29, the employment code, as the atom of `PayrollCa.Slips.Year`. |
| `union_dues` | `box44` | Box 44, union dues. |
| `dental_benefits_code` | `box45` | Box 45, dental benefits offered, from 1 to 5. |
| `donations` | `box46` | Box 46, donations. |
| `pension_adjustment` | `box52` | Box 52, the pension adjustment: this slip's share, in whole dollars. |
| `qpip` | `box55` | Box 55, the employee's QPIP premiums. |
| `qpip_insurable_earnings` | `box56` | Box 56, QPIP insurable earnings. Blank if the same as box 14 or over the maximum. |
| `other_information` | `codes` | The amounts under "Other information", as `{code, amount}` in rising order of the code. |

### `PayrollCa.Slips.Rl1`

| Field | Spec | What it is |
|---|---|---|
| `employment_income` | `boxA` | Box A, employment income. |
| `qpp` | `boxBA` | Box B.A, the employee's QPP contributions. |
| `qpp2` | `boxBB` | Box B.B, the employee's QPP2 contributions. The guide says to leave it blank if the employee did not reach the maximum of box B.A. This has what was withheld. |
| `ei` | `boxC` | Box C, the employee's EI premiums. |
| `pension_contributions` | `boxD` | Box D, contributions to a registered pension plan. |
| `income_tax` | `boxE` | Box E, Quebec income tax withheld. |
| `union_dues` | `boxF` | Box F, union dues. |
| `pensionable_earnings` | `boxG` | Box G, pensionable earnings, up to the first QPP maximum, or the second if box B.B has an amount. It always has an amount. |
| `qpip` | `boxH` | Box H, the employee's QPIP premiums. |
| `qpip_insurable_earnings` | `boxI` | Box I, QPIP insurable earnings, up to the maximum. It always has an amount. |
| `donations` | `boxN` | Box N, donations. |
| `other_income` | `boxO` | Box O, other income. |
| `other_income_code` | `codeO` | The code for box O: the kind of income, or `"RZ"` for more than one kind. |
| `lettered_boxes` | `boxJ`, `boxK`, `boxL`, `boxM`, `boxP`, `boxQ`, `boxR`, `boxS`, `boxT`, `boxV`, `boxW` | Boxes J to W that have an amount, as `{letter, amount}`: J, K, L, M, P, Q, R, S, T, V and W. |
| `blank_box_codes` | `codes` | The amounts for the blank boxes, as `{code, amount}`. Four fit on one slip. `B-1`, `B-2` and `G-2` have the CPP, the CPP2 and the pensionable earnings on the T4 slips of the other provinces. With more than one kind of income in box O, each has a code that starts with `RZ-`. |

### `PayrollCa.Slips.PensionLimits`

| Field | Spec | What it is |
|---|---|---|
| `maximum` | `most` | The lesser of the money purchase limit and 18% of earnings. |
| `excess` | `over` | How far the pension adjustment is over `maximum`. |
| `profit_sharing_maximum` | `profitSharingMost` | The lesser of half the money purchase limit and 18% of earnings. |
| `profit_sharing_excess` | `profitSharingOver` | How far the credits of the deferred profit sharing plans are over `profit_sharing_maximum`. |

## The CRA's yearly review

### `PayrollCa.Review.Slip`

| Field | Spec | What it is |
|---|---|---|
| `year` | `year` | The calendar year. |
| `place` | `province` | Box 10, the province of employment on the slip, as a lowercase atom such as `:on` or `:qc`. |
| `pensionable_months` | `PM` | Months in the year for which CPP is required. It stays 12 for an employee hired or let go during the year. If less, give `pay_periods` and `pensionable_pays`. Not in Quebec. The default is 12. |
| `pay_periods` | `P` | Pay periods in the year. Not in Quebec. The default is `nil`. |
| `pensionable_pays` | `n` | Pays with pensionable earnings, without a bonus paid on its own. With `nil` for it and for `pay_periods`, the whole year. Not in Quebec. The default is `nil`. |
| `cpp` | `box16` | Box 16, the employee's CPP contributions. Not in Quebec. The default is 0. |
| `cpp2` | `box16A` | Box 16A, the employee's CPP2 contributions. Not in Quebec. The default is 0. |
| `ei` | `box18` | Box 18, the employee's EI premiums. The default is 0. |
| `insurable_earnings` | `box24` | Box 24, EI insurable earnings. The default is 0. |
| `pensionable_earnings` | `box26` | Box 26, CPP pensionable earnings. Not in Quebec. The default is 0. |
| `ei_multiple` | `ER` | The employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. The default is 14000. |

### `PayrollCa.Review.Result`

| Field | Spec | What it is |
|---|---|---|
| `cpp_required` | `C` | The employee's CPP that the earnings require. |
| `cpp_short` | `shortC` | How much the CPP on the slip is below it. |
| `cpp_over` | `overC` | How much the CPP on the slip is above it. |
| `cpp2_required` | `C2` | The employee's CPP2 that the earnings require. |
| `cpp2_short` | `shortC2` | How much the CPP2 on the slip is below it. |
| `cpp2_over` | `overC2` | How much the CPP2 on the slip is above it. |
| `ei_required` | `EI` | The employee's EI that the earnings require. |
| `ei_short` | `shortEI` | How much the EI on the slip is below it. |
| `ei_over` | `overEI` | How much the EI on the slip is above it. |
| `owed` | `owed` | What the employer owes: the employee's and the employer's shares of everything short. Amounts over are not taken off. |

## The T4 Summary and the RL-1 summary

### `PayrollCa.Summary.T4Summary`

| Field | Spec | What it is |
|---|---|---|
| `year` | `year` | The calendar year. |
| `employment_income` | `box14` | Total of box 14, employment income. The default is 0. |
| `cpp` | `box16` | Total of box 16, the employees' CPP contributions. The default is 0. |
| `cpp2` | `box16A` | Total of box 16A, the employees' CPP2 contributions. The default is 0. |
| `ei` | `box18` | Total of box 18, the employees' EI premiums. The default is 0. |
| `pension_contributions` | `box20` | Total of box 20, contributions to registered pension plans. The default is 0. |
| `income_tax` | `box22` | Total of box 22, income tax deducted. The default is 0. |
| `pension_adjustment` | `box52` | Total of box 52, pension adjustments. It is in whole dollars. The default is 0. |
| `ei_multiple` | `ER` | The employer's EI multiple in parts per 10,000: 14000 unless the employer has a reduced rate. The default is 14000. |
| `paid` | `paid` | Line 82, what was sent to the CRA for the year. The default is 0. |

### `PayrollCa.Summary.T4SummaryResult`

| Field | Spec | What it is |
|---|---|---|
| `employment_income` | `line14` | Line 14, employment income. |
| `cpp` | `line16` | Line 16, the employees' CPP contributions. |
| `cpp2` | `line16A` | Line 16A, the employees' CPP2 contributions. |
| `ei` | `line18` | Line 18, the employees' EI premiums. |
| `employer_ei` | `line19` | Line 19, the employer's EI premiums. |
| `pension_contributions` | `line20` | Line 20, contributions to registered pension plans. |
| `income_tax` | `line22` | Line 22, income tax deducted. |
| `employer_cpp` | `line27` | Line 27, the employer's CPP contributions. |
| `employer_cpp2` | `line27A` | Line 27A, the employer's CPP2 contributions. |
| `pension_adjustment` | `line52` | Line 52, pension adjustments. |
| `total_due` | `line80` | Line 80, total deductions reported: both shares of CPP, CPP2 and EI, and the income tax. |
| `paid` | `line82` | Line 82, what was sent to the CRA. |
| `overpayment` | `line84` | Line 84, the overpayment, if more was sent than line 80. `nil` if not. |
| `balance` | `line86` | Line 86, the balance due, if less was sent than line 80. `nil` if not. |

### `PayrollCa.Summary.Rl1Summary`

| Field | Spec | What it is |
|---|---|---|
| `year` | `year` | The calendar year, from 2024 to 2026. |
| `employment_income` | `A` | Total of box A of the RL-1 slips, employment income. |
| `qpp` | `BA` | Total of box B.A of the RL-1 slips, the employees' QPP contributions. The default is 0. |
| `qpp2` | `BB` | Total of box B.B of the RL-1 slips, the employees' QPP2 contributions. The default is 0. |
| `qpip` | `H` | Total of box H of the RL-1 slips, the employees' QPIP premiums. The default is 0. |
| `qpip_insurable_earnings` | `I` | Total of box I of the RL-1 slips, QPIP insurable earnings. The default is 0. |
| `income_tax` | `E` | Total of box E of the RL-1 slips, Quebec income tax. The default is 0. |
| `rl25_income_tax` | `tax25` | Quebec income tax on RL-25 slips (box I). The default is 0. |
| `other_income_tax` | `tax2` | Quebec income tax on RL-2 slips (box J) and RL-32 slips (box D). The default is 0. |
| `qpp_paid` | `paidQPP` | Line 44, QPP reported for the year. The default is 0. |
| `qpip_paid` | `paidQPIP` | Line 45, QPIP reported for the year. The default is 0. |
| `income_tax_paid` | `paidTax` | Line 46, Quebec income tax reported for the year. The default is 0. |
| `health_fund_paid` | `paidHSF` | Line 56, health services fund contributions reported for the year. The default is 0. |
| `labour_standards_paid` | `paidLabour` | What was already paid of the contribution related to labour standards. The default is 0. |
| `total_payroll` | `HSFPAYROLL` | Line 50.1, total payroll, with that of associated employers. It sets the rate of the health services fund. |
| `health_fund_pay` | `HSFPAY` | Line 51, the pay that the health services fund is on, if not `employment_income`. The default is `nil`. |
| `sector` | `HSFSECTOR` | The employer's sector for the health services fund: `:general`, `:primary` or `:public`. The default is `:general`. |
| `health_fund_relief` | `HSFEXEMPT` | The health services fund's exemption for agriculture, forestry and fishing, in 2026 and 2027: `:none`, `:half` or `:full`. The default is `:none`. |
| `investment_project_pay` | `project` | Line 52 for a large investment project: pay that has no contribution to the health services fund. The default is 0. |
| `labour_standards_pay` | `labour` | The pay for the contribution related to labour standards. An integer is line 34 of form LE-39.0.2-V, the pay subject to the contribution, which you worked out. A list has the pay of each employee: each is cut at the year's maximum, and they are added up. It is needed: 0 for an employer that owes none. The default is `nil`. |
| `labour_standards_type` | `labourType` | Line 60.1, for 2024 only: 1 a municipality, metropolitan community or public transit authority, 2 a school service centre, school board or educational institution, 3 a daycare centre, 4 a public health and social services institution. The rate is then 0.05%. The default is `nil`. |
| `skills_fund_payroll` | `trainingPay` | Line 71, total payroll for the workforce skills development fund, if not `employment_income`. The default is `nil`. |
| `training_spent` | `training` | Eligible training expenditures this year. The default is 0. |
| `training_carried` | `trainingCarried` | Eligible training expenditures left from earlier years. The default is 0. |
| `training_certificate` | `certificate` | Whether the employer has a training initiative quality certificate, and so owes nothing to the workforce skills development fund. The default is false. |

### `PayrollCa.Summary.Rl1SummaryResult`

| Field | Spec | What it is |
|---|---|---|
| `qpp` | `line21` | Line 21, the employees' QPP contributions. |
| `employer_qpp` | `line22` | Line 22, the employer's QPP contributions. |
| `qpp2` | `line23` | Line 23, the employees' QPP2 contributions. |
| `employer_qpp2` | `line24` | Line 24, the employer's QPP2 contributions. |
| `qpp_total` | `line25` | Line 25, the total of QPP. |
| `qpip` | `line28` | Line 28, the employees' QPIP premiums. |
| `employer_qpip` | `line29` | Line 29, the employer's QPIP premiums. |
| `qpip_total` | `line30` | Line 30, the total of QPIP. |
| `income_tax` | `line35` | Line 35, Quebec income tax on RL-1 and RL-25 slips. |
| `other_income_tax` | `line36` | Line 36, Quebec income tax on RL-2 and RL-32 slips. |
| `income_tax_total` | `line37` | Line 37, the total of Quebec income tax. |
| `deductions_total` | `line38` | Line 38, the total of QPP, QPIP and Quebec income tax. |
| `deductions_paid` | `line47` | Line 47, what was reported of them for the year. |
| `deductions_balance` | `line48` | Line 48, the balance of QPP, QPIP and Quebec income tax. |
| `health_fund_pay` | `line51` | Line 51, the pay that the health services fund is on. |
| `health_fund_exempt_pay` | `line52` | Line 52, the part of it that has no contribution. |
| `health_fund_exempt_code` | `code52` | The code of line 52: `"01"` for the full exemption for agriculture, forestry and fishing, `"02"` for half, `"06"` for a large investment project. `nil` with none. |
| `health_fund_subject_pay` | `line53` | Line 53, the pay that has a contribution. |
| `health_fund_rate` | `line54` | Line 54, the rate of the contribution, in hundredths of a percent. |
| `health_fund` | `line55` | Line 55, the contribution to the health services fund. |
| `health_fund_balance` | `line57` | Line 57, the balance of the contribution to the health services fund. |
| `labour_standards` | `line63` | Line 63, the contribution related to labour standards. |
| `labour_standards_balance` | `line65` | Line 65, the balance of the contribution related to labour standards. |
| `skills_fund_payroll` | `line71` | Line 71, total payroll for the workforce skills development fund. `nil` for an employer with a certificate or a payroll of $2,000,000 or less, which owes nothing. |
| `skills_fund_required` | `line73` | Line 73, the training expenditures that the law requires: 1% of the payroll. `nil` when line 71 is. |
| `skills_fund_training` | `line74` | Line 74, the eligible training expenditures that count this year. `nil` when line 71 is. |
| `skills_fund` | `line75` | Line 75, the contribution to the workforce skills development fund. |
| `training_left` | `trainingLeft` | Training expenditures left for later years. An employer under the threshold can use this year's expenditures next year, but not older ones. `nil` with a certificate. |
| `balance` | `line80` | Line 80, the balance of the summary: lines 48, 57, 65 and 75. |

## Yearly payroll taxes

### `PayrollCa.PayrollTax.Employer`

| Field | Spec | What it is |
|---|---|---|
| `year` | `year` | The calendar year. |
| `province` | `province` | The province of the tax, as a lowercase atom: `:on`, `:bc`, `:mb` or `:nl`. |
| `payroll` | `payroll` | Total remuneration in the province for the year. |
| `charity` | `charity` | True for a registered charity in Ontario, or a charity or non-profit employer in British Columbia. There, give each qualifying location apart. The default is false. |
| `exemption_eligible` | `eligible` | False for an employer that Ontario gives no exemption, such as a public body. The default is true. |
| `group` |  | A `PayrollCa.PayrollTax.Group`, if this employer is counted with associated employers. `nil` is an employer alone. |
| `days_in_province` | `days` | Days in the year with a permanent establishment in the province, if not all. In Ontario, the days while eligible. `nil` is the whole year. |
| `group_days` | `groupDays` | With `group`, the group's days, if not all of the year. In Ontario the most days of any member, and in British Columbia the days on which at least one member had a permanent establishment there. `nil` is the whole year. |

### `PayrollCa.PayrollTax.Group`

| Field | Spec | What it is |
|---|---|---|
| `payroll` | `groupPayroll` | The payroll of all the associated employers, with this one. |
| `exemption_share` | `exemptionShare` | This employer's share of the group's exemption, 0 if they filed no agreement. |

### `PayrollCa.PayrollTax.Tax`

| Field | Spec | What it is |
|---|---|---|
| `exemption` | `exemption` | The exemption that was used. |
| `taxable` | `taxable` | The part of the payroll that the rate is on. |
| `rate` | `rate` | The rate, in thousandths of a percent: 1950 is 1.95%. |
| `tax` | `tax` | The tax for the year. |

### `PayrollCa.PayrollTax.TerritorialYear`

| Field | Spec | What it is |
|---|---|---|
| `remuneration` | `remuneration` | All the remuneration from that employer in the year. |
| `days` |  | A `PayrollCa.PayrollTax.TerritoryDays`, the days worked in the territory and the days employed. `nil` is an employee who worked there all year. |
| `outside` | `outside` | Whether the employee normally works outside the territory: the position requires it for more than half of the days. `nil` is yes when `worked` is less than half of `employed`. |

### `PayrollCa.PayrollTax.TerritoryDays`

| Field | Spec | What it is |
|---|---|---|
| `worked` | `days` | Days worked in the territory, with parts of days. |
| `employed` | `employed` | Days employed by that employer in the year. |

### `PayrollCa.PayrollTax.TerritorialTax`

| Field | Spec | What it is |
|---|---|---|
| `taxable` | `share` | The remuneration that the tax is on. |
| `tax` | `tax` | The tax for the year. |

## The clergy residence deduction

### `PayrollCa.Clergy.Residence`

| Field | Spec | What it is |
|---|---|---|
| `income` | `income` | Income from the employment, with any housing benefit or allowance. Line 1 of form T1223. |
| `months` | `months` | Months in the employment, from 0 to 12. Line 3 of form T1223. |
| `home_cost` | `cost` | Rent or fair rental value, with utilities, of a home that the employee rents or owns. Line 6 of form T1223. The default is 0. |
| `other_claims` | `claimed` | Other amounts claimed for the same home. Line 7 of form T1223. The default is 0. |
| `provided_benefit` | `provided` | The benefit, if the employer provides the home. It is part of `income`. The default is 0. |

### `PayrollCa.Clergy.Deduction`

| Field | Spec | What it is |
|---|---|---|
| `third_of_income` | `line2` | A third of the income. Line 2 of form T1223. |
| `monthly_allowance` | `line4` | $1,000 a month, up to $10,000. Line 4 of form T1223. |
| `deduction_limit` | `line5` | The most for a home that the employee rents or owns: the larger of the two. Line 5 of form T1223. |
| `net_cost` | `line8` | The cost less what is claimed. Line 8 of form T1223. |
| `own_home_deduction` | `line10` | The deduction for a home that the employee rents or owns. Line 10 of form T1223. |
| `deduction` | `deduction` | The whole deduction. |
| `taxable` | `taxable` | The year's income that tax and CPP are on. |

## Pension adjustments

### `PayrollCa.Pension.PastService`

| Field | Spec | What it is |
|---|---|---|
| `year` | `year` | The year of the event. |
| `years` | `years` | The past years, each one once, as a list of `PayrollCa.Pension.PastYear`. |
| `method` | `method` | How the adjustment is worked out: `:basic`, `:modified` or `:individual`. The default is `:basic`. |
| `transfers` | `transfers` | Qualifying transfers, for the basic and the modified method. |
| `excess_transfers` | `excess` | Excess money purchase transfers, for the basic method. |
| `non_vested_credit` | `nonVested` | The pension credit that the rule for the year of termination took off, for the modified method. |
| `benefits_paid` | `paid` | Benefits since 1990 already paid or transferred elsewhere, for the modified method. |
| `other_assets` | `assets` | Assets in the employee's RRSPs, RRIFs and money purchase plans, for an individual plan. |
| `service_years` | `service` | Years of past service, for an individual plan. |
| `age` | `age` | The employee's age, 19 or more, for an individual plan. |
| `liability` | `liability` | The actuarial liability of the past service, for an individual plan. |
| `unused_room` | `room` | Unused RRSP room at the end of the year before. It can be negative. With it, the result says whether CRA can certify the adjustment. |
| `accumulated_adjustments` | `accumulated` | PSPAs already counted this year. It needs `unused_room`. |
| `qualifying_withdrawals` | `withdrawals` | Qualifying withdrawals. It needs `unused_room`. |
| `adjustment_reversal` | `reversal` | Pension adjustment reversal. It needs `unused_room`. |

### `PayrollCa.Pension.PastYear`

| Field | Spec | What it is |
|---|---|---|
| `year` | `year` | The past year, from 1995 to the year of the event. |
| `benefit_before` | `before` | Benefit earned in the year, before the event. |
| `benefit_after` | `after` | Benefit earned in the year, after the event. |

### `PayrollCa.Pension.PastServiceAdjustment`

| Field | Spec | What it is |
|---|---|---|
| `credits_after` | `after` | Pension credits with the benefits after the event. |
| `credits_before` | `before` | Pension credits with the benefits before it. |
| `adjustment` | `pspa` | The past service pension adjustment. |
| `required_transfer` | `transfer` | The qualifying transfer that an individual plan needs. `nil` for the other methods. |
| `certification` |  | A `PayrollCa.Pension.Certification`, CRA's certification, if the request has `unused_room`. `nil` without it. |

### `PayrollCa.Pension.Certification`

| Field | Spec | What it is |
|---|---|---|
| `maximum` | `most` | The most that CRA can certify. It can be negative. |
| `certified` | `certified` | Whether the adjustment is within it. |
| `withdrawal_needed` | `withdrawal` | The smallest qualifying withdrawal that would get it certified. |

### `PayrollCa.Pension.Plan`, again

The same struct as under "T4 and RL-1 slips".

The spec's oracle also reports the steps between, such as `A`, `T1` and `K2`. This library does not.
