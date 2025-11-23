defmodule FindlyNowWeb.PageController do
  use FindlyNowWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
