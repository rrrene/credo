%{
  configs: [
    %{
      name: "default",
      files: %{included: ["lib/"]},
      checks: %{
        enabled: [
          {Credo.Check.Warning.IoInspect, files: %{included: ["lib/nested/*.{ex,exs}"]}},
          {Credo.Check.Readability.LargeNumbers, files: %{included: ["lib/nested/*.{ex,exs}"]}}
        ]
      }
    }
  ]
}
