# Canadian payroll deductions in Elixir

[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/amacgregor/payroll-ca-ex/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/amacgregor/payroll-ca-ex/actions/workflows/ci.yml)
[![Hex](https://img.shields.io/hexpm/v/payroll_ca.svg)](https://hex.pm/packages/payroll_ca)
[![HexDocs](https://img.shields.io/badge/hex-docs-blue.svg)](https://payroll-ca.hexdocs.pm)

You give `payroll_ca` one pay. It tells you what to withhold and what the employer owes.
After the year, it fills in the T4 and RL-1 slips.

It follows the published formulas of the Canada Revenue Agency (guide T4127) and Revenu Québec (guide TP-1015.F).
Money is in integer cents. The library has no run-time dependencies and no floating point.

```elixir
{:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])

# $4,000.00 every two weeks in British Columbia, with a bonus of $5,000.00.
{:ok, pay} =
  PayrollCa.Request.salary(:bc, 26, 400_000,
    federal_claim: 2_000_000,
    provincial_claim: 1_500_000,
    union_dues: 2_500,
    cpp_ytd: 350_000,
    ei_ytd: 95_000,
    bonus: 500_000
  )
  |> PayrollCa.calculate(edition)

pay.tax       # on the regular pay
pay.lump_tax  # on the bonus
pay.net_pay
```

## Installation

Add it to `mix.exs`. It needs Elixir 1.14 or later.

```elixir
{:payroll_ca, "~> 0.1"}
```

## What it does

It handles one pay, in any province or territory, for pay dates from January 2024 to December 2027.

* federal and provincial income tax, and Quebec income tax
* CPP or QPP, the second contribution, EI and QPIP, for the employee and the employer
* bonuses and retroactive increases, pay that varies, and commissions with Form TD1X
* Quebec's health services fund, workers' compensation premiums, and the payroll tax of the Northwest Territories and
  Nunavut
* take-home pay

After the year, each kind of work has a module.

| Module | What it does |
|---|---|
| `PayrollCa.Slips` | T4 and RL-1 slips for one employee's year, from the pays you stored |
| `PayrollCa.Review` | The CRA's yearly review of the CPP and EI on a slip |
| `PayrollCa.Summary` | The T4 Summary, and the RL-1 summary for 2024 to 2026 |
| `PayrollCa.PayrollTax` | Yearly payroll taxes on employers in four provinces, and the territorial payroll tax for a year |
| `PayrollCa.Clergy` | The clergy residence deduction of form T1223 |
| `PayrollCa.Pension` | Past service pension adjustments |

The library gives you the amounts. It does not write the files that the CRA or Revenu Québec takes, and it files
nothing.

## Read these first

| Page | What it has |
|---|---|
| [Guide](docs/guide.md) | An example for each kind of pay. Every example runs as a test |
| [Limits](docs/limits.md) | What the library assumes, what it leaves to you, what it refuses and what nobody could check |
| [Quebec and the rest of Canada](docs/quebec.md) | How the two agencies' rules differ, and where their calculators differ from their guides |
| [Field reference](docs/field-reference.md) | Every field, with its symbol in T4127 or TP-1015.F |

Start with Limits. The library does arithmetic and does not replace a payroll professional. Some answers still have to
come from you, such as which benefits are taxable and how many pays the year has.

## Where the rules come from

The rules were first written in Lean 4, in [lean-payroll-ca](https://github.com/amacgregor/lean-payroll-ca). That project
proves properties of the rules and checks them against the governments' calculators. This library is a port of its
`specVersion` 5.1.2, which is tag `v5.1.2`. The Rust port is [payroll-ca](https://crates.io/crates/payroll-ca), and the
two use the same field names.

The published formulas decide every amount. Each agency also has a calculator, and the calculators sometimes return
something else. The library does not follow them.

## Tests

The test cases live in lean-payroll-ca, not in this package. Point the tests at them.

```sh
PAYROLL_SPEC_VECTORS_DIR=$PWD/../lean-payroll-ca/vectors mix test
```

That folder is the default, so a checkout beside this one needs no setting. The tests run 9,619 cases and have to match
every amount. They also check that each of 289 bad requests is refused.

A second test compares random requests with the Lean oracle. Build the oracle in lean-payroll-ca with
`lake build oracle`, then run this.

```sh
PAYROLL_ORACLE=$PWD/../lean-payroll-ca/.lake/build/bin/oracle mix test --only oracle
```

`PAYROLL_DIFF_CASES` sets the number of requests and `PAYROLL_DIFF_SEED` the seed.

## A new `specVersion`

```sh
python3 scripts/sync_spec.py ../lean-payroll-ca
python3 scripts/field_reference.py ../lean-payroll-ca
```

The first script writes `lib/payroll_ca/data/amounts.ex` from `vectors/amounts.json` and updates `spec-lock.json`.

The second writes `docs/field-reference.md`. It stops if the spec has a field that this library lacks.

After that, port the changed rules from the Lean source and run the tests. The rules are in `lib/payroll_ca/rules/`,
with the names that they have in Lean.

## Writing the documents

Check the pages with [Vale](https://vale.sh) before you commit.

```sh
vale README.md docs/guide.md docs/limits.md docs/quebec.md
```

Keep sentences under 25 words. Say one thing per sentence, and say it plainly.
