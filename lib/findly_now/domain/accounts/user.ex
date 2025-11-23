defmodule FindlyNow.Domain.Accounts.User do
  @moduledoc """
  User entity - Domain layer (pure business logic).

  Represents a user in the system with email-based authentication.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "users" do
    field :email, :string
    field :display_name, :string
    field :role, :string, default: "user"

    # Foreign key only - no belongs_to association to respect DDD boundaries
    field :org_id, :binary_id

    timestamps()
  end

  @doc false
  def changeset(user, attrs) do
    user
    |> cast(attrs, [:email, :display_name, :role, :org_id])
    |> validate_required([:email])
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+$/, message: "must be a valid email")
    |> validate_length(:display_name, max: 100)
    |> validate_inclusion(:role, ["user", "staff", "org_admin"])
    |> unique_constraint(:email)
  end
end
