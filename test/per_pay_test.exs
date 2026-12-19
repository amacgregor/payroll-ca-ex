defmodule PayrollCa.PerPayTest do
  # Every per-pay case of lean-payroll-ca: the result must match `expected`, and `errors.jsonl` must be refused.
  use ExUnit.Case, async: true

  alias PayrollCa.Test.{PerPay, Vectors}

  @files ~w(2024-01.jsonl 2025-01.jsonl 2025-07.jsonl 2026-01.jsonl 2026-07.jsonl 2027-01.jsonl formula-claims.jsonl
            t4127-only.jsonl quebec-webras.jsonl quebec-rules.jsonl lump-alone.jsonl employer.jsonl)

  # Checks every case of a file, and that the file has the number of cases in `summary.json`.
  for file <- @files do
    test file do
      file = unquote(file)
      cases = Vectors.read_cases(file)
      assert length(cases) == Vectors.count(file), "#{file}: summary.json has another number of cases"

      bad =
        cases
        |> Enum.with_index(1)
        |> Enum.flat_map(fn {c, line} ->
          case PerPay.run(c["input"]) do
            {:ok, r, x} ->
              case PerPay.differences(c["expected"], r, x) do
                [] -> []
                diff -> ["line #{line}: #{Enum.join(diff, "; ")}\n  #{Jason.encode!(c["input"])}"]
              end

            {who, why} ->
              ["line #{line}: refused by the #{who}: #{inspect(why)}\n  #{Jason.encode!(c["input"])}"]
          end
        end)

      assert bad == [], "#{file}: #{length(bad)} of #{length(cases)} cases differ\n#{bad |> Enum.take(12) |> Enum.join("\n")}"
    end
  end

  test "the 12 files have every per-pay case" do
    assert @files |> Enum.map(&Vectors.count/1) |> Enum.sum() == 6845
  end

  test "errors.jsonl" do
    cases = Vectors.read_cases("errors.jsonl")
    assert length(cases) == 101
    runs = Enum.map(cases, &{&1, PerPay.run(&1["input"])})
    accepted = for {c, {:ok, _, _}} <- runs, do: "#{c["error"]}: #{Jason.encode!(c["input"])}"
    assert accepted == [], "#{length(accepted)} of #{length(cases)} requests were not refused\n#{Enum.join(accepted, "\n")}"
    library = Enum.count(runs, &match?({_, {:library, %PayrollCa.Error{}}}, &1))
    adapter = Enum.count(runs, &match?({_, {:adapter, _}}, &1))
    assert library + adapter == length(cases)
    IO.puts("errors.jsonl: the library refused #{library} requests, and the adapter refused #{adapter} that the API cannot express")
  end

  test "the adapter knows every request key of the schema" do
    schema = Vectors.dir() |> Path.join("../schema/request.schema.json") |> File.read!() |> Jason.decode!()
    assert Enum.sort(Map.keys(schema["properties"])) == Enum.sort(PerPay.keys())
  end
end
