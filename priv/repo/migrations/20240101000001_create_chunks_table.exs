defmodule RagExCore.Repo.Migrations.CreateChunksTable do
  use Ecto.Migration

  def up do
    # Enable pgvector extension
    execute "CREATE EXTENSION IF NOT EXISTS vector"

    # Create chunks table
    create table(:chunks) do
      add :repo_id, :string, null: false
      add :chunk_ix, :integer, null: false
      add :path, :string, null: false
      add :lang, :string, null: false
      add :sym, :string, null: false
      add :text, :text, null: false
      add :embedding, :vector, size: 1536  # Adjust size based on your embedder
      add :sha, :string, null: false
      add :meta, :map, default: %{}
      add :tok_count, :integer, null: false

      timestamps()
    end

    # Create indexes for performance
    create index(:chunks, [:repo_id])
    create index(:chunks, [:repo_id, :path])
    create index(:chunks, [:repo_id, :lang])
    create index(:chunks, [:repo_id, :sym])

    # Create vector similarity index
    create index(:chunks, [:embedding], using: :ivfflat, with: %{lists: 100})
  end

  def down do
    drop table(:chunks)
    execute "DROP EXTENSION IF EXISTS vector"
  end
end
