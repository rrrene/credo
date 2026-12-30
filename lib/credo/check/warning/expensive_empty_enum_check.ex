defmodule Credo.Check.Warning.ExpensiveEmptyEnumCheck do
  use Credo.Check,
    id: "EX5003",
    base_priority: :high,
    explanations: [
      # TODO: improve checkdoc
      check: """
      Checking if the size of the enum is `0` (or not `0`) can be very expensive,
      since you are determining the exact count of elements.

      Checking if an enum is empty should be done by using

          Enum.empty?(enum)

      or

          list == []


      For `Enum.count/2`: Checking if an enum doesn't contain specific elements should
      be done by using

          not Enum.any?(enum, condition)

      """
    ],
    managed_traversal: :ast

  @operators [:==, :!=, :===, :!==, :>, :<, :>=, :<=]

  def handle_walk({op, meta, [lhs, rhs]} = ast, ctx) when op in @operators do
    cond do
      expensive_call = expensive_call(lhs) ->
        if empty_comparison?(op, rhs, :left) do
          {ast, put_issue(ctx, issue_for(ctx, meta, expensive_call))}
        else
          {ast, ctx}
        end

      expensive_call = expensive_call(rhs) ->
        if empty_comparison?(op, lhs, :right) do
          {ast, put_issue(ctx, issue_for(ctx, meta, expensive_call))}
        else
          {ast, ctx}
        end

      true ->
        {ast, ctx}
    end
  end

  def handle_walk(ast, ctx) do
    {ast, ctx}
  end

  # Any comparison against 0 is an emptiness check, as are `count >= 1`,
  # `count < 1`, `1 <= count` and `1 > count`.
  defp empty_comparison?(_op, 0, _side), do: true
  defp empty_comparison?(op, 1, :left) when op in [:>=, :<], do: true
  defp empty_comparison?(op, 1, :right) when op in [:<=, :>], do: true
  defp empty_comparison?(_op, _value, _side), do: false

  # Returns {trigger, suggestion} for `Enum.count/1`, `Enum.count/2` and
  # `length/1` calls, including when the enum/list is piped into them.
  defp expensive_call({:|>, _, [_input, call]}), do: expensive_call(call, :piped)
  defp expensive_call(call), do: expensive_call(call, :direct)

  defp expensive_call({{:., _, [{:__aliases__, _, [:Enum]}, :count]}, _, args}, :direct)
       when is_list(args) and length(args) == 1,
       do: {"Enum.count", "`Enum.empty?/1`"}

  defp expensive_call({{:., _, [{:__aliases__, _, [:Enum]}, :count]}, _, args}, :direct)
       when is_list(args) and length(args) == 2,
       do: {"Enum.count", "`not Enum.any?/2`"}

  defp expensive_call({{:., _, [{:__aliases__, _, [:Enum]}, :count]}, _, args}, :piped)
       when is_list(args) and length(args) == 0,
       do: {"Enum.count", "`Enum.empty?/1`"}

  defp expensive_call({{:., _, [{:__aliases__, _, [:Enum]}, :count]}, _, args}, :piped)
       when is_list(args) and length(args) == 1,
       do: {"Enum.count", "`not Enum.any?/2`"}

  defp expensive_call({:length, _, args}, :direct) when is_list(args) and length(args) == 1,
    do: {"length", "comparing against an empty list"}

  defp expensive_call({:length, _, args}, :piped) when is_list(args) and length(args) == 0,
    do: {"length", "comparing against an empty list"}

  defp expensive_call(_call, _kind), do: nil

  defp issue_for(ctx, meta, {trigger, suggestion}) do
    format_issue(
      ctx,
      message: "Using `#{trigger}/1` is expensive, prefer #{suggestion}.",
      trigger: trigger,
      line_no: meta[:line]
    )
  end
end
