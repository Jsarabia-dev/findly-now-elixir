defmodule FindlyNow.Repo.Migrations.AddTitleToPosts do
  use Ecto.Migration

  def change do
    alter table(:posts) do
      add :title, :string, size: 50, null: false, default: "Untitled"
    end
  end
end
