# RagExCore

A pure Elixir library implementing core building blocks for Retrieval-Augmented Generation (RAG): chunking, embeddings, retrieval, and token-budget packing.

## Features

- Text and code chunking (Elixir + generic languages)
- Embedding providers (local via Bumblebee, remote via OpenAI)
- MMR-based retrieval with similarity search
- Token-budget context packing
- Pluggable storage backends (memory, PostgreSQL/pgvector)

## Installation

Add to your `mix.exs`:

```elixir
def deps do
  [
    {:rag_ex_core, "~> 0.1.0"}
  ]
end
```

## Quick Start

```elixir
alias RagExCore.{Embeddings, Code.ElixirChunker, Context, Store.Memory}

# Setup
store = Memory.new()
repo_id = "my_app"

# Chunk and embed files
files = ["lib/my_app.ex"]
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
:ok = Memory.upsert_chunks(store, repo_id, entries)

# Query
query = "why does menu crash when id is nil"
{:ok, qvec} = Embeddings.embed(query)
cands = Memory.nearest(store, repo_id, qvec, 12, %{})
ctx = Context.pack(cands, 3500)
IO.puts(ctx)
```

## Configuration

```elixir
config :rag_ex_core,
  embedder_provider: RagExCore.Embedder.Local

config :rag_ex_core, RagExCore.Embedder.Local,
  model: "sentence-transformers/all-MiniLM-L6-v2",
  dim: 384

config :rag_ex_core, RagExCore.Embedder.OpenAI,
  model: "text-embedding-3-small",
  base_url: "https://api.openai.com"
```

## API

- `RagExCore.Embeddings.embed/1` - Generate single embedding
- `RagExCore.Embeddings.embed_many/1` - Generate multiple embeddings
- `RagExCore.Text.Chunker.chunk/2` - Chunk text documents
- `RagExCore.Code.ElixirChunker.chunk/2` - Chunk Elixir code
- `RagExCore.Retriever.retrieve/4` - MMR-based retrieval
- `RagExCore.Context.pack/2` - Token-budget packing

## License

MIT

