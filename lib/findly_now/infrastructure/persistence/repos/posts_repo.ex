defmodule FindlyNow.Infrastructure.Persistence.Repos.PostsRepo do
  @moduledoc """
  Repository for Posts bounded context - Infrastructure layer.

  Handles all database operations for Post entities including geospatial queries.
  """
  import Ecto.Query
  alias FindlyNow.Repo
  alias FindlyNow.Domain.Posts.Post

  @doc "Get post by ID"
  @spec get(binary()) :: Post.t() | nil
  def get(id) do
    Repo.get(Post, id)
  end

  @doc "Insert new post"
  @spec insert(Ecto.Changeset.t()) :: {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def insert(changeset) do
    Repo.insert(changeset)
  end

  @doc "Update post"
  @spec update(Ecto.Changeset.t()) :: {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def update(changeset) do
    Repo.update(changeset)
  end

  @doc "Delete post"
  @spec delete(Post.t()) :: {:ok, Post.t()} | {:error, Ecto.Changeset.t()}
  def delete(%Post{} = post) do
    Repo.delete(post)
  end

  @doc "Search posts with filters"
  @spec search(map()) :: [Post.t()]
  def search(filters) do
    Post
    |> apply_filters(filters)
    |> Repo.all()
  end

  @doc "Count posts with filters"
  @spec count(map()) :: non_neg_integer()
  def count(filters) do
    Post
    |> apply_filters(filters)
    |> select([p], count(p.id))
    |> Repo.one()
  end

  defp apply_filters(query, filters) do
    query
    |> filter_by_type(Map.get(filters, "type"))
    |> filter_by_text(Map.get(filters, "q"))
    |> filter_by_location(
      Map.get(filters, "lat"),
      Map.get(filters, "lng"),
      Map.get(filters, "radius", 20)
    )
    |> filter_by_org(Map.get(filters, "org_id"))
    |> filter_by_since(Map.get(filters, "since"))
    |> filter_by_status(Map.get(filters, "status"))
    |> apply_limit(Map.get(filters, "limit", 20))
    |> apply_offset(Map.get(filters, "offset", 0))
  end

  defp filter_by_type(query, nil), do: query
  defp filter_by_type(query, type), do: where(query, [p], p.type == ^type)

  defp filter_by_text(query, nil), do: query

  defp filter_by_text(query, text) do
    # SQL LIKE pattern with wildcards for case-insensitive partial match
    pattern = "%#{text}%"

    where(
      query,
      [p],
      # ilike: case-insensitive LIKE for caption search
      # fragment("? && ARRAY[?]::text[]", ...): PostgreSQL array overlap operator
      # Returns true if tags array contains the search text
      ilike(p.caption, ^pattern) or fragment("? && ARRAY[?]::text[]", p.tags, ^text)
    )
  end

  defp filter_by_location(query, nil, _, _), do: query
  defp filter_by_location(query, _, nil, _), do: query

  defp filter_by_location(query, lat, lng, radius_km) do
    # Create Geo.Point with {lng, lat} order (PostGIS requirement)
    point = %Geo.Point{coordinates: {lng, lat}, srid: 4326}
    # ST_DWithin uses meters when geography type is specified
    radius_meters = radius_km * 1000

    query
    # First filter: exclude posts without location (avoid NULL comparison errors)
    |> where([p], not is_nil(p.location))
    # PostGIS ST_DWithin: Returns true if geometries are within specified distance
    # `?::geography` casts to geography type for accurate sphere-based distance calculation
    # `^point` and `^radius_meters` are interpolated values (^ prevents SQL injection)
    |> where([p], fragment("ST_DWithin(?, ?::geography, ?)", p.location, ^point, ^radius_meters))
  end

  defp filter_by_org(query, nil), do: query
  defp filter_by_org(query, org_id), do: where(query, [p], p.org_id == ^org_id)

  defp filter_by_since(query, nil), do: query

  defp filter_by_since(query, since) do
    # Parse ISO8601 datetime string with error handling
    # Invalid datetimes are ignored (query returned unchanged) rather than crashing
    case DateTime.from_iso8601(since) do
      {:ok, datetime, _offset} ->
        # Valid datetime - apply filter
        where(query, [p], p.inserted_at >= ^datetime)

      {:error, _reason} ->
        # Invalid datetime format - return query unchanged
        # Alternative: could log warning or raise error depending on requirements
        query
    end
  end

  defp filter_by_status(query, nil), do: query
  defp filter_by_status(query, status), do: where(query, [p], p.status == ^status)

  defp apply_limit(query, limit) when limit > 100, do: query |> limit(^100)
  defp apply_limit(query, limit), do: query |> limit(^limit)

  defp apply_offset(query, offset), do: query |> offset(^offset)
end
