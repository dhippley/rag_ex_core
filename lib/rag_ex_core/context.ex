defmodule RagExCore.Context do
  @moduledoc """
  Context packer for token-budget management.

  Packs chunks into a context string while respecting token limits.
  """

  @doc """
  Pack chunks into a context string within the token budget.

  ## Options

  - `:separator` - Separator between chunks (default: "\n\n")
  - `:header` - Header text to prepend (default: "")
  - `:footer` - Footer text to append (default: "")
  """
  def pack(chunks, budget_tokens, opts \\ []) do
    separator = Keyword.get(opts, :separator, "\n\n")
    header = Keyword.get(opts, :header, "")
    footer = Keyword.get(opts, :footer, "")

    # Calculate available tokens for chunks
    header_tokens = estimate_tokens(header)
    footer_tokens = estimate_tokens(footer)
    separator_tokens = estimate_tokens(separator)

    available_tokens = budget_tokens - header_tokens - footer_tokens

    # Pack chunks within budget
    packed_chunks = pack_chunks(chunks, available_tokens, separator_tokens)

    # Build final context
    context_parts = [header | packed_chunks] ++ [footer]
    context_parts
    |> Enum.filter(&(&1 != ""))
    |> Enum.join(separator)
  end

  defp pack_chunks(chunks, available_tokens, separator_tokens) do
    chunks
    |> Enum.reduce({[], 0, []}, fn chunk, {packed, used_tokens, remaining} ->
      chunk_tokens = chunk.tok_count || estimate_tokens(chunk.text)

      if used_tokens + chunk_tokens + separator_tokens <= available_tokens do
        # Add chunk to packed
        new_packed = [chunk.text | packed]
        new_used_tokens = used_tokens + chunk_tokens + separator_tokens
        {new_packed, new_used_tokens, remaining}
      else
        # Chunk doesn't fit, stop packing
        {packed, used_tokens, [chunk | remaining]}
      end
    end)
    |> elem(0)
    |> Enum.reverse()
  end

  defp estimate_tokens(text) do
    # Simple token estimation: ~4 characters per token
    # This is a rough approximation; in practice, you might want to use
    # a proper tokenizer for more accurate counting
    div(String.length(text), 4)
  end
end
