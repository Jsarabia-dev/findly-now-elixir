defmodule FindlyNow.Infrastructure.Storage.StorageBehaviour do
  @moduledoc """
  Behaviour for object storage adapters.

  DDD Compliance:
  - Defines interface for Infrastructure layer storage adapters
  - Allows swapping storage backends (Supabase, S3, GCS, etc.)
  - Enables testing with mock implementations
  """

  @type path :: String.t()
  @type file_binary :: binary()
  @type url :: String.t()
  @type opts :: keyword()
  @type error_reason :: term()

  @doc """
  Generates a presigned upload URL for a file.
  Clients can use this URL to upload files directly to storage.
  """
  @callback generate_presigned_upload_url(path, opts) ::
              {:ok, url} | {:error, error_reason}

  @doc """
  Generates a presigned download URL for a file.
  Returns a temporary URL that can be used to download a private file.
  """
  @callback generate_presigned_download_url(path, opts) ::
              {:ok, url} | {:error, error_reason}

  @doc """
  Uploads a file to storage.
  Uploads binary data to the specified path and returns the public URL.
  """
  @callback upload_file(path, file_binary, opts) ::
              {:ok, url} | {:error, error_reason}

  @doc """
  Deletes a file from storage.
  """
  @callback delete_file(path, opts) :: :ok | {:error, error_reason}

  @doc """
  Downloads a file from storage.
  Returns the file contents as binary data.
  """
  @callback download_file(path, opts) :: {:ok, file_binary} | {:error, error_reason}

  @doc """
  Gets the public URL for a file.
  Returns the permanent public URL for files in public buckets.
  """
  @callback get_public_url(path, opts) :: url
end
