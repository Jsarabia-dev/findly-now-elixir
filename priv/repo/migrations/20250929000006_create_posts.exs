defmodule FindlyNow.Repo.Migrations.CreatePosts do
  use Ecto.Migration

  def change do
    create table(:posts, primary_key: false) do
      add :id, :uuid, primary_key: true, default: fragment("gen_random_uuid()")
      add :type, :string, null: false
      add :status, :string, null: false, default: "pending_enrichment"
      add :enhanced, :boolean, null: false, default: false
      add :caption, :string
      add :tags, {:array, :string}, default: []
      add :location, :geometry
      add :user_id, references(:users, type: :uuid, on_delete: :delete_all), null: false
      add :org_id, references(:organizations, type: :uuid, on_delete: :nilify_all)

      timestamps()
    end

    create index(:posts, [:user_id])
    create index(:posts, [:org_id])
    create index(:posts, [:type])
    create index(:posts, [:status])
    create index(:posts, [:inserted_at])
    create index(:posts, [:location], using: :gist)
  end
end
