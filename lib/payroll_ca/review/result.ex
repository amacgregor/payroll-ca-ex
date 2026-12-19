defmodule PayrollCa.Review.Result do
  @moduledoc """
  What the earnings on a slip require, and how far the slip is below or above it. Money is in cents.

  The CPP amounts are `nil` for a slip for Quebec, and for the slips of a year with pay in Quebec only.

    * `cpp_required`: the employee's CPP that the earnings require. Spec: `C`
    * `cpp_short`: how much the CPP on the slip is below it. Spec: `shortC`
    * `cpp_over`: how much the CPP on the slip is above it. Spec: `overC`
    * `cpp2_required`: the employee's CPP2 that the earnings require. Spec: `C2`
    * `cpp2_short`: how much the CPP2 on the slip is below it. Spec: `shortC2`
    * `cpp2_over`: how much the CPP2 on the slip is above it. Spec: `overC2`
    * `ei_required`: the employee's EI that the earnings require. Spec: `EI`
    * `ei_short`: how much the EI on the slip is below it. Spec: `shortEI`
    * `ei_over`: how much the EI on the slip is above it. Spec: `overEI`
    * `owed`: what the employer owes: the employee's and the employer's shares of everything short. Amounts over are not taken off. Spec: `owed`
  """

  @enforce_keys [:ei_required, :ei_short, :ei_over, :owed]
  defstruct [:cpp_required, :cpp_short, :cpp_over, :cpp2_required, :cpp2_short, :cpp2_over, :ei_required, :ei_short, :ei_over, :owed]

  @type t :: %__MODULE__{
          cpp_required: integer | nil,
          cpp_short: integer | nil,
          cpp_over: integer | nil,
          cpp2_required: integer | nil,
          cpp2_short: integer | nil,
          cpp2_over: integer | nil,
          ei_required: integer,
          ei_short: integer,
          ei_over: integer,
          owed: integer
        }

  @doc false
  # The result of `PayrollCa.Rules.Pier.check/1`.
  @spec of(PayrollCa.Rules.Pier.output()) :: t
  def of(x) do
    {c, c2} = x.cpp || {%{}, %{}}

    %__MODULE__{
      cpp_required: c[:required],
      cpp_short: c[:short],
      cpp_over: c[:over],
      cpp2_required: c2[:required],
      cpp2_short: c2[:short],
      cpp2_over: c2[:over],
      ei_required: x.ei.required,
      ei_short: x.ei.short,
      ei_over: x.ei.over,
      owed: x.owed
    }
  end
end
