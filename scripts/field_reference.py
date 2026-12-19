"""Write docs/field-reference.md from scripts/names/*.json and the documentation of each module.

    python3 scripts/field_reference.py ../lean-payroll-ca

scripts/names/ pairs each public field with its names in the spec: struct -> [[field, [the spec's names],
"request" or "result"]]. What a field is comes from the table or the list in its module's `@moduledoc`.

The script stops if the spec has a request field that is not in scripts/names/, or if the documentation of a field
does not have its name in the spec.
"""
import json
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
spec = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else root.parent / "lean-payroll-ca").resolve()

# names file -> (title, the module that its short struct names are in, the spec's request schemas)
SURFACES = [
    ("per_pay", "One pay", "PayrollCa", ["request"]),
    ("slips", "T4 and RL-1 slips", "PayrollCa.Slips", ["t4-request"]),
    ("review", "The CRA's yearly review", "PayrollCa.Review", ["pier-request"]),
    ("summary", "The T4 Summary and the RL-1 summary", "PayrollCa.Summary", ["t4-summary-request", "rl1-summary-request"]),
    ("payroll_tax", "Yearly payroll taxes", "PayrollCa.PayrollTax", ["payroll-tax-request", "territorial-request"]),
    ("clergy", "The clergy residence deduction", "PayrollCa.Clergy", ["clergy-request"]),
    ("pension", "Pension adjustments", "PayrollCa.Pension", ["pspa-request"]),
]

modules = {}
for path in sorted((root / "lib").rglob("*.ex")):
    text = path.read_text()
    names = re.findall(r"^defmodule ([\w.]+) do", text, re.M)
    if len(names) == 1:
        modules[names[0]] = text


def documented(module):
    """field -> what its module's documentation says, from a table row or a list item."""
    m = re.search(r'@moduledoc (?:~S)?"""\n(.*?)\n  """', modules[module], re.S)
    if not m:
        sys.exit(f"{module} has no documentation")
    found = {}
    for line in re.sub(r"\n {6,}(?=\S)", " ", m.group(1)).splitlines():
        line = line.strip()
        if row := re.match(r"\| `(\w+)` \|(.*)\|$", line):
            found.setdefault(row.group(1), row.group(2).split(" | ")[-1].strip())
        elif item := re.match(r"\* `(\w+)`: (.*)$", line):
            text = item.group(2)
            found.setdefault(item.group(1), text[0].upper() + text[1:])
    return found


def top_keys(name):
    return set(json.loads((spec / f"schema/{name}.schema.json").read_text()).get("properties", {}))


out = [
    "# Field reference",
    "",
    "Every field of a request and of a result, with its name in",
    "[lean-payroll-ca](https://github.com/amacgregor/lean-payroll-ca). That name is the symbol of the CRA's T4127 or Revenu",
    "Québec's TP-1015.F where the guide has one, and it is the key in the test cases. `Q` in front of a symbol is for",
    "Quebec's own one: `QE` is `E` in TP-1015.F.",
    "",
    "`scripts/field_reference.py` writes this file. Do not edit it.",
    "",
    "Money is in cents.",
]
total, done = 0, {}
for file, title, prefix, schemas in SURFACES:
    names = json.loads((root / f"scripts/names/{file}.json").read_text())
    options, elsewhere = names.pop("options", {}), names.pop("elsewhere", {})
    used = {k for fields in names.values() for _, keys, _ in fields for k in keys} | set(elsewhere)
    missing = sorted(set().union(*map(top_keys, schemas)) - used)
    if missing:
        sys.exit(f"{file}: the spec has {missing} and scripts/names/{file}.json does not")
    out += ["", f"## {title}"]
    for struct, fields in names.items():
        module = struct if struct.startswith("PayrollCa") else f"{prefix}.{struct}"
        if module not in modules:
            # A struct that two surfaces share, such as the pension plan, is in the other one's module.
            elsewhere_in = [m for m in modules if m.endswith(f".{struct}")]
            if len(elsewhere_in) != 1:
                sys.exit(f"{file}: no module {module}")
            module = elsewhere_in[0]
        if module in done:
            out += ["", f"### `{module}`, again", "", f"The same struct as under \"{done[module]}\"."]
            continue
        done[module] = title
        docs = documented(module)
        out += ["", f"### `{module}`", "", "| Field | Spec | What it is |", "|---|---|---|"]
        for field, keys, _ in fields:
            if field not in docs:
                sys.exit(f"{module} does not document {field}")
            what, _, named = docs[field].partition("Spec:")
            for k in keys:
                if not re.search(rf"`{re.escape(k)}`", named):
                    sys.exit(f"{module}: the documentation of {field} does not end with Spec: `{k}`")
            out.append(f"| `{field}` | {', '.join(f'`{k}`' for k in keys)} | {what.strip()} |")
            total += 1
    if options:
        out += ["", "### Options that set other fields", "", "| Option | What it sets |", "|---|---|"]
        out += [f"| `{k}` | {', '.join(f'`{x}`' for x in v)} |" for k, v in options.items()]
    if elsewhere:
        out += ["", "### In another form", "", "| Spec | Here |", "|---|---|"]
        out += [f"| `{k}` | {v} |" for k, v in elsewhere.items()]
out += ["", "The spec's oracle also reports the steps between, such as `A`, `T1` and `K2`. This library does not.", ""]
(root / "docs").mkdir(exist_ok=True)
(root / "docs/field-reference.md").write_text("\n".join(out))
print(f"{total} fields")
