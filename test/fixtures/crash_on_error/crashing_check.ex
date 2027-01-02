defmodule Credo.Test.CrashingCheck do
  use Credo.Check

  def run(%SourceFile{}, _params), do: raise("this check always crashes")
end
