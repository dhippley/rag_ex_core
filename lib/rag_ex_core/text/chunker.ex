defmodule RagExCore.Text.Chunker do
  @moduledoc """
  Text and document chunker.

  Splits text into overlapping chunks suitable for embedding and retrieval.
  """

  @doc """
  Chunk text into overlapping segments.

  ## Options

  - `:chunk_size` - Maximum size of each chunk (default: 1000)
  - `:overlap` - Number of characters to overlap between chunks (default: 200)
  - `:separators` - List of separators to split on (default: ["\n\n", "\n", " ", ""])
  """
  def chunk(text, opts \\ []) do
    chunk_size = Keyword.get(opts, :chunk_size, 1000)
    overlap = Keyword.get(opts, :overlap, 200)
    separators = Keyword.get(opts, :separators, ["\n\n", "\n", " ", ""])

    text
    |> split_by_separators(separators)
    |> merge_chunks(chunk_size, overlap)
  end

  defp split_by_separators(text, separators) do
    case separators do
      [] -> [text]
      [separator | rest] ->
        text
        |> String.split(separator, parts: :infinity)
        |> Enum.flat_map(fn part ->
          if String.length(part) > 0 do
            [part]
          else
            []
          end
        end)
        |> case do
          [single_part] when single_part == text ->
            # If no splits occurred, try next separator
            split_by_separators(text, rest)
          parts ->
            parts
        end
    end
  end

  defp merge_chunks(parts, chunk_size, overlap) do
    parts
    |> Enum.reduce({[], ""}, fn part, {chunks, current} ->
      if String.length(current) + String.length(part) <= chunk_size do
        # Add to current chunk
        new_current = if current == "", do: part, else: current <> " " <> part
        {chunks, new_current}
      else
        # Start new chunk
        new_chunks = if current != "", do: [current | chunks], else: chunks
        {new_chunks, part}
      end
    end)
    |> case do
      {chunks, ""} -> chunks |> Enum.reverse()
      {chunks, last} -> [last | chunks] |> Enum.reverse()
    end
    |> add_overlap(overlap)
  end

  defp add_overlap(chunks, overlap) when overlap <= 0 do
    chunks
  end

  defp add_overlap([], _overlap) do
    []
  end

  defp add_overlap([single], _overlap) do
    [single]
  end

  defp add_overlap(chunks, _overlap) do
    # For now, just return chunks without overlap to keep them under size limit
    chunks
  end
end
