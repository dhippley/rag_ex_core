defmodule RagExCore.Store do
  @moduledoc """
  Behaviour for RAG storage backends.

  Implement this behaviour to support different storage backends for
  storing and retrieving chunks with embeddings.
  """

  @type chunk :: %{
    path: String.t(),
    chunk_ix: non_neg_integer(),
    lang: String.t(),
    sym: String.t(),
    text: String.t(),
    embedding: [float()] | nil,
    sha: String.t(),
    meta: map(),
    tok_count: non_neg_integer()
  }

  @doc """
  Store or update chunks for a repository.

  Returns `:ok` on success or `{:error, reason}` on failure.
  """
  @callback upsert_chunks(store :: term(), repo_id :: String.t(), [chunk]) :: :ok | {:error, term()}

  @doc """
  Find the k nearest chunks to a query vector.

  Returns a list of chunks ordered by similarity (most similar first).
  """
  @callback nearest(store :: term(), repo_id :: String.t(), qvec :: [float()], k :: pos_integer(), opts :: map()) :: [chunk]
end
