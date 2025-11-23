defmodule FindlyNow.Domain.Posts.Post do
  @moduledoc """
  Post entity (Aggregate Root) - Domain layer.

  Represents a LOST or FOUND post with location, status lifecycle, and media attachments.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "posts" do
    field :type, :string
    field :status, :string, default: "active"
    field :title, :string
    field :caption, :string
    field :tags, {:array, :string}, default: []
    field :location, Geo.PostGIS.Geometry
    field :metadata, :map, default: %{}

    # Foreign keys only - no has_many associations to respect DDD boundaries
    field :user_id, :binary_id
    field :org_id, :binary_id

    timestamps()
  end

  @doc false
  def changeset(post, attrs) do
    require Logger

    Logger.debug("[Post.changeset] RAW ATTRS",
      type: Map.get(attrs, :type),
      location: inspect(Map.get(attrs, :location)),
      location_type: Map.get(attrs, :location) |> type_of()
    )

    changeset =
      post
      |> cast(attrs, [
        :type,
        :status,
        :title,
        :caption,
        :tags,
        # :location - handled manually in put_location/1 to avoid cast errors
        :user_id,
        :org_id,
        :metadata
      ])

    Logger.debug("[Post.changeset] AFTER CAST",
      location_change: inspect(get_change(changeset, :location)),
      changes: Map.keys(changeset.changes)
    )

    changeset
    |> put_location(attrs)
    |> tap(fn cs ->
      Logger.debug("[Post.changeset] AFTER put_location",
        location_change: inspect(get_change(cs, :location)),
        location_field: inspect(get_field(cs, :location))
      )
    end)
    |> validate_required([:type, :title, :user_id])
    |> validate_inclusion(:type, ["LOST", "FOUND"])
    |> validate_inclusion(:status, ["active", "resolved"])
    |> validate_length(:title, min: 1, max: 50)
    |> validate_length(:caption, max: 150)
    |> validate_tags()
    |> validate_location_for_found()
    |> tap(fn cs ->
      Logger.debug("[Post.changeset] FINAL CHANGESET",
        valid: cs.valid?,
        errors: inspect(cs.errors),
        location: inspect(get_field(cs, :location))
      )
    end)
  end

  defp type_of(value) when is_map(value), do: "map"
  defp type_of(value) when is_binary(value), do: "string"
  defp type_of(value) when is_number(value), do: "number"
  defp type_of(nil), do: "nil"
  defp type_of(%Geo.Point{}), do: "Geo.Point"
  defp type_of(_), do: "other"

  defp put_location(changeset, attrs) do
    require Logger
    # Extract location from attrs instead of changeset (not cast to avoid errors)
    location_value = Map.get(attrs, :location) || Map.get(attrs, "location")

    Logger.debug("[put_location] ENTRY",
      location_value: inspect(location_value),
      location_type: type_of(location_value)
    )

    result =
      case location_value do
        # No location provided - leave as nil
        nil ->
          Logger.debug("[put_location] No location in attrs, leaving as nil")
          changeset

        # Already a Geo.Point - use it directly
        %Geo.Point{} = point ->
          Logger.debug("[put_location] Already Geo.Point", coords: inspect(point.coordinates))
          put_change(changeset, :location, point)

        # Map with lat/lng - try to extract and validate
        location when is_map(location) ->
          Logger.debug("[put_location] Processing map", map_keys: Map.keys(location))

          # `with` chain: executes each line sequentially, stops at first error
          with {:ok, lat} <- extract_coordinate(location, [:lat, "lat"]),
               {:ok, lng} <- extract_coordinate(location, [:lng, "lng"]),
               :ok <- validate_coordinate_ranges(lat, lng) do
            # ⚠️ CRITICAL: PostGIS stores coordinates as {longitude, latitude} NOT {lat, lng}!
            # This {lng, lat} order is required for ST_DWithin and other PostGIS functions to work
            point = %Geo.Point{
              coordinates: {lng, lat},
              # SRID 4326 = WGS 84 coordinate system (standard GPS coordinates)
              srid: 4326
            }

            Logger.debug("[put_location] Created Geo.Point", lat: lat, lng: lng)
            put_change(changeset, :location, point)
          else
            error ->
              # Invalid or incomplete location data - leave as nil (don't set change)
              Logger.warning("[put_location] Invalid location data, leaving as nil",
                error: inspect(error),
                location: inspect(location)
              )

              changeset
          end

        # Any other invalid format - leave as nil
        other ->
          Logger.warning("[put_location] Unexpected location format, leaving as nil",
            value: inspect(other)
          )

          changeset
      end

    Logger.debug("[put_location] EXIT",
      final_location: inspect(get_change(result, :location))
    )

    result
  end

  # Helper to extract coordinate from map with multiple possible keys
  defp extract_coordinate(map, keys) do
    # `Enum.find_value/2` iterates until it finds a truthy (non-nil/false) value, then stops
    keys
    |> Enum.find_value(fn key ->
      case Map.get(map, key) do
        nil -> nil
        "" -> nil
        # Guard clause: `when is_number(value)` checks type before pattern match succeeds
        value when is_number(value) -> {:ok, value}
        value when is_binary(value) -> parse_float(value)
        _ -> nil
      end
    end)
    # Pipe result to `case` to normalize nil to {:error, :invalid}
    |> case do
      {:ok, num} -> {:ok, num}
      _ -> {:error, :invalid}
    end
  end

  # Parse string to float with validation
  defp parse_float(str) when is_binary(str) do
    case Float.parse(str) do
      # {num, remainder} - only valid if remainder is empty string (e.g. "123.45" not "123.45abc")
      {num, ""} -> {:ok, num}
      _ -> {:error, :invalid}
    end
  end

  # Validate coordinate ranges (function clause with guard constraints)
  # This clause only matches when ALL guard conditions are true (lat/lng numbers + valid ranges)
  defp validate_coordinate_ranges(lat, lng)
       when is_number(lat) and is_number(lng) and lat >= -90 and lat <= 90 and lng >= -180 and
              lng <= 180 do
    :ok
  end

  # Fallback clause: matches anything that doesn't satisfy the guards above
  defp validate_coordinate_ranges(_, _), do: {:error, :out_of_range}

  defp validate_tags(changeset) do
    tags = get_change(changeset, :tags) || get_field(changeset, :tags) || []

    cond do
      length(tags) > 10 ->
        add_error(changeset, :tags, "maximum 10 tags allowed")

      Enum.any?(tags, fn tag -> String.length(tag) > 30 end) ->
        add_error(changeset, :tags, "each tag must be 30 characters or less")

      true ->
        changeset
    end
  end

  defp validate_location_for_found(changeset) do
    require Logger
    type = get_field(changeset, :type)
    location = get_field(changeset, :location)

    Logger.debug("[validate_location_for_found]",
      type: type,
      location: inspect(location),
      location_nil: is_nil(location),
      will_add_error: type == "FOUND" and is_nil(location)
    )

    if type == "FOUND" and is_nil(location) do
      Logger.warning("[validate_location_for_found] Adding error: FOUND post without location")
      add_error(changeset, :location, "is required for FOUND posts")
    else
      Logger.debug("[validate_location_for_found] Validation passed")
      changeset
    end
  end
end
