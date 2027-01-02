defmodule Credo.CrashOnErrorTest do
  use ExUnit.Case, async: false

  @moduletag slow: :integration

  @fixture "test/fixtures/crash_on_error"

  test "it reports the issues of all other checks when given --no-crash-on-error" do
    exec = Credo.Test.IntegrationTest.run(["--working-dir", @fixture, "--no-crash-on-error"])

    assert [%{check: Credo.Check.Readability.ModuleDoc}] = Credo.Execution.get_issues(exec)
  end
end
