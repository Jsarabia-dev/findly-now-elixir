defmodule FindlyNowWeb.ErrorJSON do
  @moduledoc """
  JSON error responses for API endpoints.
  """

  @doc """
  Renders error responses in JSON format.
  """
  def render(template, _assigns) do
    %{errors: [translate_error(template)]}
  end

  defp translate_error("400.json") do
    %{code: "bad_request", message: "Bad request"}
  end

  defp translate_error("401.json") do
    %{code: "unauthorized", message: "Unauthorized"}
  end

  defp translate_error("403.json") do
    %{code: "forbidden", message: "Forbidden"}
  end

  defp translate_error("404.json") do
    %{code: "not_found", message: "Not found"}
  end

  defp translate_error("422.json") do
    %{code: "unprocessable_entity", message: "Unprocessable entity"}
  end

  defp translate_error("500.json") do
    %{code: "internal_server_error", message: "Internal server error"}
  end

  defp translate_error(_) do
    %{code: "internal_server_error", message: "Internal server error"}
  end
end
