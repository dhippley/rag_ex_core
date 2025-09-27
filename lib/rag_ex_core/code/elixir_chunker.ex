defmodule RagExCore.Code.ElixirChunker do
  @moduledoc """
  Elixir code chunker.

  Chunks Elixir code by parsing the AST and extracting meaningful units
  like modules, functions, and other constructs.
  """

  @doc """
  Chunk Elixir code into semantic units.

  Returns a list of chunks with the following structure:
  - `sym` - Symbol name (e.g., "MyModule", "MyModule.my_function/1")
  - `body` - The code content
  - `type` - Type of construct (e.g., :module, :function, :defp, etc.)
  """
  def chunk(path, source) do
    case Code.string_to_quoted(source) do
      {:ok, ast} ->
        ast
        |> extract_chunks(path)
        |> Enum.filter(&(&1 != nil))
      {:error, _} ->
        # If parsing fails, fall back to text chunking
        source
        |> RagExCore.Text.Chunker.chunk()
        |> Enum.with_index()
        |> Enum.map(fn {chunk, index} ->
          %{
            sym: "chunk_#{index}",
            body: chunk,
            type: :text
          }
        end)
    end
  end

  defp extract_chunks(ast, path) do
    case ast do
      {:__block__, _meta, forms} ->
        forms
        |> Enum.flat_map(&extract_chunks(&1, path))

      {:defmodule, meta, [{:__aliases__, _, module_name}, [do: body]]} ->
        module_name_str = module_name |> Enum.join(".")
        module_chunk = %{
          sym: module_name_str,
          body: extract_module_body(meta, module_name, body),
          type: :module
        }

        sub_chunks =
          case body do
            {:__block__, _, forms} ->
              forms
              |> Enum.flat_map(&extract_chunks(&1, path))
              |> Enum.map(fn chunk ->
                %{chunk | sym: "#{module_name_str}.#{chunk.sym}"}
              end)
            _ ->
              []
          end

        [module_chunk | sub_chunks]

      {:def, meta, [{name, _, args} | _], body} ->
        arity = length(args)
        function_name = "#{name}/#{arity}"
        [%{
          sym: function_name,
          body: extract_function_body(meta, name, args, body),
          type: :def
        }]

      {:defp, meta, [{name, _, args} | _], body} ->
        arity = length(args)
        function_name = "#{name}/#{arity}"
        [%{
          sym: function_name,
          body: extract_function_body(meta, name, args, body),
          type: :defp
        }]

      {:defmacro, meta, [{name, _, args} | _], body} ->
        arity = length(args)
        function_name = "#{name}/#{arity}"
        [%{
          sym: function_name,
          body: extract_function_body(meta, name, args, body),
          type: :defmacro
        }]

      {:defmacrop, meta, [{name, _, args} | _], body} ->
        arity = length(args)
        function_name = "#{name}/#{arity}"
        [%{
          sym: function_name,
          body: extract_function_body(meta, name, args, body),
          type: :defmacrop
        }]

      _ ->
        []
    end
  end

  defp extract_module_body(_meta, module_name, body) do
    "defmodule #{module_name |> Enum.join(".")} do\n" <>
    extract_body_text(body) <>
    "\nend"
  end

  defp extract_function_body(_meta, name, args, body) do
    args_str = args
    |> Enum.map(fn
      {arg, _, _} when is_atom(arg) -> to_string(arg)
      {arg, _, _} when is_binary(arg) -> arg
      _ -> "_"
    end)
    |> Enum.join(", ")

    "def #{name}(#{args_str}) do\n" <>
    extract_body_text(body) <>
    "\nend"
  end

  defp extract_body_text(body) do
    case body do
      {:__block__, _meta, forms} ->
        forms
        |> Enum.map(&format_ast_node/1)
        |> Enum.join("\n")

      _ ->
        format_ast_node(body)
    end
  end

  defp format_ast_node(node) do
    case node do
      {op, _meta, args} when is_list(args) ->
        args_str = args
        |> Enum.map(&format_ast_node/1)
        |> Enum.join(" ")

        "#{op} #{args_str}"

      {op, _meta, left, right} ->
        left_str = format_ast_node(left)
        right_str = format_ast_node(right)
        "#{left_str} #{op} #{right_str}"

      atom when is_atom(atom) ->
        to_string(atom)

      string when is_binary(string) ->
        "\"#{string}\""

      number when is_number(number) ->
        to_string(number)

      list when is_list(list) ->
        "[#{list |> Enum.map(&format_ast_node/1) |> Enum.join(", ")}]"

      _ ->
        inspect(node)
    end
  end

end
