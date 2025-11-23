defmodule FindlyNow.Domain.Media.MediaAsset do
  @moduledoc """
  MediaAsset entity - Domain layer.

  Represents a photo or video attached to a post with processing metadata.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "media_assets" do
    field :kind, :string
    field :storage_path, :string
    field :public_url, :string
    field :thumbnail_512_url, :string
    field :thumbnail_128_url, :string
    field :poster_url, :string
    field :order_index, :integer, default: 0
    field :metadata, :map, default: %{}

    # Foreign key only - no belongs_to association to respect DDD boundaries
    field :post_id, :binary_id

    timestamps()
  end

  @doc false
  def changeset(media_asset, attrs) do
    media_asset
    |> cast(attrs, [
      :kind,
      :storage_path,
      :public_url,
      :thumbnail_512_url,
      :thumbnail_128_url,
      :poster_url,
      :order_index,
      :metadata,
      :post_id
    ])
    |> validate_required([:kind, :storage_path, :post_id])
    |> validate_inclusion(:kind, ["photo", "video"])
    |> validate_number(:order_index, greater_than_or_equal_to: 0)
  end
end
