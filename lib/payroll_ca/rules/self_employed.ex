defmodule PayrollCa.Rules.SelfEmployed do
  @moduledoc false
  # Employment codes in box 29 of the T4: `TaxLean/SelfEmployed.lean`.
  #
  # Some workers get a T4 although they are not the payer's employees. The code in box 29 is 11 (a worker that a
  # placement or employment agency placed with a client), 12 (a self-employed driver of a taxi or another
  # passenger vehicle), 13 (a self-employed barber or hairdresser) or 17 (a self-employed fisher). Box 14 is
  # blank, and the gross income is under "Other information". Codes 14, 15 and 16 are for employees.

  import PayrollCa.Arith, only: [round_div: 2]

  # The codes under "Other information" for each code in box 29. 88 is income that is exempt under the Indian Act.
  @spec codes_for(integer) :: [integer]
  def codes_for(11), do: [81]
  def codes_for(12), do: [82, 88]
  def codes_for(13), do: [83, 88]
  def codes_for(17), do: [78, 79, 80, 88]
  def codes_for(_), do: []

  # Codes for workers who are not employees.
  @spec not_employees() :: [integer]
  def not_employees, do: [11, 12, 13, 17]

  # All the codes for gross income.
  @spec all() :: [integer]
  def all, do: [78, 79, 80, 81, 82, 83, 88]

  # A week's insurable earnings of a driver or a barber whose real earnings and expenses are not known: 1/390 of
  # the year's maximum for each day worked, and at most 1/78 of it.
  @spec week(integer, integer) :: integer
  def week(top, days), do: min(round_div(days * top, 390), round_div(top, 78))

  # A fisher's part of a catch. `share` is in hundredths of a percent. An owner (type 1) owns or leases the boat
  # or gear, or employs others: 25% of the gross value comes off, then what the other crew members get, then
  # wages. For any other fisher (type 2) the share is of `gross`.
  @spec fisher(boolean, integer, integer, integer, integer) :: integer
  def fisher(true, gross, crew, wages, share), do: round_div(max(0, 3 * gross - 4 * crew - 4 * wages) * share, 40_000)
  def fisher(false, gross, _crew, _wages, share), do: round_div(gross * share, 10_000)
end
