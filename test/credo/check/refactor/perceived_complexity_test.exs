defmodule Credo.Check.Refactor.PerceivedComplexityTest do
  use Credo.Test.Case

  @described_check Credo.Check.Refactor.PerceivedComplexity

  #
  # cases NOT raising issues
  #

  test "it should NOT report a violation for __before_compile__ macro" do
    ~S'''
    defmodule CredoSampleModule do
      defmacro __before_compile__(_env) do
        quote do
          def fun1, do: 1
          def fun2, do: 2
          def fun3, do: 3
          def fun4, do: 4
          def fun5, do: 5
          def fun6, do: 6
          def fun7, do: 7
          def fun8, do: 8
          def fun9, do: 9
          def fun10, do: 10
        end
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check)
    |> refute_issues()
  end
end
