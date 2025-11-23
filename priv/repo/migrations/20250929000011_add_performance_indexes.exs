defmodule FindlyNow.Repo.Migrations.AddPerformanceIndexes do
  use Ecto.Migration

  def change do
    # Posts indexes (some already exist from create_posts migration)
    create_if_not_exists index(:posts, [:user_id])
    create_if_not_exists index(:posts, [:org_id])
    create_if_not_exists index(:posts, [:type])
    create_if_not_exists index(:posts, [:status])
    create_if_not_exists index(:posts, [:inserted_at])
    # GIST index for geospatial queries (location index already exists in create_posts)
    execute "CREATE INDEX IF NOT EXISTS posts_location_gist_idx ON posts USING GIST (location)",
            "DROP INDEX IF EXISTS posts_location_gist_idx"

    # Media Assets indexes
    create_if_not_exists index(:media_assets, [:post_id])
    create_if_not_exists index(:media_assets, [:kind])
    create_if_not_exists index(:media_assets, [:order_index])

    # Matches indexes
    create_if_not_exists index(:matches, [:post_id])
    create_if_not_exists index(:matches, [:candidate_post_id])
    create_if_not_exists index(:matches, [:status])
    create_if_not_exists unique_index(:matches, [:post_id, :candidate_post_id])

    # Users indexes (org_id index already exists from create_users)
    create_if_not_exists index(:users, [:org_id])
    create_if_not_exists index(:users, [:role])

    # Org Invites indexes already created in create_org_invites migration
  end
end