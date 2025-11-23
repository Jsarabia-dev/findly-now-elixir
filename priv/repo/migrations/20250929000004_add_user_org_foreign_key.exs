defmodule FindlyNow.Repo.Migrations.AddUserOrgForeignKey do
  use Ecto.Migration

  def change do
    alter table(:users) do
      modify :org_id, references(:organizations, type: :uuid, on_delete: :nilify_all)
    end
  end
end