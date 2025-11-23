defmodule FindlyNow.Application.Posts.Queries.GetPost do
  @moduledoc "Application query: Get a post by ID"

  alias FindlyNow.Infrastructure.Persistence.Repos.PostsRepo
  alias FindlyNow.Domain.Posts.Post

  @spec execute(String.t()) :: Post.t() | nil
  def execute(id) do
    PostsRepo.get(id)
  end
end
