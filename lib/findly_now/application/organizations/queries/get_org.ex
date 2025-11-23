defmodule FindlyNow.Application.Organizations.Queries.GetOrg do
  @moduledoc """
  Query: Get organization by ID.
  """

  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo
  alias FindlyNow.Domain.Organizations.Organization

  @spec execute(String.t()) :: Organization.t() | nil
  def execute(id) do
    OrganizationsRepo.get_org(id)
  end
end
