# Tests tagged `:oracle` compare random requests with the Lean oracle. They need `PAYROLL_ORACLE`.
ExUnit.start(exclude: if(System.get_env("PAYROLL_ORACLE"), do: [], else: [:oracle]))
