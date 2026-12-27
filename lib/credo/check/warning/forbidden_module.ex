defmodule Credo.Check.Warning.ForbiddenModule do
  use Credo.Check,
    id: "EX5004",
    base_priority: :high,
    param_defaults: [modules: []],
    explanations: [
      check: """
      Some modules that are included by a package may be hazardous
      if used by your application.

      Use this check to allow these modules in your dependencies but
      forbid them to be used in your application.

      Examples:

      The `:ecto_sql` package includes the `Ecto.Adapters.SQL` module,
      but direct usage of the `Ecto.Adapters.SQL.query/4` function, and related functions, may
      cause issues when using Ecto's dynamic repositories.
      """,
      params: [
        modules: "List of modules or `{Module, \"Error message\"}` tuples that must not be used."
      ]
    ],
    managed_traversal: :ast

  alias Credo.Code.Name
  alias Credo.SourceFile

  def build_context(source_file, params) do
    source_file
    |> Context.build(params, __MODULE__)
    |> Context.handle_param(:modules, fn modules ->
      Map.new(modules, fn
        {module, message} -> {Name.full(module), message}
        module -> {Name.full(module), nil}
      end)
    end)
    |> Map.put(:alias_resolutions, alias_resolutions(source_file))
  end

  def handle_walk({:__aliases__, meta, modules} = ast, ctx) do
    trigger = Name.full(modules)
    module = resolved_alias(ctx, meta, trigger)
    issue = issue_if_forbidden(ctx, meta, module, trigger)

    {ast, put_issue(ctx, issue)}
  end

  def handle_walk(
        {:alias, _meta, [{{_, _, [{:__aliases__, _opts, base_alias}, :{}]}, _, aliases}]} = ast,
        ctx
      ) do
    issues =
      Enum.reduce(aliases, [], fn {:__aliases__, meta, module}, issues ->
        full_module = Name.full([base_alias, module])
        module = Name.full(module)

        if issue = issue_if_forbidden(ctx, meta, full_module, module) do
          [issue | issues]
        else
          issues
        end
      end)

    {ast, put_issue(ctx, issues)}
  end

  def handle_walk({:., meta, [erlang_module, _fun]} = ast, ctx) when is_atom(erlang_module) do
    module = Name.full(erlang_module)
    trigger = inspect(erlang_module)

    # The dot's metadata points at the `.`, so step back to the start of the module atom
    meta = Keyword.update(meta, :column, nil, &(&1 - String.length(trigger)))
    issue = issue_if_forbidden(ctx, meta, module, trigger)

    {ast, put_issue(ctx, issue)}
  end

  def handle_walk(ast, ctx), do: {ast, ctx}

  defp issue_if_forbidden(ctx, meta, module, trigger) do
    if Map.has_key?(ctx.params.modules, module) do
      issue_for(ctx, meta, module, trigger)
    end
  end

  defp issue_for(ctx, meta, module, trigger) do
    message = ctx.params.modules[module] || "The `#{trigger}` module is not allowed."

    format_issue(
      ctx,
      message: message,
      trigger: trigger,
      line_no: meta[:line],
      column: meta[:column]
    )
  end

  defp resolved_alias(ctx, meta, trigger) do
    Map.get(ctx.alias_resolutions, {meta[:line], meta[:column]}, trigger)
  end

  defp alias_resolutions(source_file) do
    {_ast, {_scopes, _as_targets, resolutions}} =
      source_file
      |> SourceFile.ast()
      |> Macro.traverse({[%{}], MapSet.new(), %{}}, &prewalk_aliases/2, &postwalk_aliases/2)

    resolutions
  end

  defp prewalk_aliases(ast, {scopes, as_targets, resolutions}) do
    scopes = maybe_push_scope(ast, scopes)
    as_targets = remember_as_target(ast, as_targets)

    resolutions =
      case ast do
        {:__aliases__, meta, parts} ->
          key = {meta[:line], meta[:column]}

          resolved =
            if MapSet.member?(as_targets, key) do
              Name.full(parts)
            else
              resolve_alias(parts, current_aliases(scopes))
            end

          Map.put(resolutions, key, resolved)

        _ ->
          resolutions
      end

    {ast, {scopes, as_targets, resolutions}}
  end

  defp postwalk_aliases({:alias, _, _} = ast, {scopes, as_targets, resolutions}) do
    {ast, {maybe_pop_scope(ast, register_as_alias(ast, scopes)), as_targets, resolutions}}
  end

  defp postwalk_aliases(ast, {scopes, as_targets, resolutions}) do
    {ast, {maybe_pop_scope(ast, scopes), as_targets, resolutions}}
  end

  defp remember_as_target({:alias, _, [_source, opts]}, as_targets) when is_list(opts) do
    case Keyword.get(opts, :as) do
      {:__aliases__, meta, _} -> MapSet.put(as_targets, {meta[:line], meta[:column]})
      _ -> as_targets
    end
  end

  defp remember_as_target(_ast, as_targets), do: as_targets

  defp maybe_push_scope(ast, scopes) do
    if scope_boundary?(ast) do
      [current_aliases(scopes) | scopes]
    else
      scopes
    end
  end

  defp maybe_pop_scope(ast, scopes) do
    if scope_boundary?(ast) do
      pop_scope(scopes)
    else
      scopes
    end
  end

  defp scope_boundary?({:fn, _, _}), do: true

  defp scope_boundary?({_form, _meta, args}) when is_list(args) do
    Enum.any?(args, &do_block?/1)
  end

  defp scope_boundary?(_ast), do: false

  defp do_block?(block) when is_list(block) do
    Keyword.keyword?(block) and Keyword.has_key?(block, :do)
  end

  defp do_block?(_block), do: false

  defp register_as_alias({:alias, _, [source, opts]}, scopes) when is_list(opts) do
    with {:__aliases__, _, [as_name]} when is_atom(as_name) <- Keyword.get(opts, :as),
         source_name when is_binary(source_name) <-
           alias_source_name(source, current_aliases(scopes)) do
      update_current_aliases(scopes, &Map.put(&1, as_name, source_name))
    else
      _ -> scopes
    end
  end

  defp register_as_alias(_ast, scopes), do: scopes

  defp alias_source_name({:__aliases__, _, parts}, aliases), do: resolve_alias(parts, aliases)
  defp alias_source_name({:__MODULE__, _, nil}, _aliases), do: "__MODULE__"
  defp alias_source_name(_source, _aliases), do: nil

  defp resolve_alias([first | rest] = parts, aliases) when is_atom(first) do
    case Map.fetch(aliases, first) do
      {:ok, resolved} when rest == [] -> resolved
      {:ok, resolved} -> resolved <> "." <> Name.full(rest)
      :error -> Name.full(parts)
    end
  end

  defp resolve_alias(parts, _aliases), do: Name.full(parts)

  defp current_aliases([current | _]), do: current
  defp current_aliases([]), do: %{}

  defp pop_scope([_current | rest]), do: rest
  defp pop_scope([]), do: []

  defp update_current_aliases([current | rest], fun), do: [fun.(current) | rest]
  defp update_current_aliases([], fun), do: [fun.(%{})]
end
