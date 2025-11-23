defmodule FindlyNow.Application.Accounts.Queries.ListOrgUsers do
  @moduledoc "Application query: List all users in an organization"

  alias FindlyNow.Infrastructure.Persistence.Repos.AccountsRepo
  alias FindlyNow.Domain.Accounts.User

  @spec execute(String.t()) :: [User.t()]
  def execute(org_id) do
    AccountsRepo.list_by_org(org_id)
  end
end
