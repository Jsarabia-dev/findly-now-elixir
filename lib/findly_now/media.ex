defmodule FindlyNow.Media do
  @moduledoc """
  Media context facade - Public API (DDD compliant).

  This module serves as the bounded context entry point.
  ALL operations delegate to the Application layer - NO direct Repo access!

  Handles media uploads and processing.
  """

  alias FindlyNow.Application.Media.Commands
  alias FindlyNow.Application.Media.Queries
  alias FindlyNow.Domain.Media.MediaAsset

  @max_photos 7
  @max_videos 3
  @max_total_media 10
  @max_photo_size_mb 10
  @max_video_size_mb 100
  @allowed_photo_types ["image/jpeg", "image/png", "image/heic"]
  @allowed_video_types ["video/mp4", "video/quicktime"]

  # ============================================================================
  # Public API - Queries
  # ============================================================================

  @doc "Gets a media asset by ID"
  @spec get_media_asset(String.t()) :: MediaAsset.t() | nil
  def get_media_asset(id), do: Queries.GetMediaAsset.execute(id)

  @doc "Gets all media assets for a post"
  @spec get_post_media(String.t()) :: [MediaAsset.t()]
  def get_post_media(post_id), do: Queries.GetPostMedia.execute(post_id)

  @doc """
  Gets media assets for multiple posts in a single query (batch fetch).

  Returns a map where keys are post_ids and values are lists of MediaAsset structs.
  This is optimized to avoid N+1 queries when loading media for multiple posts.

  ## Example

      get_media_for_posts([post_id1, post_id2])
      # => %{
      #   post_id1 => [%MediaAsset{}, ...],
      #   post_id2 => [%MediaAsset{}, ...]
      # }
  """
  @spec get_media_for_posts([String.t()]) :: %{String.t() => [MediaAsset.t()]}
  def get_media_for_posts(post_ids), do: Queries.GetMediaForPosts.execute(post_ids)

  # ============================================================================
  # Public API - Commands
  # ============================================================================

  @doc "Creates a media asset with validation"
  @spec create_media_asset(map()) :: {:ok, MediaAsset.t()} | {:error, Ecto.Changeset.t()}
  def create_media_asset(attrs), do: Commands.CreateMediaAsset.execute(attrs)

  @doc "Generates presigned upload URLs"
  @spec generate_presigned_urls([map()], String.t()) ::
          {:ok, [map()]} | {:error, atom(), String.t()} | {:error, any()}
  def generate_presigned_urls(files, user_id) when is_list(files) do
    with :ok <- validate_file_count(files),
         :ok <- validate_file_types_and_sizes(files) do
      results =
        Enum.map(files, fn file ->
          timestamp = System.system_time(:millisecond)
          ext = Path.extname(file["filename"])

          storage_key =
            "uploads/#{user_id}/#{timestamp}_#{:crypto.strong_rand_bytes(8) |> Base.url_encode64(padding: false)}#{ext}"

          case get_storage_adapter().generate_presigned_upload_url(storage_key, expires_in: 900) do
            {:ok, presigned_url} ->
              {:ok,
               %{
                 storage_key: storage_key,
                 presigned_url: presigned_url,
                 expires_in: 900,
                 filename: file["filename"]
               }}

            {:error, reason} ->
              {:error, reason}
          end
        end)

      # Check if all results are successful
      if Enum.all?(results, &match?({:ok, _}, &1)) do
        {:ok, Enum.map(results, fn {:ok, data} -> data end)}
      else
        # Return first error
        Enum.find(results, &match?({:error, _}, &1))
      end
    end
  end

  # ============================================================================
  # Background Jobs (triggers Oban workers)
  # ============================================================================

  @doc "Triggers asset processing (thumbnails, EXIF stripping)"
  @spec process_asset(String.t()) :: {:ok, Oban.Job.t()} | {:error, Ecto.Changeset.t()}
  def process_asset(asset_id) do
    %{asset_id: asset_id}
    |> FindlyNow.Application.Media.Workers.ProcessAssetWorker.new()
    |> Oban.insert()
  end

  # ============================================================================
  # Configuration & Adapters
  # ============================================================================

  defp get_storage_adapter do
    Application.get_env(
      :findly_now,
      :storage_adapter,
      FindlyNow.Infrastructure.Storage.SupabaseStorage
    )
  end

  # ============================================================================
  # Private Validation Functions
  # ============================================================================

  defp validate_file_count(files) when length(files) > @max_total_media do
    {:error, :too_many_files, "Maximum #{@max_total_media} files allowed"}
  end

  defp validate_file_count(_files), do: :ok

  defp validate_file_types_and_sizes(files) do
    photo_count = Enum.count(files, &(&1["content_type"] in @allowed_photo_types))
    video_count = Enum.count(files, &(&1["content_type"] in @allowed_video_types))

    cond do
      photo_count > @max_photos ->
        {:error, :too_many_photos, "Maximum #{@max_photos} photos allowed"}

      video_count > @max_videos ->
        {:error, :too_many_videos, "Maximum #{@max_videos} videos allowed"}

      true ->
        validate_individual_files(files)
    end
  end

  defp validate_individual_files(files) do
    Enum.reduce_while(files, :ok, fn file, _acc ->
      content_type = file["content_type"]
      size_bytes = file["size_bytes"]

      cond do
        content_type in @allowed_photo_types and size_bytes > @max_photo_size_mb * 1024 * 1024 ->
          {:halt, {:error, :file_too_large, "Photo max size is #{@max_photo_size_mb} MB"}}

        content_type in @allowed_video_types and size_bytes > @max_video_size_mb * 1024 * 1024 ->
          {:halt, {:error, :file_too_large, "Video max size is #{@max_video_size_mb} MB"}}

        content_type not in (@allowed_photo_types ++ @allowed_video_types) ->
          {:halt, {:error, :invalid_file_type, "Unsupported file type: #{content_type}"}}

        true ->
          {:cont, :ok}
      end
    end)
  end
end
