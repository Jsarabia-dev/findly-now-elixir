defmodule FindlyNow.Application.Accounts.Commands.AssignUserToOrg do
  @moduledoc "Application command: Assign user to organization"

  alias FindlyNow.Domain.Accounts.User
  alias FindlyNow.Infrastructure.Persistence.Repos.AccountsRepo

  @spec execute(User.t(), String.t(), String.t()) ::
          {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def execute(%User{} = user, org_id, role)
      when is_binary(org_id) and role in ["user", "staff", "org_admin"] do
    user
    |> User.changeset(%{org_id: org_id, role: role})
    |> AccountsRepo.update()
  end
end
