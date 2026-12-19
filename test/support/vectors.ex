defmodule PayrollCa.Test.Vectors do
  @moduledoc false
  # Reads the cases of lean-payroll-ca. They are not in the package: `PAYROLL_SPEC_VECTORS_DIR` names their
  # folder, and `../lean-payroll-ca/vectors` is the default.

  def dir do
    System.get_env("PAYROLL_SPEC_VECTORS_DIR") || Path.expand("../../../lean-payroll-ca/vectors", __DIR__)
  end

  def read_json(name), do: dir() |> Path.join(name) |> File.read!() |> Jason.decode!()

  @doc "The cases of a `.jsonl` file, one for each line."
  def read_cases(name) do
    dir()
    |> Path.join(name)
    |> File.stream!()
    |> Stream.map(&String.trim/1)
    |> Stream.reject(&(&1 == ""))
    |> Enum.map(&Jason.decode!/1)
  end

  @doc "The number of cases that `summary.json` gives for a file."
  def count(name), do: read_json("summary.json")["files"][name]["cases"]
end
