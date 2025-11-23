defmodule FindlyNow.Application.Matching.Commands.CreateMatch do
  @moduledoc """
  Command: Create a new match.
  """

  alias FindlyNow.Domain.Matching.Match
  alias FindlyNow.Infrastructure.Persistence.Repos.MatchingRepo

  @spec execute(map()) :: {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def execute(attrs) do
    %Match{}
    |> Match.changeset(attrs)
    |> MatchingRepo.insert()
  end
end
