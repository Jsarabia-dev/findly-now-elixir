defmodule FindlyNow.Posts do
  @moduledoc """
  Posts context facade - Public API (DDD compliant).

  This module serves as the bounded context entry point.
  ALL operations delegate to the Application layer - NO direct Repo access!

  Manages LOST and FOUND posts with location, status lifecycle, and search.
  """

  alias FindlyNow.Application.Posts.Commands
  alias FindlyNow.Application.Posts.Queries
  alias FindlyNow.Domain.Posts.Post

  # ============================================================================
  # Public API - Queries
  # ============================================================================

  @doc "Gets a single post by ID"
  @spec get_post(String.t()) :: Post.t() | nil
  def get_post(id), do: Queries.GetPost.execute(id)

  @doc "Searches posts with filters"
  @spec search_posts(map()) :: [Post.t()]
  def search_posts(filters), do: Queries.SearchPosts.execute(filters)

  @doc "Counts posts matching filters"
  @spec count_posts(map()) :: non_neg_integer()
  def count_posts(filters), do: Queries.SearchPosts.count(filters)

  @doc "Lists posts for a user"
  @spec list_user_posts(String.t(), map()) :: [Post.t()]
  def list_user_posts(user_id, filters \\ %{}) do
    filters
    |> Map.put("user_id", user_id)
    |> search_posts()
  end

  @doc "Lists posts for an organization"
  @spec list_org_posts(String.t(), map()) :: [Post.t()]
  def list_org_posts(org_id, filters \\ %{}) do
    filters
    |> Map.put("org_id", org_id)
    |> search_posts()
  end

  @doc "Counts posts for an organization"
  @spec count_org_posts(String.t(), map()) :: non_neg_integer()
  def count_org_posts(org_id, filters \\ %{}) do
    filters
    |> Map.put("org_id", org_id)
    |> count_posts()
  end

  # ============================================================================
  # Public API - Commands
  # ============================================================================

  @doc "Creates a new post"
  @spec create_post(map()) :: {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def create_post(attrs), do: Commands.CreatePost.execute(attrs)

  @doc "Creates a new post with user_id (convenience function)"
  @spec create_post(String.t() | integer(), map()) ::
          {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def create_post(user_id, attrs) when is_integer(user_id) or is_binary(user_id) do
    attrs
    |> Map.put(:user_id, user_id)
    |> create_post()
  end

  @doc "Updates a post"
  @spec update_post(Post.t() | map(), map()) ::
          {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def update_post(%Post{} = post, attrs), do: Commands.UpdatePost.execute(post, attrs)

  # Handle map-based post (from queries)
  def update_post(%{} = post_map, attrs) when is_map(post_map) do
    Commands.UpdatePost.execute(post_map, attrs)
  end

  @doc """
  Deletes a post.

  Accepts either a Post struct or a post ID.
  """
  @spec delete_post(Post.t() | String.t() | integer()) ::
          {:ok, Post.t()} | {:error, Ecto.Changeset.t() | :not_found}
  def delete_post(%Post{} = post), do: Commands.DeletePost.execute(post)

  def delete_post(id) when is_integer(id) or is_binary(id) do
    case get_post(id) do
      nil -> {:error, :not_found}
      post -> delete_post(post)
    end
  end

  @doc "Marks a post as resolved"
  @spec mark_resolved(String.t()) :: {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def mark_resolved(id), do: Commands.MarkResolved.execute(id)

  @doc "Updates post status"
  @spec update_post_status(String.t(), String.t()) ::
          {:ok, Post.t()} | {:error, Ecto.Changeset.t() | :not_found}
  def update_post_status(id, status) do
    case get_post(id) do
      nil -> {:error, :not_found}
      post -> update_post(post, %{status: status})
    end
  end

  @doc "Contacts a post owner via email"
  @spec contact_owner(String.t(), String.t(), String.t()) ::
          {:ok, :email_queued} | {:error, :post_not_found}
  def contact_owner(post_id, sender_id, message) do
    with %Post{} <- get_post(post_id) do
      FindlyNow.Mailers.send_contact_owner(post_id, sender_id, message)
      {:ok, :email_queued}
    else
      nil -> {:error, :post_not_found}
    end
  end

  # ============================================================================
  # Helpers
  # ============================================================================

  @doc "Returns a changeset for tracking post changes"
  @spec change_post(Post.t(), map()) :: Ecto.Changeset.t()
  def change_post(%Post{} = post, attrs \\ %{}) do
    Post.changeset(post, attrs)
  end
end
