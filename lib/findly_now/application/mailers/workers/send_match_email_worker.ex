defmodule FindlyNow.Application.Mailers.Workers.SendMatchEmailWorker do
  @moduledoc """
  Oban worker for sending match confirmation emails - Application layer.

  Sends email to FOUND post owner when someone confirms a match.
  Email Reply-To is set to confirmer's email for direct communication.

  This worker is idempotent - checks OutboundEmail table before sending.

  DDD Compliance:
  - Lives in Mailers bounded context (application layer)
  - Uses MailersRepo for same-context operations
  - Uses Matching, Posts, Accounts context APIs for cross-context operations
  - Never directly accesses schemas from other contexts
  """
  use Oban.Worker, queue: :mailers, max_attempts: 10

  import Swoosh.Email
  alias FindlyNow.{Matching, Posts, Accounts, Mailer}
  alias FindlyNow.Domain.Mailers.OutboundEmail
  alias FindlyNow.Infrastructure.Persistence.Repos.MailersRepo

  require Logger

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, atom()}
  def perform(%Oban.Job{args: %{"match_id" => match_id, "confirmer_id" => confirmer_id}}) do
    # IDEMPOTENCY PATTERN: Check OutboundEmail table before sending
    # Prevents duplicate emails if Oban retries this job after crash/timeout
    # Idempotency check: check if email already sent
    case check_if_already_sent(match_id, "match_confirmed") do
      true ->
        # Email already sent - skip to avoid duplicate (idempotent)
        Logger.info("[SendMatchEmailWorker] Email already sent for match #{match_id}, skipping")
        :ok

      false ->
        send_match_email(match_id, confirmer_id)
    end
  end

  defp send_match_email(match_id, confirmer_id) do
    with {:ok, match} <- fetch_match(match_id),
         {:ok, found_post} <- fetch_post(match.post_id),
         {:ok, confirmer} <- fetch_user(confirmer_id),
         {:ok, owner} <- fetch_user(found_post.user_id) do
      Logger.info("[SendMatchEmailWorker] Sending match email for match #{match_id}")

      # Compose email
      email =
        new()
        |> to({owner.display_name || owner.email, owner.email})
        |> from({"Findly Now", "noreply@findlynow.com"})
        |> reply_to({confirmer.display_name || confirmer.email, confirmer.email})
        |> subject("Someone found a match for your FOUND item!")
        |> html_body(render_match_email_html(found_post, confirmer))
        |> text_body(render_match_email_text(found_post, confirmer))

      # Send email via Swoosh
      case Mailer.deliver(email) do
        {:ok, _metadata} ->
          Logger.info(
            "[SendMatchEmailWorker] Email sent to #{owner.email} (Reply-To: #{confirmer.email})"
          )

          # Record in OutboundEmail table via repository
          %OutboundEmail{}
          |> OutboundEmail.changeset(%{
            to: owner.email,
            reply_to: confirmer.email,
            template: "match_confirmed",
            status: "sent",
            sent_at: DateTime.utc_now(),
            metadata: %{
              "match_id" => match_id,
              "post_id" => found_post.id,
              "confirmer_id" => confirmer_id
            }
          })
          |> MailersRepo.insert()

          :ok

        {:error, reason} ->
          Logger.error("[SendMatchEmailWorker] Email delivery failed: #{inspect(reason)}")

          # Record failed email
          %OutboundEmail{}
          |> OutboundEmail.changeset(%{
            to: owner.email,
            reply_to: confirmer.email,
            template: "match_confirmed",
            status: "failed",
            sent_at: nil,
            metadata: %{
              "match_id" => match_id,
              "post_id" => found_post.id,
              "confirmer_id" => confirmer_id,
              "error" => inspect(reason)
            }
          })
          |> MailersRepo.insert()

          {:error, reason}
      end
    else
      {:error, reason} ->
        Logger.error("[SendMatchEmailWorker] Failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  defp check_if_already_sent(match_id, template) do
    MailersRepo.exists_by_template_and_metadata?(template, "match_id", match_id)
  end

  defp fetch_match(match_id) do
    case Matching.get_match(match_id) do
      nil -> {:error, :match_not_found}
      match -> {:ok, match}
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

  defp render_match_email_html(post, confirmer) do
    """
    <h2>Great news! Someone confirmed a match for your FOUND item</h2>
    <p>Hi there,</p>
    <p><strong>#{confirmer.display_name || confirmer.email}</strong> believes your FOUND post matches their lost item.</p>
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

  defp render_match_email_text(post, confirmer) do
    """
    Great news! Someone confirmed a match for your FOUND item

    Hi there,

    #{confirmer.display_name || confirmer.email} believes your FOUND post matches their lost item.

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
