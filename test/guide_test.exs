# `doctest_file` came with Elixir 1.15. The check is outside the module, so an older compiler never sees the macro.
if Version.match?(System.version(), ">= 1.15.0") do
  defmodule PayrollCa.GuideTest do
    use ExUnit.Case, async: true

    doctest_file("docs/guide.md")
  end
end
