defmodule FindlyNow.Application.Matching.Commands.ConfirmMatch do
  @moduledoc """
  Command: Confirm a match and trigger email to FOUND owner.
  """

  alias FindlyNow.Domain.Matching.Match
  alias FindlyNow.Infrastructure.Persistence.Repos.MatchingRepo

  @spec execute(String.t() | integer(), String.t() | nil) ::
          {:ok, Match.t()} | {:error, Ecto.Changeset.t() | :match_not_found}
  def execute(match_id, user_id) do
    case MatchingRepo.get(match_id) do
      nil ->
        {:error, :match_not_found}

      match ->
        match
        |> Match.changeset(%{status: "confirmed", confirmed_by_user_id: user_id})
        |> MatchingRepo.update()
        |> case do
          {:ok, updated_match} ->
            # Trigger email to FOUND owner
            FindlyNow.Mailers.send_match_confirmed(match_id, user_id)
            {:ok, updated_match}

          error ->
            error
        end
    end
  end
end
