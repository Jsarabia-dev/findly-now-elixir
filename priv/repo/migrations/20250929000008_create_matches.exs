defmodule FindlyNow.Repo.Migrations.CreateMatches do
  use Ecto.Migration

  def change do
    create table(:matches, primary_key: false) do
      add :id, :uuid, primary_key: true, default: fragment("gen_random_uuid()")
      add :post_id, references(:posts, type: :uuid, on_delete: :delete_all), null: false
      add :candidate_post_id, references(:posts, type: :uuid, on_delete: :delete_all), null: false
      add :score, :integer, null: false
      add :status, :string, null: false, default: "pending"
      add :reasons, {:array, :string}, default: []
      add :confirmed_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all)
      add :both_confirmed_at, :utc_datetime

      timestamps()
    end

    create index(:matches, [:post_id])
    create index(:matches, [:candidate_post_id])
    create index(:matches, [:status])
    create unique_index(:matches, [:post_id, :candidate_post_id])
  end
end
