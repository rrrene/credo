defmodule Credo.Check.Readability.MaxLineLengthTest do
  use Credo.Test.Case

  @described_check Credo.Check.Readability.MaxLineLength

  #
  # cases NOT raising issues
  #

  test "it should NOT report expected code" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        assert 1 + 1 == 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check)
    |> refute_issues()
  end

  test "it should NOT report a violation for URLs" do
    ~S'''
    def fun do
      # Based on https://github.com/rrrene/credo/blob/7dec9aecdd21ef33fdc20cc4ac6c94efb4bcddc3/lib/credo.ex#L4
      nil
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80)
    |> refute_issues()
  end

  test "it should NOT report expected code /2" do
    ~S'''
    defmacro some_macro(type) do
      quote do
        fragment("CASE
          WHEN
            (? = 'some_text'
            OR ? = 'some_text_2'
            OR ? = 'some_text_3')
          THEN '1'
          ELSE '2'
        END", unquote(type), unquote(type), unquote(type))
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check)
    |> refute_issues()
  end

  test "it should NOT report expected code if function definitions are excluded" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun({atom, meta, arguments} = ast, issues, source_file, max_complexity) do
        assert 1 + 1 == 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_definitions: true)
    |> refute_issues()
  end

  test "it should NOT report expected code if @spec's are excluded" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      @spec some_fun(binary, binary, binary, binary, binary, binary, binary, binary, binary)
      def some_fun(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8) do
        assert 1 + 1 == 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_specs: true)
    |> refute_issues()
  end

  test "it should NOT report a violation if strings are excluded" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        IO.puts 1
        "long string, right? 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 == 2"
        IO.puts 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_strings: true)
    |> refute_issues()
  end

  test "it should NOT report a violation if heredocs are excluded" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        IO.puts 1
        """
        long string, right? 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 == 2
        """
        IO.puts 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_heredocs: true)
    |> refute_issues()
  end

  test "it should NOT report a violation if sigils are excluded" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        IO.puts 1
        ~s(long string, right? 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 == 2)
        IO.puts 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_sigils: true)
    |> refute_issues()
  end

  test "it should NOT report a violation if strings are excluded for heredocs" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        IO.puts 1
        """
        long string, right? 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 == 2
        """
        IO.puts 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_strings: true)
    |> refute_issues()
  end

  test "it should NOT report a violation if strings are excluded for heredocs /2" do
    ~S'''
    defmodule CredoSampleModule do
      def render(assigns) do
        ~H"""
        My render template
        """
      end

      def long_string do
        "This is a very long string that is after a ~H sigil, I would expect that it is ignored because I set the `ignore_strings` rule to be true."
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80)
    |> refute_issues()
  end

  test "it should NOT report a violation for interpolations in heredocs" do
    ~S'''
    defmodule CredoSampleModule do
      def render(assigns) do
        """
        My render template

        #{
        opts =
          TOMLConfigProvider.init(
            "test/support/mysupercharts/fixture/config/#{platform()}/invalid_config.toml")}
        """
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80)
    |> refute_issues()
  end

  test "it should NOT report a violation with exec" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        assert 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 == 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 90)
    |> refute_issues()
  end

  test "it should NOT report a violation if regex are excluded for regex" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        opts =
          TOMLConfigProvider.init(
            "test/support/mysupercharts/fixture/config/#{platform()}/invalid_config.toml"
          )

        assert_raise ArgumentError,
                     ~r<^Invalid configuration file "test/support/mysupercharts/fixture/config/(unix|win32)/invalid_config\.toml": %\{"locations" =\> \[%\{db: %\{hostname: \["can't be blank"\]\}\}, %\{\}\]\}$>,
                     fn -> TOMLConfigProvider.load(@config, opts) end
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80)
    |> refute_issues()
  end

  test "it should NOT report a violation if long strings are follow by more code `do`" do
    ~S'''
    test "it should NOT report a violation when call is buried in else block and is not the last call, but the result is assigned to a variable" do
      # ...
    end
    '''
    |> to_source_file
    |> run_check(@described_check)
    |> refute_issues()
  end

  test "it should NOT report a violation if long strings are followed by several tokens" do
    ~S'''
    def fun do
      [{1, "long string, right? 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 == 2"}, 2]
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_strings: true)
    |> refute_issues()
  end

  test "it should NOT report private functions, macros and functions without parens if definitions are excluded" do
    ~S'''
    defmodule CredoSampleModule do
      defp some_fun({atom, meta, arguments} = ast, issues, source_file, max_complexity), do: issues
      defmacro some_macro({atom, meta, arguments} = ast, issues, source_file, max_complexity), do: issues
      def some_fun_without_parens_and_with_a_really_long_name_that_goes_on_and_on_and_on_and_on, do: nil
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_definitions: true)
    |> refute_issues()
  end

  #
  # cases raising issues
  #

  test "it should report a violation" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        assert 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 == 2
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80)
    |> assert_issue(%{column: 81, trigger: "2"})
  end

  test "it should report a violation /2" do
    ~S'''
    defmodule CredoSampleModule do
      use ExUnit.Case

      def some_fun do
        assert "1" <> "1" <> "1" <> "1" <> "1" <> "1" <> "1" <> "1" <> "1" <> "1" <> "1" <> "1" <> "1" <> "1" == "2"
      end
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80)
    |> assert_issue(%{column: 81, message: ~r/max is 80, was 112/})
  end

  test "it should report a violation /3" do
    ~S'''
    def fun do
      # Based on https://github.com/rrrene/credo/blob/7dec9aecdd21ef33fdc20cc4ac6c94efb4bcddc3/lib/credo.ex#L4
      nil
    end
    '''
    |> to_source_file
    |> run_check(@described_check, max_length: 80, ignore_urls: false)
    |> assert_issue(%{trigger: "efb4bcddc3/lib/credo.ex#L4"})
  end
end
