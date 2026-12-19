# Changelog

This project follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## 0.1.1 - 2026-12-19

For `specVersion` 5.1.2 of [lean-payroll-ca](https://github.com/amacgregor/lean-payroll-ca) (tag `v5.1.2`). No amount
changes.

### Changed

- The tests run the 96 new cases of `specVersion` 5.1.2. They check the rounding of the labour-sponsored fund credits
  and of Quebec's 7% threshold for pay that varies.
- The random comparison with the Lean oracle now sends mostly valid requests, more of them for Quebec, and some within
  a cent or so of the places where the rules change.

### Waiting on a publisher

- **An edition for July 2027.** The CRA and Revenu Québec publish one if rates change in July. Until then, pay dates
  from July to December 2027 use the January 2027 amounts.
- **The RL-1 summary for 2027.** Revenu Québec publishes its guide near the end of 2027. Until then, the summary
  refuses 2027. Slips and the CRA's review accept it.
- **Claim amounts by formula with a bonus.** T4127 does not say which income sets the claim amounts. The CRA has given
  no date. The request is refused.
- **Amounts for 2028.** The CRA and Revenu Québec publish them near the end of 2027. Until then,
  `PayrollCa.Edition.for_date/1` returns `:error` for 2028.

## 0.1.0 - 2026-12-19

For `specVersion` 5.1.1 of [lean-payroll-ca](https://github.com/amacgregor/lean-payroll-ca) (tag `v5.1.1`).

### Added

- `PayrollCa.calculate/2`: income tax, CPP or QPP, EI, QPIP, the employer's share and take-home pay for one pay, in
  every province and territory.
- `PayrollCa.Request`: a pay, with its options in a keyword list. It covers bonuses, retroactive increases, pay that
  varies, commissions, exemptions and moves between Quebec and another province.
- `PayrollCa.Slips`: T4 and RL-1 slips for one employee's year.
- `PayrollCa.Review`: the CRA's yearly review of the CPP and EI on a slip.
- `PayrollCa.Summary`: the T4 Summary, and the RL-1 summary for 2024 to 2026.
- `PayrollCa.PayrollTax`: yearly payroll taxes on employers in four provinces, and the territorial payroll tax for a
  year.
- `PayrollCa.Clergy`: the clergy residence deduction of form T1223.
- `PayrollCa.Pension`: past service pension adjustments.

### Waiting on a publisher

- **An edition for July 2027.** The CRA and Revenu Québec publish one if rates change in July. Until then, pay dates
  from July to December 2027 use the January 2027 amounts.
- **The RL-1 summary for 2027.** Revenu Québec publishes its guide near the end of 2027. Until then, the summary
  refuses 2027. Slips and the CRA's review accept it.
- **Claim amounts by formula with a bonus.** T4127 does not say which income sets the claim amounts. The CRA has given
  no date. The request is refused.
- **Amounts for 2028.** The CRA and Revenu Québec publish them near the end of 2027. Until then,
  `PayrollCa.Edition.for_date/1` returns `:error` for 2028.
