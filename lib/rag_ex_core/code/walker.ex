defmodule RagExCore.Code.Walker do
  @moduledoc """
  File walker for code repositories.

  Recursively finds files matching specified patterns.
  """

  @doc """
  List files in a directory matching the given patterns.

  ## Options

  - `:extensions` - List of file extensions to include (default: [".ex", ".exs"])
  - `:exclude_dirs` - List of directory names to exclude (default: ["_build", "deps", "node_modules", ".git"])
  - `:exclude_files` - List of file patterns to exclude (default: [])
  """
  def list_files(directory, opts \\ []) do
    extensions = Keyword.get(opts, :extensions, [".ex", ".exs"])
    exclude_dirs = Keyword.get(opts, :exclude_dirs, ["_build", "deps", "node_modules", ".git"])
    exclude_files = Keyword.get(opts, :exclude_files, [])

    directory
    |> File.ls!()
    |> Enum.flat_map(fn entry ->
      path = Path.join(directory, entry)

      if File.dir?(path) do
        if entry in exclude_dirs do
          []
        else
          list_files(path, opts)
        end
      else
        if matches_extensions?(entry, extensions) and not matches_exclude?(entry, exclude_files) do
          [path]
        else
          []
        end
      end
    end)
  end

  defp matches_extensions?(filename, extensions) do
    extensions
    |> Enum.any?(fn ext ->
      String.ends_with?(filename, ext)
    end)
  end

  defp matches_exclude?(filename, exclude_patterns) do
    exclude_patterns
    |> Enum.any?(fn pattern ->
      String.contains?(filename, pattern)
    end)
  end
end
