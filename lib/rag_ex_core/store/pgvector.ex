defmodule RagExCore.Store.Pgvector do
  @moduledoc """
  PostgreSQL/pgvector store implementation.

  Stores chunks with embeddings in PostgreSQL using the pgvector extension.
  """

  @behaviour RagExCore.Store

  defstruct [:repo, :table_name]

  @doc """
  Create a new Pgvector store.

  ## Options

  - `:repo` - Ecto repository module (required)
  - `:table_name` - Table name for storing chunks (default: "chunks")
  """
  def new(opts \\ []) do
    repo = Keyword.fetch!(opts, :repo)
    table_name = Keyword.get(opts, :table_name, "chunks")

    %__MODULE__{repo: repo, table_name: table_name}
  end

  @impl true
  def upsert_chunks(store, repo_id, chunks) do
    try do
      # Delete existing chunks for this repo
      delete_query = "DELETE FROM #{store.table_name} WHERE repo_id = $1"
      Ecto.Adapters.SQL.query!(store.repo, delete_query, [repo_id])

      # Insert new chunks
      chunks
      |> Enum.with_index()
      |> Enum.each(fn {chunk, index} ->
        insert_chunk(store, repo_id, chunk, index)
      end)

      :ok
    rescue
      error -> {:error, error}
    end
  end

  @impl true
  def nearest(store, repo_id, qvec, k, _opts) do
    query = """
    SELECT path, chunk_ix, lang, sym, text, sha, meta, tok_count
    FROM #{store.table_name}
    WHERE repo_id = $1 AND embedding IS NOT NULL
    ORDER BY embedding <-> $2::vector
    LIMIT $3
    """

    case Ecto.Adapters.SQL.query(store.repo, query, [repo_id, qvec, k]) do
      {:ok, %{rows: rows}} ->
        rows
        |> Enum.map(fn row ->
          [path, chunk_ix, lang, sym, text, sha, meta, tok_count] = row
          %{
            path: path,
            chunk_ix: chunk_ix,
            lang: lang,
            sym: sym,
            text: text,
            embedding: nil, # Not needed for return
            sha: sha,
            meta: meta,
            tok_count: tok_count
          }
        end)
      {:error, _reason} ->
        []
    end
  end

  defp insert_chunk(store, repo_id, chunk, index) do
    query = """
    INSERT INTO #{store.table_name}
    (repo_id, chunk_ix, path, lang, sym, text, embedding, sha, meta, tok_count)
    VALUES ($1, $2, $3, $4, $5, $6, $7::vector, $8, $9, $10)
    """

    params = [
      repo_id,
      index,
      chunk.path,
      chunk.lang,
      chunk.sym,
      chunk.text,
      chunk.embedding,
      chunk.sha,
      Jason.encode!(chunk.meta),
      chunk.tok_count
    ]

    Ecto.Adapters.SQL.query!(store.repo, query, params)
  end
end
