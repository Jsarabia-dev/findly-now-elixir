defmodule FindlyNow.Application.Matching.Queries.GetMatch do
  @moduledoc """
  Query: Get match by ID.
  """

  alias FindlyNow.Infrastructure.Persistence.Repos.MatchingRepo
  alias FindlyNow.Domain.Matching.Match

  @spec execute(String.t()) :: Match.t() | nil
  def execute(id) do
    MatchingRepo.get(id)
  end
end
