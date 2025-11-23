defmodule FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo do
  @moduledoc """
  Repository for Organizations bounded context - Infrastructure layer.

  Handles all database operations for Organization and OrgInvite entities.
  """
  import Ecto.Query
  alias FindlyNow.Repo
  alias FindlyNow.Domain.Organizations.{Organization, OrgInvite}

  # Organization operations

  @doc "Get organization by ID"
  @spec get_org(binary()) :: Organization.t() | nil
  def get_org(id) do
    Repo.get(Organization, id)
  end

  @doc "Get organization by slug"
  @spec get_org_by_slug(String.t()) :: Organization.t() | nil
  def get_org_by_slug(slug) do
    Repo.get_by(Organization, slug: String.downcase(slug))
  end

  @doc "Insert new organization"
  @spec insert_org(Ecto.Changeset.t()) :: {:ok, Organization.t()} | {:error, Ecto.Changeset.t()}
  def insert_org(changeset) do
    Repo.insert(changeset)
  end

  @doc "Update organization"
  @spec update_org(Ecto.Changeset.t()) :: {:ok, Organization.t()} | {:error, Ecto.Changeset.t()}
  def update_org(changeset) do
    Repo.update(changeset)
  end

  @doc "Delete organization"
  @spec delete_org(Organization.t()) :: {:ok, Organization.t()} | {:error, Ecto.Changeset.t()}
  def delete_org(%Organization{} = org) do
    Repo.delete(org)
  end

  # OrgInvite operations

  @doc "Get invite by ID"
  @spec get_invite(binary()) :: OrgInvite.t() | nil
  def get_invite(id) do
    Repo.get(OrgInvite, id)
  end

  @doc "Get invite by token"
  @spec get_invite_by_token(String.t()) :: OrgInvite.t() | nil
  def get_invite_by_token(token) do
    Repo.get_by(OrgInvite, token: token)
  end

  @doc "List pending invites for organization"
  @spec list_pending_invites(binary()) :: [OrgInvite.t()]
  def list_pending_invites(org_id) do
    OrgInvite
    |> where([i], i.org_id == ^org_id and i.status == "pending")
    |> where([i], i.expires_at > ^DateTime.utc_now())
    |> order_by([i], desc: i.inserted_at)
    |> Repo.all()
  end

  @doc "Insert new invite"
  @spec insert_invite(Ecto.Changeset.t()) :: {:ok, OrgInvite.t()} | {:error, Ecto.Changeset.t()}
  def insert_invite(changeset) do
    Repo.insert(changeset)
  end

  @doc "Update invite"
  @spec update_invite(Ecto.Changeset.t()) :: {:ok, OrgInvite.t()} | {:error, Ecto.Changeset.t()}
  def update_invite(changeset) do
    Repo.update(changeset)
  end

  @doc "Delete invite"
  @spec delete_invite(OrgInvite.t()) :: {:ok, OrgInvite.t()} | {:error, Ecto.Changeset.t()}
  def delete_invite(%OrgInvite{} = invite) do
    Repo.delete(invite)
  end
end
