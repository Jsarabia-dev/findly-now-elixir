defmodule FindlyNow.Application.Accounts.Queries.GetUserByEmail do
  @moduledoc "Application query: Get user by email"

  alias FindlyNow.Infrastructure.Persistence.Repos.AccountsRepo
  alias FindlyNow.Domain.Accounts.User

  @spec execute(String.t()) :: User.t() | nil
  def execute(email) do
    AccountsRepo.get_by_email(email)
  end
end
