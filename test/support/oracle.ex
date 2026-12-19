defmodule PayrollCa.Test.Oracle do
  @moduledoc false
  # Runs the Lean oracle of lean-payroll-ca, for tests that compare random requests with it. `PAYROLL_ORACLE` is
  # the path of the binary. The tests that need it are skipped when it is not set.

  def path, do: System.get_env("PAYROLL_ORACLE")

  def cases(default \\ 20_000), do: String.to_integer(System.get_env("PAYROLL_DIFF_CASES") || "#{default}")
  def seed(default \\ 1), do: String.to_integer(System.get_env("PAYROLL_DIFF_SEED") || "#{default}")

  @doc """
  Sends each request to `oracle <command>`, one JSON object on a line, and returns the decoded answers in order.
  `command` is `nil` for the per-pay oracle, which takes no argument.
  """
  def run(command, requests) do
    # The process id keeps two test runs at the same time apart.
    file = Path.join(System.tmp_dir!(), "payroll-ca-oracle-#{System.pid()}-#{System.unique_integer([:positive])}.jsonl")
    File.write!(file, Enum.map(requests, &[Jason.encode!(&1), "\n"]))

    try do
      script = if command, do: ~s("$0" "$1" < "$2"), else: ~s("$0" < "$2")
      {out, 0} = System.cmd("sh", ["-c", script, path(), command || "", file])
      out |> String.split("\n", trim: true) |> Enum.map(&Jason.decode!/1)
    after
      File.rm(file)
    end
  end
end
