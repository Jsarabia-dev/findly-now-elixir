defmodule FindlyNow.Infrastructure.Persistence.Repos.AccountsRepo do
  @moduledoc """
  Repository for Accounts bounded context - Infrastructure layer.

  Handles all database operations for User entities.
  """
  import Ecto.Query
  alias FindlyNow.Repo
  alias FindlyNow.Domain.Accounts.User

  @doc "Get user by ID"
  @spec get(binary()) :: User.t() | nil
  def get(id) do
    Repo.get(User, id)
  end

  @doc "Get user by email"
  @spec get_by_email(String.t()) :: User.t() | nil
  def get_by_email(email) do
    Repo.get_by(User, email: String.downcase(email))
  end

  @doc """
  Insert new user.

  Accepts either a User struct or a changeset.
  """
  @spec insert(User.t() | Ecto.Changeset.t()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def insert(%User{} = user) do
    Repo.insert(user)
  end

  def insert(changeset) do
    Repo.insert(changeset)
  end

  @doc "Update user"
  @spec update(Ecto.Changeset.t()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def update(changeset) do
    Repo.update(changeset)
  end

  @doc "Delete user"
  @spec delete(User.t()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def delete(%User{} = user) do
    Repo.delete(user)
  end

  @doc "List users by org_id"
  @spec list_by_org(binary()) :: [User.t()]
  def list_by_org(org_id) do
    User
    |> where([u], u.org_id == ^org_id)
    |> order_by([u], asc: u.inserted_at)
    |> Repo.all()
  end

  @doc "List staff and admin users by org_id (excludes regular users)"
  @spec list_staff_by_org(binary()) :: [User.t()]
  def list_staff_by_org(org_id) do
    User
    |> where([u], u.org_id == ^org_id and u.role in ["staff", "org_admin"])
    |> order_by([u], asc: u.inserted_at)
    |> Repo.all()
  end

  @doc "List all users"
  @spec all() :: [User.t()]
  def all do
    Repo.all(User)
  end
end
