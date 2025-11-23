defmodule FindlyNowWeb.API.MatchController do
  use FindlyNowWeb, :controller

  alias FindlyNow.{Matching, Posts}

  @doc """
  GET /api/v1/posts/:id/matches
  Lists potential matches for a post.
  """
  def index(conn, %{"post_id" => post_id}) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, post} <- get_post_with_auth(post_id, user),
         matches <- Matching.get_post_matches(post.id) do
      serialized_matches =
        Enum.map(matches, fn match ->
          # Load the candidate post details (respecting DDD boundaries)
          candidate_post = Posts.get_post(match.candidate_post_id)
          serialize_match(match, candidate_post)
        end)

      conn
      |> json(%{data: serialized_matches})
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :not_found} -> not_found_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
    end
  end

  @doc """
  POST /api/v1/matches/:id/confirm
  Confirms a match.
  """
  def confirm(conn, %{"id" => match_id}) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, match} <- get_match_with_auth(match_id, user),
         {:ok, updated_match} <- Matching.confirm_match(match.id, user.id) do
      # Load candidate post for response
      candidate_post = Posts.get_post(updated_match.candidate_post_id)

      conn
      |> json(%{data: serialize_match(updated_match, candidate_post)})
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :not_found} -> not_found_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
      {:error, :already_confirmed} -> bad_request_response(conn, "Match already confirmed")
    end
  end

  @doc """
  POST /api/v1/matches/:id/reject
  Rejects a match.
  """
  def reject(conn, %{"id" => match_id}) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, match} <- get_match_with_auth(match_id, user),
         {:ok, updated_match} <- Matching.reject_match(match.id, user.id) do
      conn
      |> json(%{
        data: %{
          id: updated_match.id,
          status: "rejected"
        }
      })
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :not_found} -> not_found_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
    end
  end

  # Private helper functions

  defp get_post_with_auth(post_id, user) do
    case Posts.get_post(post_id) do
      nil ->
        {:error, :not_found}

      post ->
        if can_view_post_matches?(user, post) do
          {:ok, post}
        else
          {:error, :forbidden}
        end
    end
  end

  defp get_match_with_auth(match_id, user) do
    case Matching.get_match(match_id) do
      nil ->
        {:error, :not_found}

      match ->
        # User must own the post that this match belongs to
        post = Posts.get_post(match.post_id)

        if post && can_view_post_matches?(user, post) do
          {:ok, match}
        else
          {:error, :forbidden}
        end
    end
  end

  defp can_view_post_matches?(user, post) do
    user.id == post.user_id or
      (user.org_id == post.org_id and user.role in ["staff", "org_admin"])
  end

  defp serialize_match(match, candidate_post) do
    %{
      id: match.id,
      score: match.score,
      status: match.status,
      reasons: match.reasons || [],
      both_confirmed_at: match.both_confirmed_at,
      candidate_post: serialize_candidate_post(candidate_post),
      inserted_at: match.inserted_at
    }
  end

  defp serialize_candidate_post(nil), do: nil

  defp serialize_candidate_post(post) do
    %{
      id: post.id,
      type: post.type,
      caption: post.caption,
      tags: post.tags || [],
      location:
        if post.location do
          %{lat: post.location.coordinates |> elem(1), lng: post.location.coordinates |> elem(0)}
        else
          nil
        end,
      inserted_at: post.inserted_at
    }
  end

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

  defp forbidden_response(conn) do
    conn
    |> put_status(:forbidden)
    |> json(%{
      errors: [
        %{code: "forbidden", message: "User lacks permission for this action"}
      ]
    })
  end

  defp not_found_response(conn) do
    conn
    |> put_status(:not_found)
    |> json(%{
      errors: [
        %{code: "not_found", message: "Resource does not exist"}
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
