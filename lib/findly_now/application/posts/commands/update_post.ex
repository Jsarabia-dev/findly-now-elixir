defmodule FindlyNow.Application.Posts.Commands.UpdatePost do
  @moduledoc "Application command: Update a post"

  alias FindlyNow.Domain.Posts.Post
  alias FindlyNow.Infrastructure.Persistence.Repos.PostsRepo

  @spec execute(Post.t() | map(), map()) :: {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def execute(%Post{} = post, attrs) do
    post
    |> Post.changeset(attrs)
    |> PostsRepo.update()
  end

  # Alias for map-based post (from queries)
  def execute(%{} = post_map, attrs) when is_map(post_map) do
    # Convert map to struct if needed
    post = struct(Post, post_map)
    execute(post, attrs)
  end
end
