defmodule FindlyNow.Organizations do
  @moduledoc """
  Organizations context facade - Public API (DDD compliant).

  This module serves as the bounded context entry point.
  ALL operations delegate to the Application/Infrastructure layers - NO direct Repo access!

  Manages organizations (B2B venues) and staff invitations.
  """

  alias FindlyNow.Application.Organizations.Commands
  alias FindlyNow.Application.Organizations.Queries
  alias FindlyNow.Domain.Organizations.Organization

  # ============================================================================
  # Organization CRUD
  # ============================================================================

  @doc "Gets an organization by ID"
  @spec get_org(String.t()) :: Organization.t() | nil
  def get_org(id), do: Queries.GetOrg.execute(id)

  @doc "Gets an organization by slug"
  @spec get_org_by_slug(String.t()) :: Organization.t() | nil
  def get_org_by_slug(slug), do: Queries.GetOrgBySlug.execute(slug)

  @doc "Creates an organization and assigns creator as org_admin"
  @spec create_org(map(), String.t()) ::
          {:ok, Organization.t()} | {:error, Ecto.Changeset.t()}
  def create_org(attrs, creating_user_id) when is_binary(creating_user_id) do
    Commands.CreateOrg.execute(attrs, creating_user_id)
  end

  @doc "Updates an organization"
  @spec update_org(Organization.t(), map()) ::
          {:ok, Organization.t()} | {:error, Ecto.Changeset.t()}
  def update_org(%Organization{} = org, attrs) do
    Commands.UpdateOrg.execute(org, attrs)
  end

  @doc "Deletes an organization (cascades to invites, nullifies user/post org_id)"
  @spec delete_org(Organization.t()) :: {:ok, Organization.t()} | {:error, Ecto.Changeset.t()}
  def delete_org(%Organization{} = org) do
    Commands.DeleteOrg.execute(org)
  end

  @doc "Returns a changeset for tracking organization changes"
  @spec change_org(Organization.t(), map()) :: Ecto.Changeset.t()
  def change_org(%Organization{} = org, attrs \\ %{}) do
    Organization.changeset(org, attrs)
  end

  # ============================================================================
  # Organization Invites
  # ============================================================================

  @doc "Invites a staff member to an organization"
  @spec invite_staff(String.t(), String.t(), String.t()) :: {:ok, map()} | {:error, atom()}
  def invite_staff(org_id, email, role)
      when is_binary(org_id) and is_binary(email) and role in ["staff", "org_admin"] do
    Commands.InviteStaff.execute(org_id, email, role)
  end

  @doc "Accepts an organization invite"
  @spec accept_invite(String.t()) :: {:ok, map()} | {:error, atom()}
  def accept_invite(token) when is_binary(token) do
    Commands.AcceptInvite.execute(token)
  end

  @doc "Lists pending invites for an organization"
  @spec list_pending_invites(String.t()) :: [map()]
  def list_pending_invites(org_id), do: Queries.ListPendingInvites.execute(org_id)

  @doc "Lists staff members (staff and org_admin roles only) for an organization"
  @spec list_org_staff(String.t()) :: [map()]
  def list_org_staff(org_id), do: Queries.ListOrgStaff.execute(org_id)

  # ============================================================================
  # Authorization Checks
  # ============================================================================

  @doc "Checks if a user is an admin of the organization"
  @spec is_org_admin?(String.t(), String.t()) :: boolean()
  def is_org_admin?(user_id, org_id) when is_binary(user_id) and is_binary(org_id) do
    case FindlyNow.Accounts.get_user(user_id) do
      nil -> false
      user -> user.org_id == org_id and user.role == "org_admin"
    end
  end

  @doc "Checks if a user is staff or admin of the organization"
  @spec is_org_member?(String.t(), String.t()) :: boolean()
  def is_org_member?(user_id, org_id) when is_binary(user_id) and is_binary(org_id) do
    case FindlyNow.Accounts.get_user(user_id) do
      nil -> false
      user -> user.org_id == org_id and user.role in ["staff", "org_admin"]
    end
  end
end
