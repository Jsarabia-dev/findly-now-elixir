defmodule FindlyNow.Accounts do
  @moduledoc """
  Accounts context facade - Public API (DDD compliant).

  This module serves as the bounded context entry point.
  ALL operations delegate to the Application layer - NO direct Repo access!

  Manages user authentication, identity, and profile management.
  """

  alias FindlyNow.Application.Accounts.Commands
  alias FindlyNow.Application.Accounts.Queries
  alias FindlyNow.Domain.Accounts.User

  @magic_link_expiry_seconds 900

  # ============================================================================
  # Public API - Queries
  # ============================================================================

  @doc "Gets a single user by ID"
  @spec get_user(String.t()) :: User.t() | nil
  def get_user(id), do: Queries.GetUser.execute(id)

  @doc "Gets a user by email"
  @spec get_user_by_email(String.t()) :: User.t() | nil
  def get_user_by_email(email), do: Queries.GetUserByEmail.execute(email)

  @doc "Lists all users in an organization"
  @spec list_org_users(String.t()) :: [User.t()]
  def list_org_users(org_id), do: Queries.ListOrgUsers.execute(org_id)

  # ============================================================================
  # Public API - Commands
  # ============================================================================

  @doc "Creates a new user"
  @spec create_user(map()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def create_user(attrs), do: Commands.CreateUser.execute(attrs)

  @doc "Updates a user"
  @spec update_user(User.t(), map()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def update_user(%User{} = user, attrs), do: Commands.UpdateUser.execute(user, attrs)

  @doc "Assigns a user to an organization with a role"
  @spec assign_user_to_org(User.t(), String.t(), String.t()) ::
          {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def assign_user_to_org(%User{} = user, org_id, role) do
    Commands.AssignUserToOrg.execute(user, org_id, role)
  end

  # ============================================================================
  # Magic Link Authentication
  # ============================================================================

  @doc """
  Creates a magic link for authentication via Supabase Auth.

  Sends a magic link email and returns result.
  Uses Application layer command (DDD-compliant).
  """
  @spec create_magic_link(String.t()) :: {:ok, map()} | {:error, atom()}
  def create_magic_link(email) when is_binary(email) do
    email = String.downcase(email)
    Commands.CreateMagicLink.execute(email)
  end

  @doc """
  Verifies a magic link token and returns user + JWT.

  Uses Supabase Auth for verification and Guardian for JWT generation.
  Returns {:ok, user, jwt} or {:error, reason}.
  """
  @spec verify_magic_link(String.t()) :: {:ok, User.t(), String.t()} | {:error, atom()}
  def verify_magic_link(token) when is_binary(token) do
    Commands.VerifyMagicLink.execute(token)
  end

  # ============================================================================
  # Helpers
  # ============================================================================

  @doc "Returns a changeset for tracking user changes"
  @spec change_user(User.t(), map()) :: Ecto.Changeset.t()
  def change_user(%User{} = user, attrs \\ %{}) do
    User.changeset(user, attrs)
  end

  # ============================================================================
  # Private Functions
  # ============================================================================

  defp extract_display_name(email) do
    email
    |> String.split("@")
    |> List.first()
    |> String.replace(~r/[^a-zA-Z0-9]/, " ")
    |> String.trim()
    |> case do
      "" -> "User"
      name -> name |> String.split() |> Enum.map(&String.capitalize/1) |> Enum.join(" ")
    end
  end

  defp generate_secure_token do
    :crypto.strong_rand_bytes(32)
    |> Base.url_encode64(padding: false)
  end
end
