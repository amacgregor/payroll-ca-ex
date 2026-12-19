defmodule PayrollCa.Edition do
  @moduledoc """
  The amounts of one edition of CRA's guide T4127, with Quebec's amounts from guide TP-1015.F.

  An edition takes effect on January 1 or July 1. Get the edition for a pay date with `for_date/1`, and pass it
  to `PayrollCa.calculate/2`.

      iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2027-03-12])
      iex> edition.id
      "2027-01"
      iex> PayrollCa.Edition.for_date(~D[2028-01-01])
      :error

  ## Fields

  | Field | What it is |
  |---|---|
  | `id` | The edition's name, such as `"2027-01"`. Spec: `edition` |
  | `effective` | The date the edition takes effect. Spec: `effective` |
  | `credit_floor` | Whether the CPP and EI credits are on at least the year-to-date contributions. Spec: `creditFloor` |
  | `fed` | Federal amounts. Spec: `fed` |
  | `cpp` | Canada Pension Plan amounts. Spec: `cpp` |
  | `ei` | Employment Insurance amounts. Spec: `ei` |
  | `quebec` | Quebec's amounts. Spec: `quebec` |
  | `provinces` | The amounts of each province and territory outside Quebec, by its atom. Spec: `provinces` |

  The last five are the maps of `vectors/amounts.json` in lean-payroll-ca, with keys in snake case. Money is in
  cents, and rates are in basis points unless the key says otherwise.
  """

  @enforce_keys [:id, :effective, :credit_floor, :fed, :cpp, :ei, :quebec, :provinces]
  defstruct @enforce_keys

  @type t :: %__MODULE__{
          id: String.t(),
          effective: Date.t(),
          credit_floor: boolean,
          fed: map,
          cpp: map,
          ei: map,
          quebec: map,
          provinces: %{atom => map}
        }

  # `min_cent` is whether a positive contribution is at least one cent. TP-1015.F says so for QPP, and
  # `PayrollCa.Rules.Quebec.for_quebec/1` turns it on.
  @editions (for a <- PayrollCa.Data.Amounts.editions() do
               %{
                 __struct__: __MODULE__,
                 id: a.edition,
                 effective: Date.from_iso8601!(a.effective),
                 credit_floor: a.credit_floor,
                 fed: a.fed,
                 cpp: Map.put(a.cpp, :min_cent, false),
                 ei: Map.put(a.ei, :min_cent, false),
                 quebec: a.quebec,
                 provinces: a.provinces
               }
             end)

  @doc """
  Every edition on file, oldest first.

      iex> Enum.map(PayrollCa.Edition.all(), & &1.id)
      ["2024-01", "2025-01", "2025-07", "2026-01", "2026-07", "2027-01"]
  """
  @spec all() :: [t]
  def all, do: @editions

  @doc """
  The edition in force on a date, or `:error` if none is on file.

  A date is only served by an edition of the same year. A year with no edition gives `:error`, and not the
  amounts of an earlier year. Spec: `date`.

      iex> {:ok, edition} = PayrollCa.Edition.for_date(~D[2026-07-01])
      iex> edition.id
      "2026-07"
      iex> PayrollCa.Edition.for_date(~D[2023-12-31])
      :error
  """
  @spec for_date(Date.t()) :: {:ok, t} | :error
  def for_date(%Date{} = date) do
    @editions
    |> Enum.filter(&(Date.compare(&1.effective, date) != :gt and &1.effective.year == date.year))
    |> List.last()
    |> found()
  end

  @doc """
  The edition with this name, or `:error`. Spec: `edition`.

      iex> {:ok, edition} = PayrollCa.Edition.named("2025-07")
      iex> edition.effective
      ~D[2025-07-01]
      iex> PayrollCa.Edition.named("2025-03")
      :error
  """
  @spec named(String.t()) :: {:ok, t} | :error
  def named(id) when is_binary(id), do: @editions |> Enum.find(&(&1.id == id)) |> found()

  defp found(nil), do: :error
  defp found(edition), do: {:ok, edition}
end
