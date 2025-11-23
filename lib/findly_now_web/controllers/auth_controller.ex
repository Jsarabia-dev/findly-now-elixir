defmodule FindlyNowWeb.AuthController do
  use FindlyNowWeb, :controller

  alias FindlyNow.Accounts

  def set_session(conn, %{"user_id" => user_id}) do
    case Accounts.get_user(user_id) do
      nil ->
        conn
        |> put_flash(:error, "User not found")
        |> redirect(to: "/auth")

      user ->
        conn
        |> put_session(:user_id, user.id)
        |> put_flash(:info, "Welcome back, #{user.display_name || user.email}!")
        |> redirect(to: "/dashboard")
    end
  end

  def signout(conn, _params) do
    conn
    |> configure_session(drop: true)
    |> put_flash(:info, "Signed out successfully")
    |> redirect(to: "/")
  end
end
