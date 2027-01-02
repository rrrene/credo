defmodule Credo.Check.RunnerTest do
  # `Credo.run/1` mutates global state (e.g. `Credo.CLI.Output.Shell`), so this must not run concurrently with other tests
  use Credo.Test.Case, async: false

  alias Credo.Test.IntegrationTest

  @moduletag slow: :disk_io

  # Both files in this fixture lack a `@moduledoc`, but the fixture's config
  # excludes `lib/excluded.ex` from `Credo.Check.Readability.ModuleDoc`.
  @fixture "test/fixtures/check_files_excluded_only"

  test "it applies a check's `files: %{excluded: ...}` param when run on a subdirectory (like an umbrella app)" do
    # Running on a subdirectory of the cwd means the source files' names (relative to the cwd)
    # differ from their paths relative to the working dir.
    exec = IntegrationTest.run([@fixture])

    filenames =
      exec
      |> Credo.Execution.get_issues()
      |> Enum.map(&{&1.check, Path.relative_to_cwd(&1.filename)})

    assert [{Credo.Check.Readability.ModuleDoc, Path.join(@fixture, "lib/included.ex")}] == filenames
  end

  # `IoInspect` uses `managed_traversal: :ast`, `LargeNumbers` uses `managed_traversal: :tokens`.
  @managed_fixture "test/fixtures/check_files_managed_traversal"

  test "it applies a check's `files: %{included: ...}` glob with braces to checks using managed traversal" do
    assert [
             {Credo.Check.Readability.LargeNumbers, "lib/nested/nested.ex"},
             {Credo.Check.Warning.IoInspect, "lib/nested/nested.ex"}
           ] == run_managed_fixture("brace.exs")
  end

  test "it applies a check's `files: %{excluded: ...}` relative to the working dir to checks using managed traversal" do
    assert [
             {Credo.Check.Readability.LargeNumbers, "lib/top.ex"},
             {Credo.Check.Warning.IoInspect, "lib/top.ex"}
           ] == run_managed_fixture("excluded.exs")
  end

  defp run_managed_fixture(config_file) do
    ["--working-dir", @managed_fixture, "--config-file", Path.join(@managed_fixture, config_file)]
    |> IntegrationTest.run()
    |> Credo.Execution.get_issues()
    |> Enum.map(&{&1.check, &1.filename |> Path.expand() |> Path.relative_to(Path.expand(@managed_fixture))})
    |> Enum.sort()
  end
end
