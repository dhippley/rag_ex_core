defmodule RagExCore.Code.GenericChunker do
  @moduledoc """
  Generic code chunker for non-Elixir languages.

  Uses simple heuristics to chunk code by functions, classes, and other constructs.
  """

  @doc """
  Chunk generic code into semantic units.

  ## Options

  - `:language` - Programming language (used for language-specific heuristics)
  - `:chunk_size` - Maximum size of each chunk (default: 1000)
  - `:overlap` - Number of characters to overlap between chunks (default: 200)
  """
  def chunk(path, source, opts \\ []) do
    language = Keyword.get(opts, :language, detect_language(path))
    chunk_size = Keyword.get(opts, :chunk_size, 1000)
    overlap = Keyword.get(opts, :overlap, 200)

    case language do
      :javascript -> chunk_javascript(source, chunk_size, overlap)
      :python -> chunk_python(source, chunk_size, overlap)
      :java -> chunk_java(source, chunk_size, overlap)
      :go -> chunk_go(source, chunk_size, overlap)
      :rust -> chunk_rust(source, chunk_size, overlap)
      :ruby -> chunk_ruby(source, chunk_size, overlap)
      _ -> chunk_generic(source, chunk_size, overlap)
    end
  end

  defp detect_language(path) do
    case Path.extname(path) do
      ".js" -> :javascript
      ".ts" -> :javascript
      ".jsx" -> :javascript
      ".tsx" -> :javascript
      ".py" -> :python
      ".java" -> :java
      ".go" -> :go
      ".rs" -> :rust
      ".rb" -> :ruby
      _ -> :generic
    end
  end

  defp chunk_javascript(source, chunk_size, overlap) do
    source
    |> split_by_functions()
    |> merge_chunks(chunk_size, overlap)
  end

  defp chunk_python(source, chunk_size, overlap) do
    source
    |> split_by_functions()
    |> merge_chunks(chunk_size, overlap)
  end

  defp chunk_java(source, chunk_size, overlap) do
    source
    |> split_by_classes_and_methods()
    |> merge_chunks(chunk_size, overlap)
  end

  defp chunk_go(source, chunk_size, overlap) do
    source
    |> split_by_functions()
    |> merge_chunks(chunk_size, overlap)
  end

  defp chunk_rust(source, chunk_size, overlap) do
    source
    |> split_by_functions()
    |> merge_chunks(chunk_size, overlap)
  end

  defp chunk_ruby(source, chunk_size, overlap) do
    source
    |> split_by_functions()
    |> merge_chunks(chunk_size, overlap)
  end

  defp chunk_generic(source, chunk_size, overlap) do
    source
    |> RagExCore.Text.Chunker.chunk(chunk_size: chunk_size, overlap: overlap)
    |> Enum.with_index()
    |> Enum.map(fn {chunk, index} ->
      %{
        sym: "chunk_#{index}",
        body: chunk,
        type: :text
      }
    end)
  end

  defp split_by_functions(source) do
    # Simple regex-based function detection
    function_pattern = ~r/function\s+(\w+)\s*\([^)]*\)\s*\{[^}]*\}/s
    class_method_pattern = ~r/(\w+)\s*\([^)]*\)\s*\{[^}]*\}/s

    functions =
      source
      |> String.split(function_pattern, include_captures: true)
      |> Enum.chunk_every(2)
      |> Enum.map(fn [match, _] -> match end)
      |> Enum.filter(&(&1 != ""))

    if functions == [] do
      # Try class method pattern
      source
      |> String.split(class_method_pattern, include_captures: true)
      |> Enum.chunk_every(2)
      |> Enum.map(fn [match, _] -> match end)
      |> Enum.filter(&(&1 != ""))
    else
      functions
    end
  end

  defp split_by_classes_and_methods(source) do
    # Simple regex-based class and method detection
    class_pattern = ~r/class\s+(\w+)\s*\{[^}]*\}/s
    method_pattern = ~r/(\w+)\s*\([^)]*\)\s*\{[^}]*\}/s

    classes =
      source
      |> String.split(class_pattern, include_captures: true)
      |> Enum.chunk_every(2)
      |> Enum.map(fn [match, _] -> match end)
      |> Enum.filter(&(&1 != ""))

    if classes == [] do
      # Try method pattern
      source
      |> String.split(method_pattern, include_captures: true)
      |> Enum.chunk_every(2)
      |> Enum.map(fn [match, _] -> match end)
      |> Enum.filter(&(&1 != ""))
    else
      classes
    end
  end

  defp merge_chunks(chunks, chunk_size, overlap) do
    chunks
    |> Enum.reduce({[], ""}, fn chunk, {result, current} ->
      if String.length(current) + String.length(chunk) <= chunk_size do
        new_current = if current == "", do: chunk, else: current <> "\n\n" <> chunk
        {result, new_current}
      else
        new_result = if current == "", do: result, else: [current | result]
        {new_result, chunk}
      end
    end)
    |> case do
      {result, ""} -> result |> Enum.reverse()
      {result, last} -> [last | result] |> Enum.reverse()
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

  defp add_overlap(chunks, overlap) do
    chunks
    |> Enum.with_index()
    |> Enum.map(fn {chunk, index} ->
      if index == 0 do
        chunk
      else
        prev_chunk = Enum.at(chunks, index - 1)
        overlap_text = String.slice(prev_chunk, -overlap, overlap)
        overlap_text <> chunk
      end
    end)
  end
end
