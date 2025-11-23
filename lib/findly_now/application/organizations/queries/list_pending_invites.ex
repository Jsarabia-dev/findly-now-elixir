defmodule FindlyNow.Application.Organizations.Queries.ListPendingInvites do
  @moduledoc """
  Query: List pending invites for an organization.
  """

  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo

  @spec execute(String.t()) :: [map()]
  def execute(org_id) do
    OrganizationsRepo.list_pending_invites(org_id)
  end
end
