defmodule FindlyNow.Application.Matching.Queries.ListByPost do
  @moduledoc """
  Query: List all matches for a post.
  """

  alias FindlyNow.Infrastructure.Persistence.Repos.MatchingRepo
  alias FindlyNow.Domain.Matching.Match

  @spec execute(String.t()) :: [Match.t()]
  def execute(post_id) do
    MatchingRepo.list_by_post(post_id)
  end
end
