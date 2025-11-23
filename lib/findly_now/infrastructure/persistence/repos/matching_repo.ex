defmodule FindlyNow.Infrastructure.Persistence.Repos.MatchingRepo do
  @moduledoc """
  Repository for Matching bounded context - Infrastructure layer.

  Handles all database operations for Match entities.
  """
  import Ecto.Query
  alias FindlyNow.Repo
  alias FindlyNow.Domain.Matching.Match

  @doc "Get match by ID"
  @spec get(binary()) :: Match.t() | nil
  def get(id) do
    Repo.get(Match, id)
  end

  @doc "Get all matches for a post"
  @spec list_by_post(binary()) :: [Match.t()]
  def list_by_post(post_id) do
    Match
    |> where([m], m.post_id == ^post_id)
    |> order_by([m], desc: m.score)
    |> Repo.all()
  end

  @doc "Insert new match"
  @spec insert(Ecto.Changeset.t()) :: {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def insert(changeset) do
    Repo.insert(changeset)
  end

  @doc "Update match"
  @spec update(Ecto.Changeset.t()) :: {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def update(changeset) do
    Repo.update(changeset)
  end

  @doc "Delete match"
  @spec delete(Match.t()) :: {:ok, Match.t()} | {:error, Ecto.Changeset.t()}
  def delete(%Match{} = match) do
    Repo.delete(match)
  end

  @doc "Check if matches exist for post within time window"
  @spec exists_recent?(binary(), DateTime.t()) :: boolean()
  def exists_recent?(post_id, since_datetime) do
    Match
    |> where([m], m.post_id == ^post_id)
    |> where([m], m.inserted_at > ^since_datetime)
    |> Repo.exists?()
  end
end
