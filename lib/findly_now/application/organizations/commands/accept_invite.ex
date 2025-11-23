defmodule FindlyNow.Application.Organizations.Commands.AcceptInvite do
  @moduledoc """
  Command: Accept organization invitation.
  """

  alias Ecto.Multi
  alias FindlyNow.Repo
  alias FindlyNow.Domain.Organizations.OrgInvite
  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo

  @spec execute(String.t()) ::
          {:ok, map()}
          | {:error, :invalid_token | :invite_already_used | :invite_expired | atom()}
  def execute(token) when is_binary(token) do
    case OrganizationsRepo.get_invite_by_token(token) do
      nil ->
        {:error, :invalid_token}

      invite ->
        if invite.status != "pending" do
          {:error, :invite_already_used}
        else
          now = DateTime.utc_now()

          if DateTime.compare(now, invite.expires_at) == :gt do
            {:error, :invite_expired}
          else
            process_invite_acceptance(invite)
          end
        end
    end
  end

  defp process_invite_acceptance(invite) do
    # Ecto.Multi: Composes multiple DB operations into a single atomic transaction
    # If ANY step fails, ALL changes are rolled back automatically (ACID guarantees)
    Multi.new()
    # Multi.run/3: Executes a function within the transaction
    # - First arg: atom name for this step (used to reference results)
    # - Second arg: function(repo, changes_map) where changes_map contains results from previous steps
    # - Must return {:ok, value} or {:error, reason}
    |> Multi.run(:invite, fn _repo, _changes ->
      # Step 1: Mark invite as accepted
      invite
      |> OrgInvite.changeset(%{status: "accepted"})
      |> OrganizationsRepo.update_invite()
    end)
    |> Multi.run(:update_user, fn _repo, _changes ->
      # Step 2: Get or create user, then assign to organization
      # Get or create user by invite email
      user =
        case FindlyNow.Accounts.get_user_by_email(invite.email) do
          nil ->
            case FindlyNow.Accounts.create_user(%{email: invite.email}) do
              {:ok, user} -> user
              {:error, _} -> nil
            end

          existing_user ->
            existing_user
        end

      if user do
        FindlyNow.Accounts.assign_user_to_org(user, invite.org_id, invite.role)
      else
        {:error, :user_creation_failed}
      end
    end)
    # Repo.transaction/1: Executes the Multi pipeline in a single database transaction
    |> Repo.transaction()
    # Pattern match on transaction result to extract values or errors
    # Transaction returns {:ok, %{step_name: result, ...}} on success
    # or {:error, failed_step_name, error_value, %{completed_steps...}} on failure
    |> case do
      {:ok, %{invite: invite}} -> {:ok, invite}
      # If :invite step fails, return the changeset errors
      {:error, :invite, changeset, _} -> {:error, changeset}
      # If :update_user step fails, return the error reason
      {:error, :update_user, reason, _} -> {:error, reason}
    end
  end
end
