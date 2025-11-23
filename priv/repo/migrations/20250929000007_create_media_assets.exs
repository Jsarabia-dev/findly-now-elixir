defmodule FindlyNow.Repo.Migrations.CreateMediaAssets do
  use Ecto.Migration

  def change do
    create table(:media_assets, primary_key: false) do
      add :id, :uuid, primary_key: true, default: fragment("gen_random_uuid()")
      add :post_id, references(:posts, type: :uuid, on_delete: :delete_all), null: false
      add :kind, :string, null: false
      add :storage_path, :string, null: false
      add :public_url, :string
      add :thumbnail_512_url, :string
      add :thumbnail_128_url, :string
      add :poster_url, :string
      add :order_index, :integer, null: false, default: 0
      add :metadata, :map, default: %{}

      timestamps()
    end

    create index(:media_assets, [:post_id])
    create index(:media_assets, [:kind])
    create index(:media_assets, [:order_index])
  end
end
