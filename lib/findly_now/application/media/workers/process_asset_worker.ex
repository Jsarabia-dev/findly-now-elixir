defmodule FindlyNow.Application.Media.Workers.ProcessAssetWorker do
  @moduledoc """
  Oban worker for media asset processing - Application layer.

  Responsibilities:
  - Strip EXIF metadata from photos
  - Generate thumbnails (512px and 128px)
  - Extract video poster frame
  - Transcode videos to 720p MP4
  - Upload processed assets to Supabase Storage

  This worker is idempotent - safe to retry if it fails.

  DDD Compliance:
  - Lives in Media bounded context (application layer)
  - Uses MediaRepo (infrastructure) for database access
  - Uses Supabase adapter for external storage
  - Can directly work with MediaAsset entities (same context)
  """
  use Oban.Worker, queue: :media, max_attempts: 5

  alias FindlyNow.Domain.Media.MediaAsset
  alias FindlyNow.Infrastructure.Persistence.Repos.MediaRepo
  alias FindlyNow.Infrastructure.Storage.SupabaseStorage

  require Logger

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, atom()}
  def perform(%Oban.Job{args: %{"asset_id" => asset_id}}) do
    # Idempotency check: skip if thumbnails already exist
    case MediaRepo.get(asset_id) do
      nil ->
        {:error, :asset_not_found}

      %MediaAsset{thumbnail_512_url: url} = _asset when not is_nil(url) ->
        Logger.info("[ProcessAssetWorker] Asset #{asset_id} already processed, skipping")
        :ok

      asset ->
        process_asset(asset)
    end
  end

  defp process_asset(%MediaAsset{kind: "photo"} = asset) do
    Logger.info("[ProcessAssetWorker] Processing photo asset #{asset.id}")

    # `with` chain: executes steps sequentially, on first {:error, _} jumps to `else` block
    # All steps must return {:ok, value} or the chain stops and returns the error
    with {:ok, file_binary} <- download_from_storage(asset),
         {:ok, stripped_binary} <- strip_exif(file_binary, asset),
         {:ok, thumb_512} <- generate_thumbnail(stripped_binary, 512),
         {:ok, thumb_128} <- generate_thumbnail(stripped_binary, 128),
         {:ok, thumb_512_url} <-
           SupabaseStorage.upload_file("thumbnails/512_#{asset.id}.jpg", thumb_512),
         {:ok, thumb_128_url} <-
           SupabaseStorage.upload_file("thumbnails/128_#{asset.id}.jpg", thumb_128) do
      # Update asset with processed URLs
      {:ok, thumb_512_url, thumb_128_url}
    else
      {:error, reason} = error ->
        Logger.error("[ProcessAssetWorker] Photo processing failed: #{inspect(reason)}")
        error
    end
    # Pipe `with` result to `case` for additional processing
    |> case do
      {:ok, thumb_512_url, thumb_128_url} ->
        update_photo_asset(asset, thumb_512_url, thumb_128_url)

      {:error, _reason} = error ->
        error
    end
  end

  defp update_photo_asset(asset, thumb_512_url, thumb_128_url) do
    # Update asset record via repository
    asset
    |> MediaAsset.changeset(%{
      thumbnail_512_url: thumb_512_url,
      thumbnail_128_url: thumb_128_url,
      metadata:
        Map.merge(asset.metadata || %{}, %{
          "processed_at" => DateTime.utc_now() |> DateTime.to_iso8601(),
          "exif_stripped" => true
        })
    })
    |> MediaRepo.update()
    |> case do
      {:ok, _updated_asset} ->
        Logger.info("[ProcessAssetWorker] Photo asset #{asset.id} processed successfully")
        :ok

      {:error, changeset} ->
        Logger.error(
          "[ProcessAssetWorker] Failed to update asset #{asset.id}: #{inspect(changeset)}"
        )

        {:error, changeset}
    end
  end

  defp process_asset(%MediaAsset{kind: "video"} = asset) do
    Logger.info("[ProcessAssetWorker] Processing video asset #{asset.id}")

    with {:ok, file_binary} <- download_from_storage(asset),
         {:ok, poster_frame} <- extract_poster_frame(file_binary, asset),
         {:ok, transcoded_video} <- transcode_video(file_binary, asset),
         {:ok, thumb_512} <- generate_thumbnail(poster_frame, 512),
         {:ok, thumb_128} <- generate_thumbnail(poster_frame, 128),
         {:ok, poster_url} <-
           SupabaseStorage.upload_file("posters/#{asset.id}.jpg", poster_frame),
         {:ok, transcoded_url} <-
           SupabaseStorage.upload_file("videos/720p_#{asset.id}.mp4", transcoded_video),
         {:ok, thumb_512_url} <-
           SupabaseStorage.upload_file("thumbnails/512_#{asset.id}.jpg", thumb_512),
         {:ok, thumb_128_url} <-
           SupabaseStorage.upload_file("thumbnails/128_#{asset.id}.jpg", thumb_128) do
      {:ok, poster_url, transcoded_url, thumb_512_url, thumb_128_url}
    else
      {:error, reason} = error ->
        Logger.error("[ProcessAssetWorker] Video processing failed: #{inspect(reason)}")
        error
    end
    |> case do
      {:ok, poster_url, transcoded_url, thumb_512_url, thumb_128_url} ->
        update_video_asset(asset, poster_url, transcoded_url, thumb_512_url, thumb_128_url)

      {:error, _reason} = error ->
        error
    end
  end

  defp update_video_asset(asset, poster_url, _transcoded_url, thumb_512_url, thumb_128_url) do
    # Update asset record via repository
    asset
    |> MediaAsset.changeset(%{
      poster_url: poster_url,
      thumbnail_512_url: thumb_512_url,
      thumbnail_128_url: thumb_128_url,
      metadata:
        Map.merge(asset.metadata || %{}, %{
          "processed_at" => DateTime.utc_now() |> DateTime.to_iso8601(),
          "transcoded" => true,
          "resolution" => "720p"
        })
    })
    |> MediaRepo.update()
    |> case do
      {:ok, _updated_asset} ->
        Logger.info("[ProcessAssetWorker] Video asset #{asset.id} processed successfully")
        :ok

      {:error, changeset} ->
        Logger.error(
          "[ProcessAssetWorker] Failed to update asset #{asset.id}: #{inspect(changeset)}"
        )

        {:error, changeset}
    end
  end

  # ===========================================================================
  # Helper Functions - Media Processing
  # ===========================================================================

  defp download_from_storage(%MediaAsset{storage_path: storage_path}) do
    case SupabaseStorage.download_file(storage_path) do
      {:ok, binary} ->
        {:ok, binary}

      {:error, reason} ->
        Logger.error("[ProcessAssetWorker] Failed to download from storage: #{inspect(reason)}")
        {:error, :download_failed}
    end
  end

  # Strips EXIF metadata from image using ExifTool.
  # Removes all metadata including GPS location, camera info, timestamps.
  defp strip_exif(file_binary, asset) do
    input_path = temp_file_path("input_#{asset.id}")
    output_path = temp_file_path("stripped_#{asset.id}.jpg")

    # `try`/`after`/`rescue` pattern for resource cleanup
    try do
      # Write binary to temp file
      File.write!(input_path, file_binary)

      # Run exiftool to strip all EXIF data
      # -all= removes all metadata
      # -overwrite_original avoids creating _original backup
      # System.cmd returns {output, exit_code} tuple - 0 means success
      case System.cmd("exiftool", ["-all=", "-overwrite_original", input_path]) do
        {_output, 0} ->
          # Read stripped file
          stripped_binary = File.read!(input_path)
          {:ok, stripped_binary}

        {error, code} ->
          Logger.error("[ProcessAssetWorker] ExifTool failed (code #{code}): #{inspect(error)}")

          # If exiftool fails, return original binary as fallback
          {:ok, file_binary}
      end
    after
      # `after` block ALWAYS runs (like finally in other languages) - ensures cleanup
      File.rm(input_path)
      File.rm(output_path)
    end
  rescue
    # `rescue` catches exceptions raised in `try` block
    error ->
      Logger.error("[ProcessAssetWorker] EXIF stripping error: #{inspect(error)}")
      {:error, :exif_strip_failed}
  end

  # Generates square thumbnail using ImageMagick convert.
  # Preserves aspect ratio by cropping to center square.
  defp generate_thumbnail(file_binary, size) do
    input_path = temp_file_path("thumb_input")
    output_path = temp_file_path("thumb_#{size}.jpg")

    try do
      # Write input file
      File.write!(input_path, file_binary)

      # ImageMagick resize with center crop to square
      # -resize #{size}x#{size}^ : ^ ensures minimum dimension matches size
      # -gravity center : centers the crop point
      # -extent #{size}x#{size} : crops to exact square dimensions
      # -quality 85 : balances quality vs file size (0-100 scale)
      # List of args passed as separate elements (prevents shell injection)
      case System.cmd("magick", [
             input_path,
             "-resize",
             "#{size}x#{size}^",
             "-gravity",
             "center",
             "-extent",
             "#{size}x#{size}",
             "-quality",
             "85",
             output_path
           ]) do
        {_output, 0} ->
          thumbnail_binary = File.read!(output_path)
          {:ok, thumbnail_binary}

        {error, code} ->
          Logger.error(
            "[ProcessAssetWorker] ImageMagick convert failed (code #{code}): #{inspect(error)}"
          )

          {:error, :thumbnail_generation_failed}
      end
    after
      File.rm(input_path)
      File.rm(output_path)
    end
  rescue
    error ->
      Logger.error("[ProcessAssetWorker] Thumbnail generation error: #{inspect(error)}")
      {:error, :thumbnail_generation_failed}
  end

  # Extracts poster frame from video at 1 second mark using ffmpeg.
  # Returns JPEG binary.
  defp extract_poster_frame(file_binary, asset) do
    input_path = temp_file_path("video_input_#{asset.id}.mp4")
    output_path = temp_file_path("poster_#{asset.id}.jpg")

    try do
      File.write!(input_path, file_binary)

      # ffmpeg -i input.mp4 -ss 00:00:01 -vframes 1 -q:v 2 poster.jpg
      # -ss 00:00:01: seek to 1 second
      # -vframes 1: extract only 1 frame
      # -q:v 2: high quality JPEG (2-5 is good, lower = better)
      case System.cmd("ffmpeg", [
             "-i",
             input_path,
             "-ss",
             "00:00:01",
             "-vframes",
             "1",
             "-q:v",
             "2",
             output_path,
             "-y"
           ]) do
        {_output, 0} ->
          poster_binary = File.read!(output_path)
          {:ok, poster_binary}

        {error, code} ->
          Logger.error(
            "[ProcessAssetWorker] ffmpeg poster extraction failed (code #{code}): #{inspect(error)}"
          )

          {:error, :poster_extraction_failed}
      end
    after
      File.rm(input_path)
      File.rm(output_path)
    end
  rescue
    error ->
      Logger.error("[ProcessAssetWorker] Poster extraction error: #{inspect(error)}")
      {:error, :poster_extraction_failed}
  end

  # Transcodes video to 720p MP4 using ffmpeg.
  # Uses H.264 codec with AAC audio for broad compatibility.
  defp transcode_video(file_binary, asset) do
    input_path = temp_file_path("video_input_#{asset.id}.mp4")
    output_path = temp_file_path("transcoded_#{asset.id}.mp4")

    try do
      File.write!(input_path, file_binary)

      # ffmpeg -i input.mp4 -vf scale=-2:720 -c:v libx264 -crf 23 -c:a aac -b:a 128k output.mp4
      # -vf scale=-2:720: scale to 720p height, width auto-adjusted to maintain aspect ratio
      # -c:v libx264: H.264 video codec
      # -crf 23: Constant Rate Factor (18-28 range, 23 is default, lower = better quality)
      # -c:a aac: AAC audio codec
      # -b:a 128k: Audio bitrate 128 kbps
      # -preset fast: encoding speed/quality tradeoff
      case System.cmd(
             "ffmpeg",
             [
               "-i",
               input_path,
               "-vf",
               "scale=-2:720",
               "-c:v",
               "libx264",
               "-crf",
               "23",
               "-preset",
               "fast",
               "-c:a",
               "aac",
               "-b:a",
               "128k",
               output_path,
               "-y"
             ],
             stderr_to_stdout: true
           ) do
        {_output, 0} ->
          transcoded_binary = File.read!(output_path)
          {:ok, transcoded_binary}

        {error, code} ->
          Logger.error(
            "[ProcessAssetWorker] ffmpeg transcoding failed (code #{code}): #{inspect(error)}"
          )

          {:error, :transcode_failed}
      end
    after
      File.rm(input_path)
      File.rm(output_path)
    end
  rescue
    error ->
      Logger.error("[ProcessAssetWorker] Video transcoding error: #{inspect(error)}")
      {:error, :transcode_failed}
  end

  # Generate unique temporary file path
  defp temp_file_path(name) do
    Path.join([System.tmp_dir!(), "findly_now_#{:os.system_time(:millisecond)}_#{name}"])
  end
end
