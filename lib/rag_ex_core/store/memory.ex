defmodule RagExCore.Store.Memory do
  @moduledoc """
  In-memory store implementation using ETS for testing and development.

  This store uses brute-force cosine similarity for retrieval.
  """

  @behaviour RagExCore.Store

  defstruct [:table]

  @doc """
  Create a new memory store.
  """
  def new do
    table = :ets.new(__MODULE__, [:set, :public, :named_table])
    %__MODULE__{table: table}
  end

  @impl true
  def upsert_chunks(store, repo_id, chunks) do
    try do
      # Delete existing chunks for this repo
      :ets.match_delete(store.table, {{repo_id, :_}, :_})

      # Insert new chunks
      chunks
      |> Enum.with_index()
      |> Enum.each(fn {chunk, index} ->
        key = {repo_id, index}
        :ets.insert(store.table, {key, chunk})
      end)

      :ok
    rescue
      error -> {:error, error}
    end
  end

  @impl true
  def nearest(store, repo_id, qvec, k, _opts) do
    # Get all chunks for this repo
    chunks =
      :ets.match(store.table, {{repo_id, :_}, :"$1"})
      |> List.flatten()
      |> Enum.filter(fn chunk -> chunk.embedding != nil end)

    # Calculate cosine similarities
    chunks_with_similarity =
      chunks
      |> Enum.map(fn chunk ->
        similarity = cosine_similarity(qvec, chunk.embedding)
        {chunk, similarity}
      end)
      |> Enum.sort_by(fn {_chunk, similarity} -> similarity end, :desc)
      |> Enum.take(k)
      |> Enum.map(fn {chunk, _similarity} -> chunk end)

    chunks_with_similarity
  end

  # Helper function to calculate cosine similarity
  defp cosine_similarity(vec1, vec2) when length(vec1) == length(vec2) do
    dot_product =
      Enum.zip(vec1, vec2)
      |> Enum.map(fn {a, b} -> a * b end)
      |> Enum.sum()

    magnitude1 = :math.sqrt(Enum.map(vec1, &(&1 * &1)) |> Enum.sum())
    magnitude2 = :math.sqrt(Enum.map(vec2, &(&1 * &1)) |> Enum.sum())

    if magnitude1 == 0.0 or magnitude2 == 0.0 do
      0.0
    else
      dot_product / (magnitude1 * magnitude2)
    end
  end

  defp cosine_similarity(_vec1, _vec2), do: 0.0
end
