%{
  configs: [
    %{
      name: "default",
      files: %{included: ["lib/"]},
      checks: %{
        enabled: [
          {Credo.Check.Warning.IoInspect, files: %{excluded: ["lib/nested/"]}},
          {Credo.Check.Readability.LargeNumbers, files: %{excluded: ["lib/nested/"]}}
        ]
      }
    }
  ]
}
