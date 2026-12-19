defmodule PayrollCa.Request.Varies do
  @moduledoc """
  Pay that varies: what T4127's Option 2 needs. The amounts are for the year so far, without this pay. Money is
  in cents.

  ## Fields

  | Field | Default | What it is |
  |---|---|---|
  | `pay_ytd` | 0 | Pay so far this year. Spec: `IYTD` |
  | `periods_total` | `nil` | Pay periods in the year for the projection, if not `pay_periods`. Spec: `NTOTAL` |
  | `pension_contributions_ytd` | 0 | Pension contributions so far. Spec: `FYTD` |
  | `support_payments_ytd` | 0 | Support payments so far. Spec: `F2YTD` |
  | `additional_cpp_ytd` | 0 | Additional CPP on regular pay so far. Spec: `F5AYTD` |
  | `union_dues_ytd` | 0 | Union dues so far. Spec: `U1YTD` |
  | `tax_ytd` | 0 | Tax withheld so far. In Quebec, the federal tax only. Spec: `M` |
  | `lump_tax_ytd` | 0 | Tax withheld on lump sums so far. Spec: `M1` |
  | `pensionable_ytd` | `nil` | Pensionable earnings so far, if not `pay_ytd`. Spec: `PEYTD` |
  | `insurable_ytd` | `nil` | Insurable earnings so far, if not `pay_ytd`. Spec: `IEYTD` |
  | `qpip_eligible_ytd` | `nil` | Earnings eligible for QPIP so far, if not the insurable earnings. Spec: `IPYTD` |
  """

  defstruct pay_ytd: 0,
            periods_total: nil,
            pension_contributions_ytd: 0,
            support_payments_ytd: 0,
            additional_cpp_ytd: 0,
            union_dues_ytd: 0,
            tax_ytd: 0,
            lump_tax_ytd: 0,
            pensionable_ytd: nil,
            insurable_ytd: nil,
            qpip_eligible_ytd: nil

  @type t :: %__MODULE__{
          pay_ytd: integer,
          periods_total: integer | nil,
          pension_contributions_ytd: integer,
          support_payments_ytd: integer,
          additional_cpp_ytd: integer,
          union_dues_ytd: integer,
          tax_ytd: integer,
          lump_tax_ytd: integer,
          pensionable_ytd: integer | nil,
          insurable_ytd: integer | nil,
          qpip_eligible_ytd: integer | nil
        }
end
