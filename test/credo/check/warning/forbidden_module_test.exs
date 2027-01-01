defmodule Credo.Check.Warning.ForbiddenModuleTest do
  use Credo.Test.Case

  @described_check Credo.Check.Warning.ForbiddenModule

  #
  # cases NOT raising issues
  #

  test "it should NOT report with default params" do
    ~S'''
    defmodule CredoReplicateIssue do
      alias __MODULE__.Module

      def hello do
        Module.hello()
      end
    end

    defmodule CredoReplicateIssue.Module do
      def hello, do: :world
    end
    '''
    |> to_source_file
    |> run_check(@described_check)
    |> refute_issues()
  end

  test "it should NOT report with default params /2" do
    ~S'''
    defmodule CredoSampleModule do
      alias CredoSampleModule.ForbiddenModule
      def some_function, do: ForbiddenModule.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check)
    |> refute_issues()
  end

  #
  # cases raising issues
  #

  test "it should report on inline fully qualified usage" do
    ~S'''
    defmodule CredoSampleModule do
      def some_function, do: CredoSampleModule.ForbiddenModule.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [CredoSampleModule.ForbiddenModule])
    |> assert_issue(%{line_no: 2, column: 26})
  end

  test "it should report on aliases" do
    ~S'''
    defmodule CredoSampleModule do
      alias CredoSampleModule.ForbiddenModule
      def some_function, do: ForbiddenModule.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [CredoSampleModule.ForbiddenModule])
    |> assert_issue(%{line_no: 2, column: 9})
  end

  test "it should report on grouped aliases" do
    ~S'''
    defmodule CredoSampleModule do
      alias CredoSampleModule.{AllowedModule, ForbiddenModule, ForbiddenModule2}
      def some_function, do: ForbiddenModule.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check,
      modules: [CredoSampleModule.ForbiddenModule, CredoSampleModule.ForbiddenModule2]
    )
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 2, column: 43, trigger: "ForbiddenModule"},
      %{line_no: 2, column: 60, trigger: "ForbiddenModule2"}
    ])
  end

  test "it should report on import" do
    ~S'''
    defmodule CredoSampleModule do
      import CredoSampleModule.ForbiddenModule
      def some_function, do: another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [CredoSampleModule.ForbiddenModule])
    |> assert_issue()
  end

  test "it should report on import only" do
    ~S'''
    defmodule CredoSampleModule do
      import CredoSampleModule.ForbiddenModule, only: [another_function: 0]
      def some_function, do: another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [CredoSampleModule.ForbiddenModule])
    |> assert_issue()
  end

  test "it should display a custom message" do
    ~S'''
    defmodule CredoSampleModule do
      def some_function, do:
        CredoSampleModule.ForbiddenModule.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [{CredoSampleModule.ForbiddenModule, "my message"}])
    |> assert_issue(%{message: "my message"})
  end

  test "it should work with multiple forbidden modules" do
    ~S'''
    defmodule CredoSampleModule do
      def some_function, do: CredoSampleModule.ForbiddenModule.another_function()
      def some_function2, do: CredoSampleModule.ForbiddenModule2.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check,
      modules: [CredoSampleModule.ForbiddenModule, CredoSampleModule.ForbiddenModule2]
    )
    |> assert_issues()
  end

  test "it warns on usage of a forbidden Erlang module" do
    ~S'''
    defmodule CredoSampleModule do
      def some_function, do: :ets.new(:table, [:set, :public])
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [:ets])
    |> assert_issue(%{line_no: 2, column: 26, message: "The `:ets` module is not allowed."})
  end

  test "it should report calls made through alias ... as:" do
    ~S'''
    defmodule CredoReplicateIssue do
      alias Process, as: P

      def run do
        P.put(:key, :value)
        P.get(:key)
        P.delete(:key)
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [Process])
    |> assert_issues(4)
    |> assert_issues_match([
      %{line_no: 2, column: 9, trigger: "Process"},
      %{line_no: 5, column: 5, trigger: "P"},
      %{line_no: 6, column: 5, trigger: "P"},
      %{line_no: 7, column: 5, trigger: "P"}
    ])
  end

  test "it should report calls made through a multi-segment alias ... as:" do
    ~S'''
    defmodule CredoSampleModule do
      alias CredoSampleModule.ForbiddenModule, as: F
      def some_function, do: F.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [CredoSampleModule.ForbiddenModule])
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 2, column: 9, trigger: "CredoSampleModule.ForbiddenModule"},
      %{line_no: 3, column: 26, trigger: "F"}
    ])
  end

  test "it should report nested submodule references through alias ... as:" do
    ~S'''
    defmodule CredoSampleModule do
      alias Foo.Bar, as: B
      def some_function, do: B.Sub.fun()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [Foo.Bar.Sub])
    |> assert_issue(%{line_no: 3, column: 26, trigger: "B.Sub"})
  end

  test "it should not apply alias ... as: from another module in the same file" do
    ~S'''
    defmodule Aliased do
      alias Process, as: P
      def run, do: P.get(:key)
    end

    defmodule NotAliased do
      def run, do: P.get(:key)
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [Process])
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 2, column: 9, trigger: "Process"},
      %{line_no: 3, column: 16, trigger: "P"}
    ])
  end

  test "it should resolve alias ... as: inherited by a nested module" do
    ~S'''
    defmodule Outer do
      alias Process, as: P

      defmodule Inner do
        def run, do: P.get(:key)
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [Process])
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 2, column: 9, trigger: "Process"},
      %{line_no: 5, column: 18, trigger: "P"}
    ])
  end

  test "it should not leak alias ... as: from a nested module" do
    ~S'''
    defmodule Outer do
      defmodule Inner do
        alias Process, as: P
        def run, do: P.get(:key)
      end

      def run, do: P.get(:key)
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [Process])
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 3, column: 11, trigger: "Process"},
      %{line_no: 4, column: 18, trigger: "P"}
    ])
  end

  test "it should not leak alias ... as: from another function" do
    ~S'''
    defmodule CredoSampleModule do
      def aliased do
        alias Process, as: P
        P.get(:key)
      end

      def not_aliased, do: P.get(:key)
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [Process])
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 3, column: 11, trigger: "Process"},
      %{line_no: 4, column: 5, trigger: "P"}
    ])
  end

  test "it should follow a rebound alias ... as:" do
    ~S'''
    defmodule CredoSampleModule do
      alias Process, as: P
      def first, do: P.get(:key)
      alias Enum, as: P
      def second, do: P.map([], & &1)
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [Process])
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 2, column: 9, trigger: "Process"},
      %{line_no: 3, column: 18, trigger: "P"}
    ])
  end

  test "it should resolve chained alias ... as: declarations" do
    ~S'''
    defmodule CredoSampleModule do
      alias Foo, as: F
      alias F.Bar, as: B
      def some_function, do: B.fun()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [Foo.Bar])
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 3, column: 9, trigger: "F.Bar"},
      %{line_no: 4, column: 26, trigger: "B"}
    ])
  end

  test "it should keep reporting implicit aliases only at the alias declaration" do
    ~S'''
    defmodule CredoSampleModule do
      alias CredoSampleModule.ForbiddenModule
      def some_function, do: ForbiddenModule.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [CredoSampleModule.ForbiddenModule])
    |> assert_issue(%{line_no: 2, column: 9})
  end

  test "it should display a custom message for calls through alias ... as:" do
    ~S'''
    defmodule CredoSampleModule do
      alias CredoSampleModule.ForbiddenModule, as: F
      def some_function, do: F.another_function()
    end
    '''
    |> to_source_file
    |> run_check(@described_check, modules: [{CredoSampleModule.ForbiddenModule, "my message"}])
    |> assert_issues(2)
    |> assert_issues_match([
      %{line_no: 2, message: "my message"},
      %{line_no: 3, message: "my message"}
    ])
  end
end
