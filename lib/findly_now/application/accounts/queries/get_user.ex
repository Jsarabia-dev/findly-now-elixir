defmodule FindlyNow.Application.Accounts.Queries.GetUser do
  @moduledoc """
  Application query: Get a user by ID.

  Uses AccountsRepo for data access.
  """
  alias FindlyNow.Infrastructure.Persistence.Repos.AccountsRepo
  alias FindlyNow.Domain.Accounts.User

  @spec execute(String.t()) :: User.t() | nil
  def execute(id) do
    AccountsRepo.get(id)
  end
end
