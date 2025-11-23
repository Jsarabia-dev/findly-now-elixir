defmodule FindlyNow.Application.Matching.Commands.RejectMatch do
  @moduledoc """
  Command: Reject a match.
  """

  alias FindlyNow.Domain.Matching.Match
  alias FindlyNow.Infrastructure.Persistence.Repos.MatchingRepo

  @spec execute(String.t() | integer(), String.t() | nil) ::
          {:ok, Match.t()} | {:error, Ecto.Changeset.t() | :match_not_found}
  def execute(match_id, _user_id) do
    case MatchingRepo.get(match_id) do
      nil -> {:error, :match_not_found}
      match -> Match.changeset(match, %{status: "rejected"}) |> MatchingRepo.update()
    end
  end
end
