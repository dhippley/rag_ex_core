defmodule RagExCore.Embedder.Local do
  @moduledoc """
  Local embedding provider using Bumblebee.

  Uses sentence-transformers models for generating embeddings locally.
  """

  @behaviour RagExCore.Embedder

  use GenServer

  defstruct [:model, :tokenizer, :dim]

  @doc """
  Start the local embedder with the specified model.
  """
  def start_link(opts \\ []) do
    model_name = Keyword.get(opts, :model, "sentence-transformers/all-MiniLM-L6-v2")
    dim = Keyword.get(opts, :dim, 384)

    GenServer.start_link(__MODULE__, {model_name, dim}, name: __MODULE__)
  end

  @impl true
  def init({model_name, dim}) do
    case load_model(model_name) do
      {:ok, model, tokenizer} ->
        state = %__MODULE__{model: model, tokenizer: tokenizer, dim: dim}
        {:ok, state}
      {:error, reason} ->
        {:stop, reason}
    end
  end

  @impl true
  def dim do
    GenServer.call(__MODULE__, :dim)
  end

  @impl true
  def embed(text) do
    GenServer.call(__MODULE__, {:embed, [text]})
    |> case do
      {:ok, [embedding]} -> {:ok, embedding}
      {:error, reason} -> {:error, reason}
    end
  end

  @impl true
  def embed_many(texts) do
    GenServer.call(__MODULE__, {:embed, texts})
  end

  @impl true
  def handle_call(:dim, _from, state) do
    {:reply, state.dim, state}
  end

  @impl true
  def handle_call({:embed, texts}, _from, state) do
    try do
      embeddings =
        texts
        |> Enum.map(fn text ->
          # Tokenize the text
          inputs = Bumblebee.apply_tokenizer(state.tokenizer, text)

          # Generate embedding
          %{hidden_state: hidden_state} = Bumblebee.predict(state.model, inputs)

          # Pool the embeddings (mean pooling)
          pooled = Nx.mean(hidden_state, axes: [1])

          # Convert to list
          pooled
          |> Nx.to_flat_list()
          |> List.first()
        end)

      {:reply, {:ok, embeddings}, state}
    rescue
      error -> {:reply, {:error, error}, state}
    end
  end

  defp load_model(model_name) do
    try do
      # Load the model and tokenizer
      {:ok, model} = Bumblebee.load_model({:hf, model_name})
      {:ok, tokenizer} = Bumblebee.load_tokenizer({:hf, model_name})

      {:ok, model, tokenizer}
    rescue
      error -> {:error, error}
    end
  end
end
