defmodule Credo.Check.Runner.ManagedTraversal.Tokens do
  alias Credo.Check.Runner.ManagedTraversal

  def to_stream(exec, checks)

  def to_stream(_, nil), do: nil
  def to_stream(_, []), do: nil

  def to_stream(%Credo.Execution{} = exec, [_ | _] = check_tuples) do
    exec
    |> ManagedTraversal.source_files_with_checks(check_tuples)
    |> Task.async_stream(&run_source_file(exec, &1), timeout: :infinity, ordered: false)
  end

  defp run_source_file(exec, {source_file, check_tuples}) do
    managed_ctx = ManagedTraversal.build_context_for_all_checks(source_file, check_tuples)

    source_file
    |> Credo.Code.Token.reduce(&handle_reduce/4, managed_ctx)
    |> ManagedTraversal.append_issues_from_context_for_all(exec)
  end

  defp handle_reduce(prev, current, next, managed_ctx) do
    managed_ctx =
      Enum.reduce(managed_ctx, managed_ctx, fn
        {check, check_ctx}, inner_managed_ctx ->
          check_ctx =
            case check.handle_reduce(prev, current, next, check_ctx) do
              %{__ctx: _} = check_ctx -> check_ctx
              {_ast, %{__ctx: _} = check_ctx} -> check_ctx
            end

          Map.put(inner_managed_ctx, check, check_ctx)
      end)

    managed_ctx
  end
end
