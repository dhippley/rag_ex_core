defmodule RagExCoreTest do
  use ExUnit.Case
  doctest RagExCore

  alias RagExCore.{Text.Chunker, Code.ElixirChunker, Code.Walker, Store.Memory, Context}

  test "text chunker works" do
    text = "This is a test. " <> String.duplicate("This is a test. ", 100)
    chunks = Chunker.chunk(text, chunk_size: 50, overlap: 10)

    assert length(chunks) > 1
    assert Enum.all?(chunks, &(String.length(&1) <= 50))
  end

  test "elixir chunker works" do
    source = """
    defmodule TestModule do
      def hello do
        "world"
      end

      defp private_func do
        :private
      end
    end
    """

    chunks = ElixirChunker.chunk("test.ex", source)

    assert length(chunks) > 0
    assert Enum.any?(chunks, &(&1.sym == "TestModule"))
    # Check if any chunk contains the hello function
    assert Enum.any?(chunks, fn chunk ->
      String.contains?(chunk.body, "hello") or chunk.sym == "hello/0"
    end)
  end

  test "code walker works" do
    # Create a temporary directory with some files
    temp_dir = System.tmp_dir!() |> Path.join("rag_test_#{:rand.uniform(10000)}")
    File.mkdir_p!(temp_dir)

    try do
      # Create some test files
      File.write!(Path.join(temp_dir, "test.ex"), "defmodule Test do end")
      File.write!(Path.join(temp_dir, "test.exs"), "defmodule TestScript do end")
      File.write!(Path.join(temp_dir, "README.md"), "# Test")

      # Test file listing
      files = Walker.list_files(temp_dir)

      assert length(files) == 2
      assert Enum.any?(files, &String.ends_with?(&1, "test.ex"))
      assert Enum.any?(files, &String.ends_with?(&1, "test.exs"))
    after
      File.rm_rf!(temp_dir)
    end
  end

  test "memory store works" do
    store = Memory.new()
    repo_id = "test_repo"

    chunks = [
      %{
        path: "test.ex",
        chunk_ix: 0,
        lang: "elixir",
        sym: "test_function",
        text: "def test_function do :ok end",
        embedding: [0.1, 0.2, 0.3],
        sha: "abc123",
        meta: %{},
        tok_count: 10
      }
    ]

    # Test upsert
    assert :ok = Memory.upsert_chunks(store, repo_id, chunks)

    # Test nearest
    results = Memory.nearest(store, repo_id, [0.1, 0.2, 0.3], 1, %{})
    assert length(results) == 1
    assert hd(results).sym == "test_function"
  end

  test "context packer works" do
    chunks = [
      %{text: "First chunk", tok_count: 10},
      %{text: "Second chunk", tok_count: 10},
      %{text: "Third chunk", tok_count: 10}
    ]

    context = Context.pack(chunks, 25)

    assert is_binary(context)
    assert String.contains?(context, "First chunk")
    assert String.contains?(context, "Second chunk")
    # Third chunk should be excluded due to token budget
    refute String.contains?(context, "Third chunk")
  end
end
