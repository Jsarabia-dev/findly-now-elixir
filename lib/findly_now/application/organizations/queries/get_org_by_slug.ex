defmodule FindlyNow.Application.Organizations.Queries.GetOrgBySlug do
  @moduledoc """
  Query: Get organization by slug.
  """

  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo
  alias FindlyNow.Domain.Organizations.Organization

  @spec execute(String.t()) :: Organization.t() | nil
  def execute(slug) do
    OrganizationsRepo.get_org_by_slug(slug)
  end
end
