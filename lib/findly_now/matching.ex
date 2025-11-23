defmodule FindlyNow.Matching do
  @moduledoc """
  Matching context facade - Public API (DDD compliant).

  This module serves as the bounded context entry point.
  ALL operations delegate to the Application layer - NO direct Repo access!

  Generates and manages match candidates between LOST/FOUND posts.
  """

  alias FindlyNow.Application.Matching.Commands
  alias FindlyNow.Application.Matching.Queries
  alias FindlyNow.Domain.Matching.Match

  # ============================================================================
  # Public API - Queries
  # ============================================================================

  @doc "Gets a single match by ID"
  @spec get_match(String.t()) :: Match.t() | nil
  def get_match(id), do: Queries.GetMatch.execute(id)

  @doc "Gets all match candidates for a post"
  @spec get_matches_for_post(String.t()) :: [Match.t()]
  def get_matches_for_post(post_id), do: Queries.ListByPost.execute(post_id)

  @doc "Alias for get_matches_for_post/1"
  @spec get_post_matches(String.t()) :: [Match.t()]
  def get_post_matches(post_id), do: get_matches_for_post(post_id)

  @doc "Gets all matches for a user's posts"
  @spec get_user_matches(String.t()) :: [Match.t()]
  def get_user_matches(user_id) do
    # Get all posts by the user, then get matches for each post
    user_posts = FindlyNow.Posts.list_user_posts(user_id)

    user_posts
    |> Enum.flat_map(fn post -> get_post_matches(post.id) end)
    |> Enum.uniq_by(& &1.id)
  end

  # ============================================================================
  # Public API - Commands
  # ============================================================================

  @doc "Creates a new match"
  @spec create_match(map()) :: {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def create_match(attrs) do
    Commands.CreateMatch.execute(attrs)
  end

  @doc "Confirms a match and triggers email to FOUND owner"
  @spec confirm_match(String.t() | integer(), String.t() | nil) ::
          {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def confirm_match(match_id, user_id) do
    Commands.ConfirmMatch.execute(match_id, user_id)
  end

  @doc "Confirms a match (convenience without user_id)"
  @spec confirm_match(String.t() | integer()) :: {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def confirm_match(match_id) when is_integer(match_id) or is_binary(match_id) do
    confirm_match(match_id, nil)
  end

  @doc "Rejects a match"
  @spec reject_match(String.t() | integer(), String.t() | nil) ::
          {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def reject_match(match_id, user_id) do
    Commands.RejectMatch.execute(match_id, user_id)
  end

  @doc "Rejects a match (convenience without user_id)"
  @spec reject_match(String.t() | integer()) :: {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def reject_match(match_id) when is_integer(match_id) or is_binary(match_id) do
    reject_match(match_id, nil)
  end

  # ============================================================================
  # Background Jobs (triggers Oban workers)
  # ============================================================================

  @doc "Triggers AI-powered match candidate generation"
  @spec generate_candidates(String.t()) :: {:ok, Oban.Job.t()} | {:error, Ecto.Changeset.t()}
  def generate_candidates(post_id) do
    %{post_id: post_id}
    |> FindlyNow.Application.Matching.Workers.GenerateCandidatesWorker.new()
    |> Oban.insert()
  end
end
