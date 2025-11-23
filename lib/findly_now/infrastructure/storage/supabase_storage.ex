defmodule FindlyNow.Infrastructure.Storage.SupabaseStorage do
  @moduledoc """
  Supabase Storage adapter implementing StorageBehaviour.

  Handles file uploads, presigned URL generation, and file deletion
  using Supabase Storage API with service role key for server-side operations.

  DDD Compliance:
  - Lives in Infrastructure layer
  - Implements StorageBehaviour interface
  - Uses Req HTTP client for API calls
  - No business logic - pure infrastructure adapter

  Configuration (via environment variables):
  - SUPABASE_URL
  - SUPABASE_SERVICE_KEY
  - SUPABASE_STORAGE_BUCKET (default: "findly-media")

  API Documentation:
  https://supabase.com/docs/reference/javascript/storage-createSignedUploadUrl
  """

  @behaviour FindlyNow.Infrastructure.Storage.StorageBehaviour

  require Logger

  @default_bucket "findly-media"
  @default_expiry_seconds 900

  # ============================================================================
  # StorageBehaviour Implementation
  # ============================================================================

  @impl true
  def generate_presigned_upload_url(path, opts \\ []) do
    bucket = Keyword.get(opts, :bucket, @default_bucket)
    expires_in = Keyword.get(opts, :expires_in, @default_expiry_seconds)

    url = "#{get_supabase_url()}/storage/v1/object/upload/sign/#{bucket}/#{path}"

    headers = [
      {"Authorization", "Bearer #{get_service_key()}"},
      {"apikey", get_service_key()},
      {"Content-Type", "application/json"}
    ]

    body = Jason.encode!(%{"expiresIn" => expires_in})

    case Req.post(url, headers: headers, body: body) do
      {:ok, %{status: 200, body: %{"url" => signed_url, "token" => token}}} ->
        full_url = "#{get_supabase_url()}#{signed_url}?token=#{token}"
        Logger.info("[SupabaseStorage] Generated presigned upload URL for #{path}")
        {:ok, full_url}

      {:ok, %{status: status, body: body}} ->
        Logger.error(
          "[SupabaseStorage] Failed to generate upload URL: #{status} - #{inspect(body)}"
        )

        {:error, {:http_error, status, body}}

      {:error, reason} ->
        Logger.error("[SupabaseStorage] Request failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @impl true
  def generate_presigned_download_url(path, opts \\ []) do
    bucket = Keyword.get(opts, :bucket, @default_bucket)
    expires_in = Keyword.get(opts, :expires_in, @default_expiry_seconds)

    url = "#{get_supabase_url()}/storage/v1/object/sign/#{bucket}/#{path}"

    headers = [
      {"Authorization", "Bearer #{get_service_key()}"},
      {"apikey", get_service_key()},
      {"Content-Type", "application/json"}
    ]

    body = Jason.encode!(%{"expiresIn" => expires_in})

    case Req.post(url, headers: headers, body: body) do
      {:ok, %{status: 200, body: %{"signedURL" => signed_url}}} ->
        Logger.info("[SupabaseStorage] Generated presigned download URL for #{path}")
        {:ok, "#{get_supabase_url()}#{signed_url}"}

      {:ok, %{status: status, body: body}} ->
        Logger.error(
          "[SupabaseStorage] Failed to generate download URL: #{status} - #{inspect(body)}"
        )

        {:error, {:http_error, status, body}}

      {:error, reason} ->
        Logger.error("[SupabaseStorage] Request failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @impl true
  def upload_file(path, file_binary, opts \\ []) when is_binary(file_binary) do
    bucket = Keyword.get(opts, :bucket, @default_bucket)
    content_type = Keyword.get(opts, :content_type, "application/octet-stream")
    upsert = Keyword.get(opts, :upsert, false)

    url = "#{get_supabase_url()}/storage/v1/object/#{bucket}/#{path}"
    supabase_url = get_supabase_url()
    service_key = get_service_key()

    Logger.info("[SupabaseStorage] Initiating upload",
      path: path,
      bucket: bucket,
      content_type: content_type,
      file_size_bytes: byte_size(file_binary),
      file_size_mb: Float.round(byte_size(file_binary) / 1_024 / 1_024, 2),
      supabase_url: supabase_url,
      has_service_key: !is_nil(service_key),
      service_key_length: if(service_key, do: String.length(service_key), else: 0),
      full_url: url
    )

    headers = [
      {"Authorization", "Bearer #{service_key}"},
      {"apikey", service_key},
      {"Content-Type", content_type},
      {"x-upsert", to_string(upsert)}
    ]

    case Req.post(url, headers: headers, body: file_binary) do
      {:ok, %{status: 200, body: %{"Key" => key}}} ->
        public_url = get_public_url(path, bucket: bucket)

        Logger.info("[SupabaseStorage] Upload successful",
          path: path,
          bucket: bucket,
          key: key,
          public_url: public_url,
          file_size_bytes: byte_size(file_binary)
        )

        {:ok, public_url}

      {:ok, %{status: status, body: body}} ->
        Logger.error("[SupabaseStorage] Upload failed with HTTP error",
          path: path,
          bucket: bucket,
          status: status,
          response_body: inspect(body),
          file_size: byte_size(file_binary),
          content_type: content_type,
          url: url
        )

        {:error, {:http_error, status, body}}

      {:error, reason} ->
        Logger.error("[SupabaseStorage] Upload request failed",
          path: path,
          bucket: bucket,
          error: inspect(reason),
          url: url,
          supabase_url: supabase_url
        )

        {:error, reason}
    end
  end

  @impl true
  def delete_file(path, opts \\ []) do
    bucket = Keyword.get(opts, :bucket, @default_bucket)

    url = "#{get_supabase_url()}/storage/v1/object/#{bucket}/#{path}"

    headers = [
      {"Authorization", "Bearer #{get_service_key()}"},
      {"apikey", get_service_key()}
    ]

    case Req.delete(url, headers: headers) do
      {:ok, %{status: 200}} ->
        Logger.info("[SupabaseStorage] Deleted file #{path} from bucket #{bucket}")
        :ok

      {:ok, %{status: status, body: body}} ->
        Logger.error("[SupabaseStorage] Failed to delete file: #{status} - #{inspect(body)}")

        {:error, {:http_error, status, body}}

      {:error, reason} ->
        Logger.error("[SupabaseStorage] Delete request failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @impl true
  def download_file(path, opts \\ []) do
    bucket = Keyword.get(opts, :bucket, @default_bucket)

    url = "#{get_supabase_url()}/storage/v1/object/#{bucket}/#{path}"

    headers = [
      {"Authorization", "Bearer #{get_service_key()}"},
      {"apikey", get_service_key()}
    ]

    case Req.get(url, headers: headers) do
      {:ok, %{status: 200, body: body}} when is_binary(body) ->
        Logger.info("[SupabaseStorage] Downloaded file #{path} (#{byte_size(body)} bytes)")
        {:ok, body}

      {:ok, %{status: status, body: body}} ->
        Logger.error("[SupabaseStorage] Failed to download file: #{status} - #{inspect(body)}")

        {:error, {:http_error, status, body}}

      {:error, reason} ->
        Logger.error("[SupabaseStorage] Download request failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @impl true
  def get_public_url(path, opts \\ []) do
    bucket = Keyword.get(opts, :bucket, @default_bucket)
    "#{get_supabase_url()}/storage/v1/object/public/#{bucket}/#{path}"
  end

  # ============================================================================
  # Configuration Helpers
  # ============================================================================

  @doc """
  Validates Supabase configuration.

  Returns :ok if all required env vars are set, or {:error, :missing_config} if not.

  ## Examples

      iex> SupabaseStorage.validate_config()
      :ok

  """
  @spec validate_config() :: :ok | {:error, :missing_config, String.t()}
  def validate_config do
    case {get_supabase_url(), get_service_key()} do
      {nil, _} -> {:error, :missing_config, "SUPABASE_URL not set"}
      {_, nil} -> {:error, :missing_config, "SUPABASE_SERVICE_KEY not set"}
      _ -> :ok
    end
  end

  # ============================================================================
  # Private Helper Functions
  # ============================================================================

  defp get_supabase_url do
    Application.get_env(:findly_now, :supabase_url) ||
      System.get_env("SUPABASE_URL")
  end

  defp get_service_key do
    System.get_env("SUPABASE_SERVICE_KEY")
  end
end
