defmodule FindlyNow.Application.Posts.Queries.SearchPosts do
  @moduledoc """
  Application query: Search posts with filters.

  Supports type, text, location, org, and time filters.
  """
  alias FindlyNow.Infrastructure.Persistence.Repos.PostsRepo
  alias FindlyNow.Domain.Posts.Post

  @spec execute(map()) :: [Post.t()]
  def execute(filters) do
    PostsRepo.search(filters)
  end

  @spec count(map()) :: non_neg_integer()
  def count(filters) do
    PostsRepo.count(filters)
  end
end
