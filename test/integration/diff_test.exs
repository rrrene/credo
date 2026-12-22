defmodule Credo.DiffTest do
  use Credo.Test.Case

  alias Credo.Test.IntegrationTest

  @moduletag slow: :integration
  @moduletag timeout: 300_000

  @fixture_integration_bare_repo "test/fixtures/integration_diff_bare_repo"
  @fixture_integration_cloned_repo "test/fixtures/integration_diff_cloned_repo"

  setup do
    if File.exists?(@fixture_integration_cloned_repo) do
      File.rm_rf!(@fixture_integration_cloned_repo)
    end

    {_, 0} =
      System.cmd(
        "git",
        [
          "clone",
          @fixture_integration_bare_repo,
          @fixture_integration_cloned_repo
        ],
        stderr_to_stdout: true
      )

    :ok
  end

  test "it should NOT report issues on --help" do
    exec = IntegrationTest.run(["diff", "--help"])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should NOT report issues on fixture" do
    exec = IntegrationTest.run(["diff", @fixture_integration_cloned_repo])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should NOT report issues on fixture (using --debug)" do
    exec = IntegrationTest.run(["diff", "--debug", @fixture_integration_cloned_repo])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should halt on fixture (using --foo)" do
    exec = IntegrationTest.run(["diff", "--foo"])

    assert exec.halted == true
  end

  test "it should NOT report issues on fixture (using --strict)" do
    exec = IntegrationTest.run(["diff", "--strict", @fixture_integration_cloned_repo])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should NOT report issues using diff command" do
    exec = IntegrationTest.run(["diff", @fixture_integration_cloned_repo])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should NOT report issues using diff command (using --strict)" do
    exec = IntegrationTest.run(["diff", "--strict", @fixture_integration_cloned_repo])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should NOT report issues using diff command (using --only)" do
    exec = IntegrationTest.run(["diff", "--only", "module", @fixture_integration_cloned_repo])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should NOT report issues using diff command (using --ignore)" do
    exec = IntegrationTest.run(["diff", "--ignore", "module", @fixture_integration_cloned_repo])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should NOT report issues using diff command (using --format json)" do
    exec = IntegrationTest.run(["diff", "--format", "json", @fixture_integration_cloned_repo])
    issues = Credo.Execution.get_issues(exec)

    assert exec.cli_options.command == "diff"
    assert issues == []
  end

  test "it should only print the SARIF of the current run (using --format sarif)" do
    sarif =
      ExUnit.CaptureIO.capture_io(fn ->
        ExUnit.CaptureLog.capture_log(fn ->
          Credo.run(["diff", "--format", "sarif", @fixture_integration_cloned_repo])
        end)
      end)

    assert %{"runs" => [run]} = Jason.decode!(sarif)
    assert run["tool"]["driver"]["name"] == "Credo"

    # the SARIF of the analysis of the previous ref (in a temporary directory) is not printed
    assert String.ends_with?(
             run["originalUriBaseIds"]["ROOTPATH"]["uri"],
             @fixture_integration_cloned_repo <> "/"
           )
  end
end
