defmodule FindlyNow.Repo.Migrations.RemoveAiEnrichmentFromPosts do
  use Ecto.Migration

  def up do
    # Update existing posts: change "pending_enrichment" status to "active"
    execute """
    UPDATE posts
    SET status = 'active'
    WHERE status = 'pending_enrichment'
    """

    # Remove the enhanced boolean field
    alter table(:posts) do
      remove :enhanced
    end

    # Update status column default from "pending_enrichment" to "active"
    execute "ALTER TABLE posts ALTER COLUMN status SET DEFAULT 'active'"
  end

  def down do
    # Restore the enhanced field
    alter table(:posts) do
      add :enhanced, :boolean, default: false, null: false
    end

    # Restore old default
    execute "ALTER TABLE posts ALTER COLUMN status SET DEFAULT 'pending_enrichment'"

    # Set enhanced=true for all existing posts (since we removed AI enrichment)
    execute "UPDATE posts SET enhanced = true"
  end
end
