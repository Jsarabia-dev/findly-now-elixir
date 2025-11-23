defmodule FindlyNowWeb.API.AuthController do
  use FindlyNowWeb, :controller

  alias FindlyNow.Accounts
  alias FindlyNow.RateLimiter

  @doc """
  POST /api/v1/auth/magic-link
  Sends a magic link to the user's email.
  """
  def magic_link(conn, %{"email" => email}) do
    # Rate limiting: 5 requests per email per hour, 20 requests per IP per hour
    email_key = "magic_link:email:#{email}"
    ip_key = "magic_link:ip:#{get_client_ip(conn)}"

    with :ok <- RateLimiter.check_rate_limit(email_key, 5, 3600),
         :ok <- RateLimiter.check_rate_limit(ip_key, 20, 3600),
         {:ok, _token} <- Accounts.create_magic_link(email) do
      conn
      |> put_status(:ok)
      |> json(%{
        data: %{
          message: "Magic link sent to #{email}",
          expires_in: 900
        }
      })
    else
      {:error, :rate_limit_exceeded} ->
        conn
        |> put_status(:too_many_requests)
        |> put_resp_header("retry-after", "3600")
        |> json(%{
          errors: [
            %{
              code: "rate_limit_exceeded",
              message: "Too many magic link requests. Please try again later."
            }
          ]
        })

      {:error, reason} ->
        conn
        |> put_status(:bad_request)
        |> json(%{
          errors: [
            %{
              code: "bad_request",
              message: "Failed to create magic link: #{inspect(reason)}"
            }
          ]
        })
    end
  end

  def magic_link(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{
      errors: [
        %{
          code: "validation_error",
          message: "Email is required",
          field: "email"
        }
      ]
    })
  end

  @doc """
  POST /api/v1/auth/verify
  Verifies a magic link token and returns an access token.
  """
  def verify(conn, %{"token" => token}) do
    case Accounts.verify_magic_link(token) do
      {:ok, user, jwt} ->
        conn
        |> put_status(:ok)
        |> json(%{
          data: %{
            access_token: jwt,
            token_type: "Bearer",
            expires_in: 3600,
            user: %{
              id: user.id,
              email: user.email,
              display_name: user.display_name,
              role: user.role,
              org_id: user.org_id
            }
          }
        })

      {:error, :invalid_token} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{
          errors: [
            %{
              code: "unauthorized",
              message: "Invalid or expired token"
            }
          ]
        })

      {:error, _reason} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{
          errors: [
            %{
              code: "unauthorized",
              message: "Token verification failed"
            }
          ]
        })
    end
  end

  def verify(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{
      errors: [
        %{
          code: "validation_error",
          message: "Token is required",
          field: "token"
        }
      ]
    })
  end

  @doc """
  GET /api/v1/auth/me
  Returns the currently authenticated user.
  """
  def me(conn, _params) do
    case FindlyNowWeb.Plugs.Authenticate.get_current_user(conn) do
      {:ok, user} ->
        conn
        |> put_status(:ok)
        |> json(%{
          data: %{
            id: user.id,
            email: user.email,
            display_name: user.display_name,
            role: user.role,
            org_id: user.org_id,
            inserted_at: user.inserted_at
          }
        })

      {:error, :unauthorized} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{
          errors: [
            %{
              code: "unauthorized",
              message: "Missing or invalid authentication token"
            }
          ]
        })
    end
  end

  # Private helper functions

  defp get_client_ip(conn) do
    conn.remote_ip
    |> :inet.ntoa()
    |> to_string()
  end
end
