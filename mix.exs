defmodule RagExCore.MixProject do
  use Mix.Project

  def project do
    [
      app: :rag_ex_core,
      version: "0.1.0",
      elixir: "~> 1.16",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      source_url: "https://github.com/your-org/rag_ex_core"
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:nx, "~> 0.7"},
      {:exla, "~> 0.7", runtime: Mix.env() != :test},
      {:bumblebee, "~> 0.6"},
      {:tokenizers, "~> 0.4"},
      {:jason, "~> 1.4"},
      {:httpoison, "~> 2.0"},
      # Optional storage adapters:
      {:ecto_sql, "~> 3.11", optional: true},
      {:postgrex, ">= 0.0.0", optional: true},
      {:pgvector, "~> 0.3", optional: true}
    ]
  end
end
