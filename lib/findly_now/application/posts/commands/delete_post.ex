defmodule FindlyNow.Application.Posts.Commands.DeletePost do
  @moduledoc "Application command: Delete a post"

  alias FindlyNow.Domain.Posts.Post
  alias FindlyNow.Infrastructure.Persistence.Repos.PostsRepo

  @spec execute(Post.t()) :: {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def execute(%Post{} = post) do
    PostsRepo.delete(post)
  end
end
