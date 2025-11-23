defmodule FindlyNow.Repo.Migrations.CreateOrgInvites do
  use Ecto.Migration

  def change do
    create table(:org_invites, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :email, :string, null: false
      add :role, :string, null: false
      add :status, :string, default: "pending", null: false
      add :token, :string, null: false
      add :expires_at, :utc_datetime, null: false
      add :org_id, references(:organizations, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps()
    end

    create unique_index(:org_invites, [:token])
    create index(:org_invites, [:org_id])
    create index(:org_invites, [:email])
    create index(:org_invites, [:status])
  end
end