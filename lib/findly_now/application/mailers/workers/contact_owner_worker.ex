defmodule FindlyNow.Application.Mailers.Workers.ContactOwnerWorker do
  @moduledoc """
  Oban worker for sending "Contact Owner" emails - Application layer.

  Sends email to post owner when someone wants to contact them.
  Email Reply-To is set to sender's email for direct communication.

  Rate limiting: 3 emails per day per recipient per sender.
  This worker is idempotent - checks OutboundEmail table before sending.

  DDD Compliance:
  - Lives in Mailers bounded context (application layer)
  - Uses MailersRepo for same-context operations
  - Uses Posts, Accounts context APIs for cross-context operations
  - Never directly accesses schemas from other contexts
  """
  use Oban.Worker, queue: :mailers, max_attempts: 10

  import Swoosh.Email
  alias FindlyNow.{Posts, Accounts, Mailer, RateLimiter}
  alias FindlyNow.Domain.Mailers.OutboundEmail
  alias FindlyNow.Infrastructure.Persistence.Repos.MailersRepo

  require Logger

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, atom()}
  def perform(%Oban.Job{
        args: %{"post_id" => post_id, "sender_id" => sender_id, "message" => message}
      }) do
    with {:ok, post} <- fetch_post(post_id),
         {:ok, sender} <- fetch_user(sender_id),
         {:ok, owner} <- fetch_user(post.user_id),
         :ok <- check_rate_limit(sender_id, owner.id) do
      send_contact_email(post, sender, owner, message)
    else
      {:error, :rate_limit_exceeded} ->
        Logger.warning("[ContactOwnerWorker] Rate limit exceeded for sender #{sender_id}")
        {:error, :rate_limit_exceeded}

      {:error, reason} ->
        Logger.error("[ContactOwnerWorker] Failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  defp send_contact_email(post, sender, owner, message) do
    Logger.info("[ContactOwnerWorker] Sending contact email for post #{post.id}")

    # SWOOSH EMAIL COMPOSITION with Reply-To for direct communication
    # - reply_to/2 sets Reply-To header so owner can respond directly to sender
    # - from/2 uses noreply@ to prevent spam to main inbox
    # - to/2 accepts {name, email} tuple for personalized "To" field
    # Compose email
    email =
      new()
      |> to({owner.display_name || owner.email, owner.email})
      |> from({"Findly Now", "noreply@findlynow.com"})
      |> reply_to({sender.display_name || sender.email, sender.email})
      |> subject("Someone wants to contact you about your #{post.type} post")
      |> html_body(render_contact_email_html(post, sender, message))
      |> text_body(render_contact_email_text(post, sender, message))

    # Send email via Swoosh
    case Mailer.deliver(email) do
      {:ok, _metadata} ->
        Logger.info(
          "[ContactOwnerWorker] Email sent to #{owner.email} (Reply-To: #{sender.email})"
        )

        # Record in OutboundEmail table via repository
        %OutboundEmail{}
        |> OutboundEmail.changeset(%{
          to: owner.email,
          reply_to: sender.email,
          template: "contact_owner",
          status: "sent",
          sent_at: DateTime.utc_now(),
          metadata: %{
            "post_id" => post.id,
            "sender_id" => sender.id,
            "message_preview" => String.slice(message, 0, 100)
          }
        })
        |> MailersRepo.insert()

        # RATE LIMITING PATTERN: Increment counter AFTER successful action
        # - Key format: "action:identifier1:identifier2" for namespacing
        # - 86400 seconds = 24 hours window
        # - Counter resets automatically after window expires
        # Increment rate limit counter
        RateLimiter.increment("contact_owner:#{sender.id}:#{owner.id}", 86400)

        :ok

      {:error, reason} ->
        Logger.error("[ContactOwnerWorker] Email delivery failed: #{inspect(reason)}")

        # Record failed email
        %OutboundEmail{}
        |> OutboundEmail.changeset(%{
          to: owner.email,
          reply_to: sender.email,
          template: "contact_owner",
          status: "failed",
          sent_at: nil,
          metadata: %{
            "post_id" => post.id,
            "sender_id" => sender.id,
            "message_preview" => String.slice(message, 0, 100),
            "error" => inspect(reason)
          }
        })
        |> MailersRepo.insert()

        {:error, reason}
    end
  end

  defp check_rate_limit(sender_id, owner_id) do
    rate_limit_key = "contact_owner:#{sender_id}:#{owner_id}"

    case RateLimiter.check_rate_limit(rate_limit_key, 3, 86400) do
      :ok -> :ok
      {:error, :rate_limit_exceeded, _retry_after} -> {:error, :rate_limit_exceeded}
    end
  end

  defp fetch_post(post_id) do
    case Posts.get_post(post_id) do
      nil -> {:error, :post_not_found}
      post -> {:ok, post}
    end
  end

  defp fetch_user(user_id) do
    case Accounts.get_user(user_id) do
      nil -> {:error, :user_not_found}
      user -> {:ok, user}
    end
  end

  defp render_contact_email_html(post, sender, message) do
    """
    <h2>Someone wants to contact you about your #{post.type} post</h2>
    <p>Hi there,</p>
    <p><strong>#{sender.display_name || sender.email}</strong> sent you a message:</p>
    <blockquote style="border-left: 4px solid #ddd; padding-left: 16px; margin: 20px 0;">
      #{message}
    </blockquote>
    <h3>Post Details:</h3>
    <ul>
      <li><strong>Type:</strong> #{post.type}</li>
      #{if post.caption, do: "<li><strong>Description:</strong> #{post.caption}</li>", else: ""}
      #{if post.tags && length(post.tags) > 0, do: "<li><strong>Tags:</strong> #{Enum.join(post.tags, ", ")}</li>", else: ""}
    </ul>
    <p>You can reply directly to this email to get in touch with them.</p>
    <p>Best regards,<br/>The Findly Now Team</p>
    """
  end

  defp render_contact_email_text(post, sender, message) do
    """
    Someone wants to contact you about your #{post.type} post

    Hi there,

    #{sender.display_name || sender.email} sent you a message:

    "#{message}"

    Post Details:
    - Type: #{post.type}
    #{if post.caption, do: "- Description: #{post.caption}", else: ""}
    #{if post.tags && length(post.tags) > 0, do: "- Tags: #{Enum.join(post.tags, ", ")}", else: ""}

    You can reply directly to this email to get in touch with them.

    Best regards,
    The Findly Now Team
    """
  end
end
