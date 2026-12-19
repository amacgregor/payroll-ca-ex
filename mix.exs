defmodule PayrollCa.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source "https://github.com/amacgregor/payroll-ca-ex"

  def project do
    [
      app: :payroll_ca,
      version: @version,
      elixir: "~> 1.14",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Canadian payroll deductions and year-end slips by the published formulas of T4127 and TP-1015.F, in integer cents",
      package: package(),
      docs: docs(),
      source_url: @source
    ]
  end

  def application, do: [extra_applications: []]

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # No dependency at run time.
  defp deps do
    [
      {:jason, "~> 1.4", only: :test},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false}
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{"GitHub" => @source, "Rules" => "https://github.com/amacgregor/lean-payroll-ca"},
      files: ~w(lib docs LICENSE README.md CHANGELOG.md mix.exs spec-lock.json)
    ]
  end

  defp docs do
    [
      main: "PayrollCa",
      source_ref: "v#{@version}",
      extras: ["docs/guide.md", "docs/limits.md", "docs/quebec.md", "docs/field-reference.md", "CHANGELOG.md", "LICENSE"],
      groups_for_modules: [
        "One pay": [PayrollCa, PayrollCa.Edition, PayrollCa.Error, ~r/^PayrollCa\.(Request|Pay)(\.|$)/],
        "After the year": [~r/^PayrollCa\.(Slips|Review|Summary)(\.|$)/],
        "Yearly work": [~r/^PayrollCa\.(PayrollTax|Clergy|Pension)(\.|$)/]
      ]
    ]
  end
end
