defmodule RagExCore do
  @moduledoc """
  RagExCore - Core RAG Library for Elixir

  A pure Elixir library that implements the core building blocks for
  Retrieval-Augmented Generation (RAG): chunking (text & code), embeddings
  (local/OpenAI), retrieval (MMR), and token-budget packing.

  ## Features

  - Text/doc chunker and code-aware chunkers (Elixir + generic)
  - Embedding providers (Local via Bumblebee, Remote via OpenAI)
  - Retriever with MMR (maximal marginal relevance)
  - Token-budget packer
  - Pluggable storage via a `Store` behaviour

  ## Quick Start

      alias RagExCore.{Embeddings, Code.ElixirChunker, Context, Retriever, Store.Memory}

      store = Memory.new()
      repo_id = "my_app"
      files = ["lib/my_app.ex"]

      # Chunk and embed files
      entries = files
      |> Enum.flat_map(fn file_path ->
        src = File.read!(file_path)
        chunks = ElixirChunker.chunk(file_path, src)
        chunks
        |> Enum.with_index()
        |> Enum.map(fn {c, ix} ->
          text = "[FILE: " <> file_path <> "]\n[SYMBOL: " <> c.sym <> "]\n\n" <> c.body
          %{path: file_path, chunk_ix: ix, lang: "elixir", sym: c.sym, text: text, sha: "sha", meta: %{}, tok_count: div(String.length(text),4)}
        end)
      end)

      {:ok, vecs} = entries |> Enum.map(& &1.text) |> Embeddings.embed_many()
      entries = Enum.zip(entries, vecs) |> Enum.map(fn {e,v} -> Map.put(e, :embedding, v) end)
      :ok = Memory.upsert_chunks(repo_id, entries)

      # Query
      query = "why does menu crash when id is nil"
      {:ok, qvec} = Embeddings.embed(query)
      cands = Memory.nearest(repo_id, qvec, 12, %{})
      ctx = Context.pack(cands, 3500)
      IO.puts(ctx)
  """
end
