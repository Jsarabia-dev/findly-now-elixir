defmodule FindlyNow.Application.Organizations.Commands.InviteStaff do
  @moduledoc """
  Command: Invite staff member to organization.
  """

  alias FindlyNow.Mailers
  alias FindlyNow.Domain.Organizations.OrgInvite
  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo

  @invite_expiry_days 7

  @spec execute(String.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, Ecto.Changeset.t()}
  def execute(org_id, email, role)
      when is_binary(org_id) and is_binary(email) and role in ["staff", "org_admin"] do
    token = generate_invite_token()
    expires_at = DateTime.add(DateTime.utc_now(), @invite_expiry_days * 24 * 3600, :second)

    attrs = %{
      org_id: org_id,
      email: String.downcase(email),
      role: role,
      token: token,
      expires_at: expires_at,
      status: "pending"
    }

    case %OrgInvite{} |> OrgInvite.changeset(attrs) |> OrganizationsRepo.insert_invite() do
      {:ok, invite} = result ->
        # Trigger async invite email via Oban job
        Mailers.send_org_invite(invite.id)
        result

      error ->
        error
    end
  end

  defp generate_invite_token do
    :crypto.strong_rand_bytes(32)
    |> Base.url_encode64(padding: false)
  end
end
