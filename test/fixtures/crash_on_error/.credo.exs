%{
  configs: [
    %{
      name: "default",
      files: %{included: ["lib/"]},
      requires: ["test/fixtures/crash_on_error/crashing_check.ex"],
      checks: %{
        enabled: [
          {Credo.Test.CrashingCheck, []},
          {Credo.Check.Readability.ModuleDoc, []}
        ]
      }
    }
  ]
}
