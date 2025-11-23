defmodule FindlyNow.Domain.Organizations.Organization do
  @moduledoc """
  Organization entity (Aggregate Root) - Domain layer.

  Represents a B2B venue organization (library, arena, theater).
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "organizations" do
    field :name, :string
    field :slug, :string
    field :logo_url, :string
    field :plan, :string, default: "free"

    timestamps()
  end

  @doc false
  def changeset(organization, attrs) do
    organization
    |> cast(attrs, [:name, :slug, :logo_url, :plan])
    |> validate_required([:name, :slug])
    |> validate_length(:name, min: 2, max: 100)
    |> validate_format(:slug, ~r/^[a-z0-9-]+$/,
      message: "must be lowercase alphanumeric with hyphens"
    )
    |> validate_inclusion(:plan, ["free", "pro"])
    |> unique_constraint(:slug)
  end
end
