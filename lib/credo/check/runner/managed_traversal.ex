defmodule Credo.Check.Runner.ManagedTraversal do
  alias Credo.Check.Runner.RelevantFiles
  alias Credo.Execution

  @doc """
  Returns a list of `{source_file, check_tuples}` with the checks that should run on each source file.
  """
  def source_files_with_checks(exec, check_tuples) do
    check_tuples_by_filename =
      check_tuples
      |> Enum.reverse()
      |> Enum.reduce(%{}, fn {check, params} = check_tuple, acc ->
        exec
        |> RelevantFiles.for_check(check, params)
        |> Enum.reduce(acc, fn source_file, acc ->
          Map.update(acc, source_file.filename, [check_tuple], &[check_tuple | &1])
        end)
      end)

    for source_file <- Execution.get_source_files(exec),
        check_tuples = check_tuples_by_filename[source_file.filename] do
      {source_file, check_tuples}
    end
  end

  def build_context_for_all_checks(source_file, check_tuples) do
    Map.new(check_tuples, fn {check, params} ->
      {check, check.build_context(source_file, params)}
    end)
  end

  def append_issues_from_context_for_all(ctx, exec) do
    issues = Enum.flat_map(ctx, fn {check, %{__ctx: _} = check_ctx} -> check.issues_from_context(check_ctx) end)

    Credo.Execution.ExecutionIssues.append(exec, issues)
  end
end
