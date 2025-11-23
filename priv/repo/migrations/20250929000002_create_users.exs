defmodule FindlyNow.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    create table(:users, primary_key: false) do
      add :id, :uuid, primary_key: true, default: fragment("gen_random_uuid()")
      add :email, :string, null: false
      add :display_name, :string
      add :role, :string, null: false, default: "user"
      # Foreign key added in separate migration after organizations table exists
      add :org_id, :uuid

      timestamps()
    end

    create unique_index(:users, [:email])
    create index(:users, [:org_id])
  end
end
