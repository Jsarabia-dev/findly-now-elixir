defmodule FindlyNow.Application.Organizations.Commands.DeleteOrg do
  @moduledoc """
  Command: Delete organization.

  Cascade behavior (configured in migrations):
  - org_invites: DELETE (all invites deleted)
  - users.org_id: SET NULL (users unassigned from org)
  - posts.org_id: SET NULL (posts unassigned from org)
  """

  alias FindlyNow.Domain.Organizations.Organization
  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo

  @spec execute(Organization.t()) :: {:ok, Organization.t()} | {:error, Ecto.Changeset.t()}
  def execute(%Organization{} = org) do
    OrganizationsRepo.delete_org(org)
  end
end
