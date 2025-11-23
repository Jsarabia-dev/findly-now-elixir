defmodule FindlyNow.Application.Media.Commands.CreateMediaAsset do
  @moduledoc """
  Application command: Create a media asset with validation.

  Enforces media limits before creation.
  """
  require Logger

  alias FindlyNow.Domain.Media.MediaAsset
  alias FindlyNow.Infrastructure.Persistence.Repos.MediaRepo

  @max_photos 7
  @max_videos 3
  @max_total_media 10

  @spec execute(map()) ::
          {:ok, MediaAsset.t()}
          | {:error, Ecto.Changeset.t()}
          | {:error, atom(), String.t()}
  def execute(attrs) do
    post_id = Map.get(attrs, :post_id) || Map.get(attrs, "post_id")
    kind = Map.get(attrs, :kind) || Map.get(attrs, "kind")

    Logger.info("[CreateMediaAsset] Executing command",
      post_id: post_id,
      kind: kind,
      attrs: Map.drop(attrs, [:file_binary])
    )

    case validate_media_limits(post_id, kind) do
      :ok ->
        Logger.info("[CreateMediaAsset] Validation passed, creating asset",
          post_id: post_id,
          kind: kind
        )

        case %MediaAsset{}
             |> MediaAsset.changeset(attrs)
             |> MediaRepo.insert() do
          {:ok, media_asset} = result ->
            Logger.info("[CreateMediaAsset] MediaAsset created successfully",
              post_id: post_id,
              media_asset_id: media_asset.id,
              kind: media_asset.kind,
              storage_path: media_asset.storage_path
            )

            result

          {:error, changeset} = error ->
            Logger.error("[CreateMediaAsset] Failed to create MediaAsset",
              post_id: post_id,
              kind: kind,
              errors: inspect(changeset.errors),
              valid: changeset.valid?
            )

            error
        end

      error ->
        Logger.warning("[CreateMediaAsset] Validation failed",
          post_id: post_id,
          kind: kind,
          error: inspect(error)
        )

        error
    end
  end

  defp validate_media_limits(post_id, kind) do
    # Optimized: Get all counts in a single query instead of 3 separate queries
    %{photo_count: photo_count, video_count: video_count, total_count: total_count} =
      MediaRepo.get_media_counts(post_id)

    Logger.debug("[CreateMediaAsset] Checking media limits",
      post_id: post_id,
      kind: kind,
      photo_count: photo_count,
      video_count: video_count,
      total_count: total_count,
      max_photos: @max_photos,
      max_videos: @max_videos,
      max_total: @max_total_media
    )

    cond do
      total_count >= @max_total_media ->
        Logger.warning("[CreateMediaAsset] Total media limit exceeded",
          post_id: post_id,
          total_count: total_count,
          max_total: @max_total_media
        )

        {:error, :media_limit_exceeded, "Maximum #{@max_total_media} media files per post"}

      kind == "photo" and photo_count >= @max_photos ->
        Logger.warning("[CreateMediaAsset] Photo limit exceeded",
          post_id: post_id,
          photo_count: photo_count,
          max_photos: @max_photos
        )

        {:error, :photo_limit_exceeded, "Maximum #{@max_photos} photos per post"}

      kind == "video" and video_count >= @max_videos ->
        Logger.warning("[CreateMediaAsset] Video limit exceeded",
          post_id: post_id,
          video_count: video_count,
          max_videos: @max_videos
        )

        {:error, :video_limit_exceeded, "Maximum #{@max_videos} videos per post"}

      true ->
        :ok
    end
  end
end
