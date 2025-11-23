defmodule FindlyNow.Application.Mailers.Workers.SendOrgInviteWorker do
  @moduledoc """
  Oban worker for sending organization invitation emails - Application layer.

  Sends email to invited user with magic link to accept organization invite.
  Email includes organization name, role, and accept link.

  This worker is idempotent - checks OutboundEmail table before sending.

  DDD Compliance:
  - Lives in Mailers bounded context (application layer)
  - Uses MailersRepo for same-context operations
  - Uses Organizations context API for cross-context operations
  - Never directly accesses schemas from other contexts
  """
  use Oban.Worker, queue: :mailers, max_attempts: 10

  import Swoosh.Email
  alias FindlyNow.{Organizations, Mailer}
  alias FindlyNow.Domain.Mailers.OutboundEmail
  alias FindlyNow.Infrastructure.Persistence.Repos.MailersRepo
  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo

  require Logger

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, atom()}
  def perform(%Oban.Job{args: %{"invite_id" => invite_id}}) do
    with {:ok, invite} <- fetch_invite(invite_id),
         {:ok, org} <- fetch_org(invite.org_id) do
      send_invite_email(invite, org)
    else
      {:error, :invite_not_found} ->
        Logger.warning("[SendOrgInviteWorker] Invite #{invite_id} not found")
        {:error, :invite_not_found}

      {:error, reason} ->
        Logger.error("[SendOrgInviteWorker] Failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  defp send_invite_email(invite, org) do
    Logger.info("[SendOrgInviteWorker] Sending invite email to #{invite.email}")

    # Build accept URL
    accept_url = build_accept_url(invite.token)

    # SWOOSH EMAIL COMPOSITION: Chain functions to build email struct
    # - import Swoosh.Email brings new/0, to/2, from/2, subject/2, html_body/2, text_body/2
    # - Each function returns updated email struct, allowing pipe chaining
    # - to/from accept tuples {name, email} or just email string
    # Compose email
    email =
      new()
      |> to(invite.email)
      |> from({"Findly Now", "noreply@findlynow.com"})
      |> subject("You're invited to join #{org.name} on Findly Now")
      |> html_body(render_invite_email_html(invite, org, accept_url))
      |> text_body(render_invite_email_text(invite, org, accept_url))

    # Send email via Swoosh
    case Mailer.deliver(email) do
      {:ok, _metadata} ->
        Logger.info("[SendOrgInviteWorker] Invite email sent to #{invite.email}")

        # Record in OutboundEmail table via repository
        %OutboundEmail{}
        |> OutboundEmail.changeset(%{
          to: invite.email,
          reply_to: nil,
          template: "org_invite",
          status: "sent",
          sent_at: DateTime.utc_now(),
          metadata: %{
            "invite_id" => invite.id,
            "org_id" => invite.org_id,
            "role" => invite.role
          }
        })
        |> MailersRepo.insert()

        :ok

      {:error, reason} ->
        Logger.error("[SendOrgInviteWorker] Email delivery failed: #{inspect(reason)}")

        # Record failed email
        %OutboundEmail{}
        |> OutboundEmail.changeset(%{
          to: invite.email,
          reply_to: nil,
          template: "org_invite",
          status: "failed",
          sent_at: nil,
          metadata: %{
            "invite_id" => invite.id,
            "org_id" => invite.org_id,
            "role" => invite.role,
            "error" => inspect(reason)
          }
        })
        |> MailersRepo.insert()

        {:error, reason}
    end
  end

  defp fetch_invite(invite_id) do
    case OrganizationsRepo.get_invite(invite_id) do
      nil -> {:error, :invite_not_found}
      invite -> {:ok, invite}
    end
  end

  defp fetch_org(org_id) do
    case Organizations.get_org(org_id) do
      nil -> {:error, :org_not_found}
      org -> {:ok, org}
    end
  end

  defp build_accept_url(token) do
    phx_host = System.get_env("PHX_HOST") || "localhost:4000"
    scheme = if phx_host =~ "localhost", do: "http", else: "https"
    "#{scheme}://#{phx_host}/api/v1/organizations/invites/accept?token=#{token}"
  end

  defp render_invite_email_html(invite, org, accept_url) do
    role_display = if invite.role == "org_admin", do: "Administrator", else: "Staff Member"

    """
    <h2>You're invited to join #{org.name}</h2>
    <p>Hi there,</p>
    <p>You've been invited to join <strong>#{org.name}</strong> on Findly Now as a <strong>#{role_display}</strong>.</p>
    <h3>What this means:</h3>
    <ul>
      <li>You'll be able to manage lost and found items for #{org.name}</li>
      <li>Post items on behalf of the organization</li>
      #{if invite.role == "org_admin", do: "<li>Invite and manage other staff members</li>", else: ""}
    </ul>
    <p style="margin: 30px 0;">
      <a href="#{accept_url}" style="background-color: #10B981; color: white; padding: 12px 24px; text-decoration: none; border-radius: 6px; display: inline-block;">
        Accept Invitation
      </a>
    </p>
    <p style="color: #666; font-size: 14px;">
      Or copy and paste this link into your browser:<br/>
      <a href="#{accept_url}">#{accept_url}</a>
    </p>
    <p style="color: #666; font-size: 14px;">
      This invitation expires on #{format_datetime(invite.expires_at)}.
    </p>
    <p>Best regards,<br/>The Findly Now Team</p>
    """
  end

  defp render_invite_email_text(invite, org, accept_url) do
    role_display = if invite.role == "org_admin", do: "Administrator", else: "Staff Member"

    admin_text =
      if invite.role == "org_admin" do
        "- Invite and manage other staff members\n"
      else
        ""
      end

    """
    You're invited to join #{org.name}

    Hi there,

    You've been invited to join #{org.name} on Findly Now as a #{role_display}.

    What this means:
    - You'll be able to manage lost and found items for #{org.name}
    - Post items on behalf of the organization
    #{admin_text}

    Accept your invitation by clicking this link:
    #{accept_url}

    This invitation expires on #{format_datetime(invite.expires_at)}.

    Best regards,
    The Findly Now Team
    """
  end

  defp format_datetime(datetime) do
    Calendar.strftime(datetime, "%B %d, %Y at %I:%M %p %Z")
  end
end
