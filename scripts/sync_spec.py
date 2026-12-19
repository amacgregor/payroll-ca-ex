"""Write lib/payroll_ca/data/amounts.ex from lean-payroll-ca's vectors/amounts.json, and update spec-lock.json.

    python3 scripts/sync_spec.py ../lean-payroll-ca

The file is the amounts as one Elixir term. A key becomes an atom in snake case: `basicAmount` is `:basic_amount`
and `ON` is `:on`. The value of `kind` becomes an atom too. Every number must be an integer.
"""
import json
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent.parent
spec = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else root.parent / "lean-payroll-ca").resolve()
a = json.loads((spec / "vectors/amounts.json").read_text())


def atom(k):
    s = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", k).lower()
    if not re.fullmatch(r"[a-z][a-z0-9_]*", s):
        raise SystemExit(f"not a name: {k!r}")
    return s


def term(x, key=None, depth=0):
    pad = "  " * (depth + 1)
    if isinstance(x, bool):
        return "true" if x else "false"
    if isinstance(x, int):
        return f"{x:_}"
    if isinstance(x, str):
        return ":" + atom(x) if key == "kind" else json.dumps(x)
    if x is None:
        return "nil"
    if isinstance(x, list):
        if all(isinstance(v, int) and not isinstance(v, bool) for v in x):
            return "[" + ", ".join(term(v) for v in x) + "]"
        return "[\n" + "".join(f"{pad}{term(v, None, depth + 1)},\n" for v in x)[:-2] + "\n" + "  " * depth + "]"
    if isinstance(x, dict):
        if all(not isinstance(v, (dict, list)) for v in x.values()):
            return "%{" + ", ".join(f"{atom(k)}: {term(v, k)}" for k, v in x.items()) + "}"
        return "%{\n" + "".join(f"{pad}{atom(k)}: {term(v, k, depth + 1)},\n" for k, v in x.items())[:-2] + "\n" + "  " * depth + "}"
    raise SystemExit(f"not an integer, a string, a list or an object: {x!r}")


out = f'''defmodule PayrollCa.Data.Amounts do
  @moduledoc false
  # Written by scripts/sync_spec.py from vectors/amounts.json of lean-payroll-ca. Do not edit.

  @spec_version {json.dumps(a["specVersion"])}
  @amounts {term(a, None, 1)}

  def spec_version, do: @spec_version
  def all, do: @amounts
  def editions, do: @amounts.editions
end
'''
(root / "lib/payroll_ca/data/amounts.ex").write_text(out)

commit = subprocess.run(["git", "-C", str(spec), "rev-parse", "HEAD"], capture_output=True, text=True, check=True).stdout.strip()
tag = subprocess.run(["git", "-C", str(spec), "describe", "--tags", "--exact-match"], capture_output=True, text=True).stdout.strip()
lock = {"specVersion": a["specVersion"], "tag": tag or None, "commit": commit, "source": "https://github.com/amacgregor/lean-payroll-ca"}
(root / "spec-lock.json").write_text(json.dumps(lock, indent=2) + "\n")
print(f"{len(a['editions'])} editions, specVersion {a['specVersion']}")
