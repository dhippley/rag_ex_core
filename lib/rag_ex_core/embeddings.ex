defmodule RagExCore.Embeddings do
  @moduledoc """
  Facade for embedding operations.

  This module provides a unified interface for generating embeddings
  using the configured embedder provider.
  """

  @doc """
  Get the dimension of embeddings produced by the configured embedder.
  """
  def dim do
    embedder().dim()
  end

  @doc """
  Generate an embedding for a single text.

  Returns `{:ok, embedding}` on success or `{:error, reason}` on failure.
  """
  def embed(text) do
    embedder().embed(text)
  end

  @doc """
  Generate embeddings for multiple texts.

  Returns `{:ok, [embedding]}` on success or `{:error, reason}` on failure.
  """
  def embed_many(texts) do
    embedder().embed_many(texts)
  end

  defp embedder do
    Application.get_env(:rag_ex_core, :embedder_provider, RagExCore.Embedder.Local)
  end
end
