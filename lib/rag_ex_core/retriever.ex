defmodule RagExCore.Retriever do
  @moduledoc """
  Retriever with Maximal Marginal Relevance (MMR) algorithm.

  MMR balances relevance and diversity in retrieved results by selecting
  documents that are both relevant to the query and diverse from each other.
  """

  @doc """
  Retrieve chunks using MMR algorithm.

  ## Options

  - `:lambda` - MMR lambda parameter (0.0 = pure diversity, 1.0 = pure relevance, default: 0.7)
  - `:k` - Number of chunks to retrieve (default: 10)
  """
  def retrieve(store, repo_id, query, opts \\ []) do
    lambda = Keyword.get(opts, :lambda, 0.7)
    k = Keyword.get(opts, :k, 10)

    # Get query embedding
    case RagExCore.Embeddings.embed(query) do
      {:ok, query_vector} ->
        # Get initial candidates (more than needed for MMR)
        initial_k = min(k * 3, 100)
        candidates = store.nearest(repo_id, query_vector, initial_k, opts)

        # Apply MMR algorithm
        mmr_results = mmr_select(candidates, query_vector, k, lambda)

        {:ok, mmr_results}
      {:error, reason} ->
        {:error, reason}
    end
  end

  defp mmr_select(candidates, query_vector, k, lambda) do
    if length(candidates) <= k do
      candidates
    else
      # Start with the most relevant candidate
      [first | rest] = candidates
      selected = [first]
      remaining = rest

      # Select remaining candidates using MMR
      selected =
        (1..(k-1))
        |> Enum.reduce({selected, remaining}, fn _i, {selected, remaining} ->
          if remaining == [] do
            {selected, remaining}
          else
            {best_candidate, new_remaining} = select_best_mmr(selected, remaining, query_vector, lambda)
            {[best_candidate | selected], new_remaining}
          end
        end)
        |> elem(0)
        |> Enum.reverse()

      selected
    end
  end

  defp select_best_mmr(selected, remaining, query_vector, lambda) do
    remaining
    |> Enum.map(fn candidate ->
      relevance = cosine_similarity(query_vector, candidate.embedding)
      diversity = calculate_diversity(candidate, selected)
      mmr_score = lambda * relevance - (1 - lambda) * diversity
      {candidate, mmr_score}
    end)
    |> Enum.max_by(fn {_candidate, score} -> score end)
    |> case do
      {best_candidate, _score} ->
        new_remaining = remaining -- [best_candidate]
        {best_candidate, new_remaining}
    end
  end

  defp calculate_diversity(candidate, selected) do
    if selected == [] do
      0.0
    else
      selected
      |> Enum.map(fn selected_candidate ->
        cosine_similarity(candidate.embedding, selected_candidate.embedding)
      end)
      |> Enum.max()
    end
  end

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
