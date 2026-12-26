defmodule Credo.Check.Refactor.PassAsyncInTestCasesTest do
  use Credo.Test.Case, async: true

  @described_check Credo.Check.Refactor.PassAsyncInTestCases

  #
  # cases NOT raising issues
  #

  test "it ignores `use` statements for modules not ending in 'Case'" do
    ~S'''
    defmodule FooTest do
      use SomeModule
    end
    '''
    |> to_source_file()
    |> run_check(@described_check)
    |> refute_issues()
  end

  test "it ignores `use` statements without a single module name" do
    ~S'''
    defmodule FooTest do
      use Poison.{Encode, Pretty}
      use Poison.{Encode, Pretty}, some: :option
      use unquote(test_case)
      use unquote(test_case), some: :option
      use @test_case
      use @test_case, some: :option
    end
    '''
    |> to_source_file()
    |> run_check(@described_check)
    |> refute_issues()
  end

  test "it ignores `use Credo.Test.Case` which is async by default" do
    ~S'''
    defmodule FooTest do
      use Credo.Test.Case
    end

    defmodule BarTest do
      use Credo.Test.Case, other: :option
    end
    '''
    |> to_source_file()
    |> run_check(@described_check)
    |> refute_issues()
  end

  for case_name <- ~w[MyApp.DataCase ConnCase Foo.Bar.BazCase] do
    #
    # cases NOT raising issues
    #

    @case_name case_name

    test "it allows `use #{@case_name}, async: true`" do
      ~s'''
      defmodule FooTest do
        use #{@case_name}, async: true
      end
      '''
      |> to_source_file()
      |> run_check(@described_check)
      |> refute_issues()
    end

    test "it allows `use #{@case_name}, async: false`" do
      ~s'''
      defmodule BlahTest do
        use #{@case_name}, async: false
      end
      '''
      |> to_source_file()
      |> run_check(@described_check)
      |> refute_issues()
    end

    test "it allows `use #{@case_name}, async: false` with a commit" do
      ~s'''
      defmodule FooTest do
        # a comment explaining why async is false
        use #{@case_name}, async: false
      end
      '''
      |> to_source_file()
      |> run_check(@described_check, force_comment_on_explicit_false: true)
      |> refute_issues()
    end

    test "it allows `use #{@case_name}, async:` with a value from a function call" do
      ~s'''
      defmodule FooTest do
        use #{@case_name}, async: Application.compile_env(:my_app, :async, true)
      end
      '''
      |> to_source_file()
      |> run_check(@described_check)
      |> refute_issues()
    end

    test "it allows `use #{@case_name}, async:` with a value from an attribute" do
      ~s'''
      defmodule FooTest do
        @async false
        use #{@case_name}, async: @async
      end
      '''
      |> to_source_file()
      |> run_check(@described_check, force_comment_on_explicit_false: true)
      |> refute_issues()
    end

    #
    # cases raising issues
    #

    test "it does not allow `use #{@case_name}` with other options but not `async:`" do
      ~s'''
      defmodule ThingTest do
        use #{@case_name}, bite_strength: :xtreme
      end
      '''
      |> to_source_file()
      |> run_check(@described_check)
      |> assert_issue(%{line_no: 2, trigger: "use"})
    end

    test "it does not allow `use #{@case_name}` without options" do
      ~s'''
      defmodule FooTest do
        # some comment
        use #{@case_name}
      end
      '''
      |> to_source_file()
      |> run_check(@described_check)
      |> assert_issue(%{line_no: 3, trigger: "use"})
    end

    test "it does not allow `use #{@case_name}` with `async: false`" do
      ~s'''
      defmodule FooTest do
        use #{@case_name}, async: false
      end
      '''
      |> to_source_file()
      |> run_check(@described_check, force_comment_on_explicit_false: true)
      |> assert_issue(%{line_no: 2, trigger: "use", message: ~r/comment explaining why/})
    end
  end

  test "it does not ignore `use Credo.Test.Case` if other `ignore_modules_using` is containing other modules" do
    ~S'''
    defmodule FooTest do
      use Credo.Test.Case
    end

    defmodule BarTest do
      use Credo.Test.Case, other: :option
    end
    '''
    |> to_source_file()
    |> run_check(@described_check, ignore_modules_using: [MyApp.DataCase, ConnCase, Foo.Bar.BazCase])
    |> assert_issues(2)
  end
end
