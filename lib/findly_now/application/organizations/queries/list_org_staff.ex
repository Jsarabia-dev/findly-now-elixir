defmodule FindlyNow.Application.Organizations.Queries.ListOrgStaff do
  @moduledoc "Application query: List staff and admin users in an organization"

  alias FindlyNow.Infrastructure.Persistence.Repos.AccountsRepo
  alias FindlyNow.Domain.Accounts.User

  @spec execute(String.t()) :: [User.t()]
  def execute(org_id) do
    AccountsRepo.list_staff_by_org(org_id)
  end
end
