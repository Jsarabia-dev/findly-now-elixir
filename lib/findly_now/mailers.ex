defmodule FindlyNow.Mailers do
  @moduledoc """
  Mailers context facade - Public API (DDD compliant).

  This module serves as the bounded context entry point.
  ALL operations delegate to the Application layer - NO direct Repo access!

  Handles email composition, delivery, and tracking.
  """

  alias FindlyNow.Application.Mailers.Commands

  # ============================================================================
  # Public API - Commands
  # ============================================================================

  @doc "Tracks an outbound email"
  @spec track_email(map()) :: {:ok, map()} | {:error, Ecto.Changeset.t()}
  def track_email(attrs) do
    Commands.TrackEmail.execute(attrs)
  end

  # ============================================================================
  # Background Jobs (triggers Oban workers)
  # ============================================================================

  @doc "Triggers match confirmation email"
  @spec send_match_confirmed(String.t(), String.t()) ::
          {:ok, Oban.Job.t()} | {:error, Ecto.Changeset.t()}
  def send_match_confirmed(match_id, confirmer_id) do
    %{match_id: match_id, confirmer_id: confirmer_id}
    |> FindlyNow.Application.Mailers.Workers.SendMatchEmailWorker.new()
    |> Oban.insert()
  end

  @doc "Triggers contact owner email"
  @spec send_contact_owner(String.t(), String.t(), String.t()) ::
          {:ok, Oban.Job.t()} | {:error, Ecto.Changeset.t()}
  def send_contact_owner(post_id, sender_id, message) do
    %{post_id: post_id, sender_id: sender_id, message: message}
    |> FindlyNow.Application.Mailers.Workers.ContactOwnerWorker.new()
    |> Oban.insert()
  end

  @doc "Triggers organization invite email"
  @spec send_org_invite(String.t()) :: {:ok, Oban.Job.t()} | {:error, Ecto.Changeset.t()}
  def send_org_invite(invite_id) do
    %{invite_id: invite_id}
    |> FindlyNow.Application.Mailers.Workers.SendOrgInviteWorker.new()
    |> Oban.insert()
  end
end
