defmodule Credo.Check.Runner do
  @moduledoc false

  # This module is responsible for running checks based on the context represented
  # by the current `Credo.Execution`.

  alias Credo.Check.Runner.RelevantFiles
  alias Credo.CLI.Output.UI
  alias Credo.Execution

  require Credo.Execution.Timing, as: Timing

  @doc """
  Runs all checks on all source files (according to the config).
  """
  def run(%Execution{} = exec) do
    {all_check_tuples, _, _} = Execution.checks(exec)

    check_tuples_by_starting_phase =
      all_check_tuples
      |> Enum.group_by(fn {check, _params} -> check.starting_phase() end)
      |> Enum.sort_by(fn {key, _check_tuples} -> key end)

    Enum.each(check_tuples_by_starting_phase, &run_checks_in_starting_phase(exec, &1))

    :ok
  end

  defp run_checks_in_starting_phase(%Execution{} = exec, {_starting_phase, check_tuples}) do
    buckets = Enum.group_by(check_tuples, fn {check, _params} -> check.managed_traversal() end)

    checks_wo_managed_traversal = Map.get(buckets, false, [])

    [
      Task.async_stream(checks_wo_managed_traversal, &run_check(exec, &1), timeout: :infinity, ordered: false),
      __MODULE__.ManagedTraversal.AST.to_stream(exec, Map.get(buckets, :ast)),
      __MODULE__.ManagedTraversal.Tokens.to_stream(exec, Map.get(buckets, :tokens))
    ]
    |> Enum.reject(&is_nil/1)
    |> Stream.concat()
    |> Stream.run()
  end

  defp run_check(%Execution{} = exec, {check, params}) do
    Timing.span exec, "check", task: exec.private.current_task, check: check do
      do_run_check(exec, {check, params})
    end
  end

  defp do_run_check(exec, {check, params}) do
    source_files = RelevantFiles.for_check(exec, check, params)

    try do
      check.run_on_all_source_files(exec, source_files, params)
    rescue
      error ->
        warn_about_failed_run(check, source_files)

        if exec.config.crash_on_error do
          reraise error, __STACKTRACE__
        else
          []
        end
    end
  end

  defp warn_about_failed_run(check, %Credo.SourceFile{} = source_file) do
    UI.warn("Error while running #{check} on #{source_file.filename}")
  end

  defp warn_about_failed_run(check, _) do
    UI.warn("Error while running #{check}")
  end
end
