defmodule FindlyNow.Application.Posts.Commands.CreatePost do
  @moduledoc """
  Application command: Create a new post.

  Uses PostsRepo for persistence.
  """
  require Logger

  alias FindlyNow.Domain.Posts.Post
  alias FindlyNow.Infrastructure.Persistence.Repos.PostsRepo

  @spec execute(map()) :: {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def execute(attrs) do
    Logger.info("[CreatePost] Executing command",
      attrs: Map.drop(attrs, [:location]),
      has_location: Map.has_key?(attrs, :location),
      user_id: Map.get(attrs, :user_id)
    )

    changeset = %Post{} |> Post.changeset(attrs)

    Logger.debug("[CreatePost] Changeset created",
      valid: changeset.valid?,
      errors: changeset.errors,
      changes: Map.keys(changeset.changes)
    )

    case PostsRepo.insert(changeset) do
      {:ok, post} = result ->
        Logger.info("[CreatePost] Post created successfully",
          post_id: post.id,
          type: post.type,
          user_id: post.user_id,
          status: post.status
        )

        result

      {:error, changeset} = error ->
        Logger.error("[CreatePost] Post creation failed",
          errors: inspect(changeset.errors),
          valid: changeset.valid?,
          user_id: Map.get(attrs, :user_id)
        )

        error
    end
  end
end
