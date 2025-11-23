defmodule FindlyNow.Application.Organizations.Commands.CreateOrg do
  @moduledoc """
  Command: Create organization and assign creator as org_admin.
  """

  alias Ecto.Multi
  alias FindlyNow.Repo
  alias FindlyNow.Domain.Organizations.Organization
  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo

  @spec execute(map(), String.t()) ::
          {:ok, Organization.t()} | {:error, Ecto.Changeset.t() | atom()}
  def execute(attrs, creating_user_id) when is_binary(creating_user_id) do
    # Ecto.Multi: Atomic transaction pattern - both steps succeed or both rollback
    Multi.new()
    |> Multi.run(:organization, fn _repo, _changes ->
      # Step 1: Create organization
      %Organization{}
      |> Organization.changeset(attrs)
      |> OrganizationsRepo.insert_org()
    end)
    # Multi.run receives results from previous steps in second parameter
    # Here %{organization: org} pattern matches the result from :organization step
    |> Multi.run(:update_user, fn _repo, %{organization: org} ->
      # Step 2: Assign creating user as org_admin (uses org.id from step 1)
      case FindlyNow.Accounts.get_user(creating_user_id) do
        nil ->
          {:error, :user_not_found}

        user ->
          FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")
      end
    end)
    # Execute transaction - if either step fails, both rollback
    |> Repo.transaction()
    # Extract organization from successful transaction or return specific error
    |> case do
      {:ok, %{organization: org}} -> {:ok, org}
      {:error, :organization, changeset, _} -> {:error, changeset}
      {:error, :update_user, reason, _} -> {:error, reason}
    end
  end
end
