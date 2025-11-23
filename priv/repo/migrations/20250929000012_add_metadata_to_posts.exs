defmodule FindlyNow.Repo.Migrations.AddMetadataToPosts do
  use Ecto.Migration

  def change do
    alter table(:posts) do
      add :metadata, :map, default: %{}
    end
  end
end