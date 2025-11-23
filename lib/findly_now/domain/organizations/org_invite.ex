defmodule FindlyNow.Domain.Organizations.OrgInvite do
  @moduledoc """
  OrgInvite entity - Domain layer.

  Represents an invitation for a staff member to join an organization.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "org_invites" do
    field :email, :string
    field :role, :string
    field :status, :string, default: "pending"
    field :token, :string
    field :expires_at, :utc_datetime

    # Foreign key only - no belongs_to association to respect DDD boundaries
    field :org_id, :binary_id

    timestamps()
  end

  @doc false
  def changeset(org_invite, attrs) do
    org_invite
    |> cast(attrs, [:org_id, :email, :role, :status, :token, :expires_at])
    |> validate_required([:org_id, :email, :role, :token, :expires_at])
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+$/, message: "must be a valid email")
    |> validate_inclusion(:role, ["staff", "org_admin"])
    |> validate_inclusion(:status, ["pending", "accepted", "expired"])
    |> unique_constraint(:token)
  end
end
