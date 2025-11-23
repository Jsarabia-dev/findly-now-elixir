defmodule FindlyNow.Domain.Matching.Match do
  @moduledoc """
  Match entity - Domain layer.

  Represents a potential match between a LOST and FOUND post with AI-generated score.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "matches" do
    field :score, :integer
    field :status, :string, default: "pending"
    field :reasons, {:array, :string}, default: []
    field :confirmed_by_user_id, :binary_id
    field :both_confirmed_at, :utc_datetime

    # Foreign keys only - no belongs_to associations to respect DDD boundaries
    field :post_id, :binary_id
    field :candidate_post_id, :binary_id

    timestamps()
  end

  @doc false
  def changeset(match, attrs) do
    match
    |> cast(attrs, [
      :post_id,
      :candidate_post_id,
      :score,
      :status,
      :reasons,
      :confirmed_by_user_id,
      :both_confirmed_at
    ])
    |> validate_required([:post_id, :candidate_post_id, :score])
    |> validate_number(:score, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> validate_inclusion(:status, ["pending", "confirmed", "rejected", "mutual"])
  end
end
