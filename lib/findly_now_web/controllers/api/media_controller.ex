defmodule FindlyNowWeb.API.MediaController do
  use FindlyNowWeb, :controller

  alias FindlyNow.Media

  @doc """
  POST /api/v1/media/presigned-urls
  Generates presigned URLs for uploading media files to Supabase Storage.
  """
  def presigned_urls(conn, %{"files" => files}) when is_list(files) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, validated_files} <- validate_files(files),
         {:ok, presigned_data} <- Media.generate_presigned_urls(validated_files, user.id) do
      conn
      |> put_status(:ok)
      |> json(%{data: presigned_data})
    else
      {:error, :unauthorized} ->
        unauthorized_response(conn)

      # Controller validation errors (2-element tuples)
      {:error, :too_many_files} ->
        bad_request_response(conn, "Maximum 10 files per request")

      {:error, :file_too_large} ->
        bad_request_response(conn, "File size exceeds maximum allowed")

      {:error, :invalid_content_type} ->
        bad_request_response(
          conn,
          "Invalid content type. Allowed: image/jpeg, image/png, video/mp4, video/quicktime"
        )

      {:error, :invalid_file_format} ->
        bad_request_response(conn, "Invalid file format. Required: filename, content_type, size_bytes")

      # Media context errors (3-element tuples with detailed messages)
      {:error, :too_many_files, message} ->
        bad_request_response(conn, message)

      {:error, :too_many_photos, message} ->
        bad_request_response(conn, message)

      {:error, :too_many_videos, message} ->
        bad_request_response(conn, message)

      {:error, :file_too_large, message} ->
        bad_request_response(conn, message)

      {:error, :invalid_file_type, message} ->
        bad_request_response(conn, message)

      {:error, reason} ->
        bad_request_response(conn, inspect(reason))
    end
  end

  def presigned_urls(conn, _params) do
    bad_request_response(conn, "Files array is required")
  end

  # Private helper functions

  defp validate_files(files) when length(files) > 10 do
    {:error, :too_many_files}
  end

  defp validate_files(files) do
    results =
      Enum.map(files, fn file ->
        validate_single_file(file)
      end)

    if Enum.all?(results, &match?({:ok, _}, &1)) do
      {:ok, Enum.map(results, fn {:ok, file} -> file end)}
    else
      Enum.find(results, &match?({:error, _}, &1))
    end
  end

  defp validate_single_file(%{
         "filename" => filename,
         "content_type" => content_type,
         "size_bytes" => size
       })
       when is_binary(filename) and is_binary(content_type) and is_integer(size) do
    with :ok <- validate_content_type(content_type),
         :ok <- validate_file_size(content_type, size) do
      # Return string keys to match what Media module expects
      {:ok,
       %{
         "filename" => filename,
         "content_type" => content_type,
         "size_bytes" => size
       }}
    end
  end

  defp validate_single_file(_), do: {:error, :invalid_file_format}

  defp validate_content_type(ct)
       when ct in ["image/jpeg", "image/png", "video/mp4", "video/quicktime"] do
    :ok
  end

  defp validate_content_type(_), do: {:error, :invalid_content_type}

  defp validate_file_size("image/" <> _, size) when size <= 10 * 1024 * 1024, do: :ok
  defp validate_file_size("video/" <> _, size) when size <= 100 * 1024 * 1024, do: :ok
  defp validate_file_size(_, _), do: {:error, :file_too_large}

  defp get_current_user(conn) do
    FindlyNowWeb.Plugs.Authenticate.authenticate_request(conn)
  end

  # Error response helpers

  defp unauthorized_response(conn) do
    conn
    |> put_status(:unauthorized)
    |> json(%{
      errors: [
        %{code: "unauthorized", message: "Missing or invalid authentication token"}
      ]
    })
  end

  defp bad_request_response(conn, message) do
    conn
    |> put_status(:bad_request)
    |> json(%{
      errors: [
        %{code: "bad_request", message: to_string(message)}
      ]
    })
  end
end
