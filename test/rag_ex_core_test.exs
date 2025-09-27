defmodule RagExCoreTest do
  use ExUnit.Case
  doctest RagExCore

  test "greets the world" do
    assert RagExCore.hello() == :world
  end
end
