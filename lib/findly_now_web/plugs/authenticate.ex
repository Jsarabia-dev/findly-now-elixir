defmodule FindlyNowWeb.Plugs.Authenticate do
  @moduledoc """
  Plug for JWT authentication using Guardian.
  Loads current user into conn.assigns.current_user.

  DDD Compliance:
  - Web layer plug
  - Uses Guardian (Infrastructure) for token verification
  - Uses Accounts context public API to fetch users
  """

  import Plug.Conn
  import Phoenix.Controller

  alias FindlyNow.Infrastructure.Auth.Guardian

  def init(opts), do: opts

  def call(conn, _opts) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> token] ->
        case Guardian.resource_from_token(token) do
          {:ok, user, _claims} ->
            assign(conn, :current_user, user)

          {:error, _reason} ->
            conn
            |> put_status(:unauthorized)
            |> json(%{errors: [%{code: "unauthorized", message: "Invalid or expired token"}]})
            |> halt()
        end

      _ ->
        conn
        |> put_status(:unauthorized)
        |> json(%{errors: [%{code: "unauthorized", message: "Authorization header required"}]})
        |> halt()
    end
  end

  @doc """
  Helper to get current user from conn.assigns (use in controllers after plug).
  Returns {:ok, user} or {:error, :unauthorized}.
  """
  def get_current_user(conn) do
    case conn.assigns[:current_user] do
      nil -> {:error, :unauthorized}
      user -> {:ok, user}
    end
  end

  @doc """
  Helper to authenticate from Authorization header (use in controllers without plug).
  Parses Bearer token and verifies with Guardian.
  Returns {:ok, user} or {:error, :unauthorized}.
  """
  def authenticate_request(conn) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> token] ->
        case Guardian.resource_from_token(token) do
          {:ok, user, _claims} -> {:ok, user}
          {:error, _reason} -> {:error, :unauthorized}
        end

      _ ->
        {:error, :unauthorized}
    end
  end
end
