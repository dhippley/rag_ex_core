defmodule RagExCore.Embedder.OpenAI do
  @moduledoc """
  OpenAI embedding provider.

  Uses OpenAI's embedding API for generating embeddings remotely.
  """

  @behaviour RagExCore.Embedder

  defstruct [:model, :base_url, :api_key, :dim]

  @doc """
  Start the OpenAI embedder with the specified configuration.
  """
  def start_link(opts \\ []) do
    model = Keyword.get(opts, :model, "text-embedding-3-small")
    base_url = Keyword.get(opts, :base_url, "https://api.openai.com")
    api_key = Keyword.get(opts, :api_key, System.get_env("OPENAI_API_KEY"))
    dim = Keyword.get(opts, :dim, 1536) # text-embedding-3-small default

    state = %__MODULE__{model: model, base_url: base_url, api_key: api_key, dim: dim}
    {:ok, state}
  end

  @impl true
  def dim do
    Application.get_env(:rag_ex_core, __MODULE__, [])
    |> Keyword.get(:dim, 1536)
  end

  @impl true
  def embed(text) do
    embed_many([text])
    |> case do
      {:ok, [embedding]} -> {:ok, embedding}
      {:error, reason} -> {:error, reason}
    end
  end

  @impl true
  def embed_many(texts) do
    config = Application.get_env(:rag_ex_core, __MODULE__, [])
    model = Keyword.get(config, :model, "text-embedding-3-small")
    base_url = Keyword.get(config, :base_url, "https://api.openai.com")
    api_key = Keyword.get(config, :api_key, System.get_env("OPENAI_API_KEY"))

    if is_nil(api_key) do
      {:error, "OpenAI API key not configured"}
    else
      make_request(base_url, api_key, model, texts)
    end
  end

  defp make_request(base_url, api_key, model, texts) do
    url = "#{base_url}/v1/embeddings"

    headers = [
      {"Authorization", "Bearer #{api_key}"},
      {"Content-Type", "application/json"}
    ]

    body = Jason.encode!(%{
      "model" => model,
      "input" => texts
    })

    case HTTPoison.post(url, body, headers) do
      {:ok, %HTTPoison.Response{status_code: 200, body: response_body}} ->
        case Jason.decode(response_body) do
          {:ok, %{"data" => data}} ->
            embeddings =
              data
              |> Enum.map(fn %{"embedding" => embedding} -> embedding end)
              |> Enum.sort_by(fn %{"index" => index} -> index end)
              |> Enum.map(fn %{"embedding" => embedding} -> embedding end)

            {:ok, embeddings}
          {:error, reason} -> {:error, reason}
        end
      {:ok, %HTTPoison.Response{status_code: status_code, body: response_body}} ->
        {:error, "HTTP #{status_code}: #{response_body}"}
      {:error, reason} -> {:error, reason}
    end
  end
end
