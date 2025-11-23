defmodule FindlyNow.Infrastructure.Persistence.Repos.MediaRepo do
  @moduledoc """
  Repository for Media bounded context - Infrastructure layer.

  Handles all database operations for MediaAsset entities.
  """
  import Ecto.Query
  alias FindlyNow.Repo
  alias FindlyNow.Domain.Media.MediaAsset

  @doc "Get media asset by ID"
  @spec get(binary()) :: MediaAsset.t() | nil
  def get(id) do
    Repo.get(MediaAsset, id)
  end

  @doc "Get all media assets for a post"
  @spec list_by_post(binary()) :: [MediaAsset.t()]
  def list_by_post(post_id) do
    MediaAsset
    |> where(post_id: ^post_id)
    |> order_by(:order_index)
    |> Repo.all()
  end

  @doc "Insert new media asset"
  @spec insert(Ecto.Changeset.t()) :: {:ok, MediaAsset.t()} | {:error, Ecto.Changeset.t()}
  def insert(changeset) do
    Repo.insert(changeset)
  end

  @doc "Update media asset"
  @spec update(Ecto.Changeset.t()) :: {:ok, MediaAsset.t()} | {:error, Ecto.Changeset.t()}
  def update(changeset) do
    Repo.update(changeset)
  end

  @doc "Delete media asset"
  @spec delete(MediaAsset.t()) :: {:ok, MediaAsset.t()} | {:error, Ecto.Changeset.t()}
  def delete(%MediaAsset{} = asset) do
    Repo.delete(asset)
  end

  @doc "Count media by post and kind"
  @spec count_by_post_and_kind(binary(), String.t()) :: non_neg_integer()
  def count_by_post_and_kind(post_id, kind) do
    MediaAsset
    |> where([m], m.post_id == ^post_id and m.kind == ^kind)
    |> select([m], count(m.id))
    |> Repo.one()
  end

  @doc "Count total media for a post"
  @spec count_by_post(binary()) :: non_neg_integer()
  def count_by_post(post_id) do
    MediaAsset
    |> where([m], m.post_id == ^post_id)
    |> select([m], count(m.id))
    |> Repo.one()
  end

  @doc """
  Get all media counts for a post in a single query (optimized).

  Returns a map with:
  - photo_count: number of photos
  - video_count: number of videos
  - total_count: total media assets
  """
  @spec get_media_counts(binary()) :: map()
  def get_media_counts(post_id) do
    result =
      MediaAsset
      |> where([m], m.post_id == ^post_id)
      |> select([m], %{
        photo_count: fragment("COUNT(*) FILTER (WHERE kind = 'photo')"),
        video_count: fragment("COUNT(*) FILTER (WHERE kind = 'video')"),
        total_count: count(m.id)
      })
      |> Repo.one()

    result || %{photo_count: 0, video_count: 0, total_count: 0}
  end

  @doc """
  Get media assets for multiple posts in a single query (batch fetch to avoid N+1).

  Returns a map where keys are post_ids and values are lists of MediaAsset structs
  ordered by order_index.

  ## Examples

      iex> get_for_posts([post_id1, post_id2])
      %{
        post_id1 => [%MediaAsset{order_index: 0}, %MediaAsset{order_index: 1}],
        post_id2 => [%MediaAsset{order_index: 0}]
      }
  """
  @spec get_for_posts([binary()]) :: %{binary() => [MediaAsset.t()]}
  def get_for_posts(post_ids) when is_list(post_ids) do
    # Fetch all media assets for the given post_ids in a single query
    MediaAsset
    |> where([m], m.post_id in ^post_ids)
    |> order_by([m], [asc: m.post_id, asc: m.order_index])
    |> Repo.all()
    # Group by post_id for easy lookup
    |> Enum.group_by(& &1.post_id)
  end
end
