defmodule RagExCore.Embedder do
  @moduledoc """
  Behaviour for embedding providers.

  Implement this behaviour to support different embedding backends.
  """

  @doc """
  Get the dimension of embeddings produced by this embedder.
  """
  @callback dim() :: pos_integer()

  @doc """
  Generate an embedding for a single text.

  Returns `{:ok, embedding}` on success or `{:error, reason}` on failure.
  """
  @callback embed(text :: String.t()) :: {:ok, [float()]} | {:error, term()}

  @doc """
  Generate embeddings for multiple texts.

  Returns `{:ok, [embedding]}` on success or `{:error, reason}` on failure.
  """
  @callback embed_many(texts :: [String.t()]) :: {:ok, [[float()]]} | {:error, term()}
end
