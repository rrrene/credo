defmodule Credo.Check.Refactor.PassAsyncInTestCases do
  use Credo.Check,
    id: "EX4031",
    base_priority: :normal,
    param_defaults: [
      files: %{included: ["test/**/*_test.exs", "apps/**/test/**/*_test.exs"]},
      force_comment_on_explicit_false: false,
      ignore_modules_using: [Credo.Test.Case]
    ],
    explanations: [
      check: """
      Test modules marked `async: true` are run concurrently, speeding up the
      test suite and improving productivity. This should always be done when
      possible.

      Leaving off the `async:` option silently defaults to `false`, which may make
      a test suite slower for no real reason.

      Test modules which cannot be run concurrently should be explicitly marked
      `async: false`, ideally with a comment explaining why.
      """,
      params: [
        force_comment_on_explicit_false: "Force adding a comment when `async: false` is used.",
        ignore_modules_using: "List of test case modules to ignore."
      ]
    ]

  def run(source_file, params \\ []) do
    ctx =
      source_file
      |> Context.build(params, __MODULE__)
      |> Context.handle_param(:ignore_modules_using, fn list ->
        Enum.map(list, &Credo.Code.Name.full/1)
      end)

    result = Credo.Code.prewalk(source_file, &walk/2, ctx)
    result.issues
  end

  # `use` with options
  defp walk({:use, meta, [{:__aliases__, _meta, module_namespace}, [_ | _] = options]} = ast, ctx) do
    module_name = Credo.Code.Name.last(module_namespace)
    likely_test_module? = String.ends_with?(module_name, "Case")

    if likely_test_module? && not ignored_module?(module_namespace, ctx.params) do
      case Keyword.fetch(options, :async) do
        :error ->
          {ast, put_issue(ctx, issue_for(ctx, meta, :default))}

        {:ok, false} ->
          handle_explicit_async_false(ast, ctx)

        {:ok, _not_false} ->
          {ast, ctx}
      end
    else
      {ast, ctx}
    end
  end

  # `use` without options
  defp walk({:use, meta, [{:__aliases__, _meta, module_namespace}]} = ast, ctx) do
    module_name = Credo.Code.Name.last(module_namespace)

    if String.ends_with?(module_name, "Case") and not ignored_module?(module_namespace, ctx.params) do
      {ast, put_issue(ctx, issue_for(ctx, meta, :default))}
    else
      {ast, ctx}
    end
  end

  defp walk(ast, ctx) do
    {ast, ctx}
  end

  defp ignored_module?(module_namespace, %{ignore_modules_using: ignore_modules_using}) do
    Credo.Code.Name.full(module_namespace) in ignore_modules_using
  end

  defp ignored_module?(_, _), do: false

  defp handle_explicit_async_false({:use, meta, _} = ast, ctx) do
    if ctx.params.force_comment_on_explicit_false and not has_comment?(ctx, meta[:line]) do
      {ast, put_issue(ctx, issue_for(ctx, meta, :missing_comment))}
    else
      {ast, ctx}
    end
  end

  defp has_comment?(ctx, line) do
    found_line =
      ctx.source_file
      |> Credo.Code.to_lines()
      |> Enum.find(fn {line_no, _line} -> line_no == line - 1 end)

    case found_line do
      {_line_no, line_content} -> line_content =~ ~r/^\s*#.*$/
      nil -> false
    end
  end

  defp issue_for(ctx, meta, :default) do
    issue_for(ctx, meta, "Pass an `:async` boolean option to `use` a test case module.")
  end

  defp issue_for(ctx, meta, :missing_comment) do
    issue_for(
      ctx,
      meta,
      "Tests with `async: false` need a comment explaining why they can't be run asynchronously."
    )
  end

  defp issue_for(ctx, meta, "" <> message) do
    format_issue(ctx, message: message, trigger: "use", line_no: meta[:line])
  end
end
