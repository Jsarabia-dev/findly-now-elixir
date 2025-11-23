defmodule FindlyNowWeb.API.PostController do
  use FindlyNowWeb, :controller

  alias FindlyNow.{Posts, Media, Mailers, RateLimiter}

  # POST /api/v1/posts
  def create(conn, params) do
    with {:ok, user} <- get_current_user(conn),
         :ok <- check_post_rate_limit(user.id),
         {:ok, attrs} <- validate_create_params(params, user),
         {:ok, post} <- Posts.create_post(attrs) do
      # Load media for response
      media = Media.get_post_media(post.id)

      conn
      |> put_status(:created)
      |> json(%{
        data: serialize_post(post, media)
      })
    else
      {:error, :unauthorized} ->
        unauthorized_response(conn)

      {:error, :rate_limit_exceeded} ->
        rate_limit_response(conn, "10 posts per day limit exceeded")

      {:error, %Ecto.Changeset{} = changeset} ->
        validation_error_response(conn, changeset)

      {:error, reason} ->
        bad_request_response(conn, reason)
    end
  end

  # GET /api/v1/posts/:id
  def show(conn, %{"id" => id}) do
    case Posts.get_post(id) do
      nil ->
        not_found_response(conn)

      post ->
        media = Media.get_post_media(post.id)

        conn
        |> json(%{data: serialize_post(post, media)})
    end
  end

  # PATCH /api/v1/posts/:id
  def update(conn, %{"id" => id} = params) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, post} <- get_post_with_auth(id, user),
         {:ok, updated_post} <- Posts.update_post(post, params) do
      media = Media.get_post_media(updated_post.id)

      conn
      |> json(%{data: serialize_post(updated_post, media)})
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :not_found} -> not_found_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
      {:error, %Ecto.Changeset{} = changeset} -> validation_error_response(conn, changeset)
    end
  end

  # GET /api/v1/posts
  def index(conn, params) do
    with {:ok, search_params} <- validate_search_params(params),
         posts <- Posts.search_posts(search_params) do
      # Batch fetch media for all posts in a single query (avoids N+1 problem)
      post_ids = Enum.map(posts, & &1.id)
      media_by_post = Media.get_media_for_posts(post_ids)

      serialized_posts =
        Enum.map(posts, fn post ->
          # Lookup media from batch result (returns empty list if no media)
          media = Map.get(media_by_post, post.id, []) |> Enum.take(1)
          serialize_post(post, media, include_distance: Map.has_key?(post, :distance_km))
        end)

      total = Posts.count_posts(search_params)

      conn
      |> json(%{
        data: serialized_posts,
        meta: %{
          total: total,
          limit: Map.get(search_params, :limit, 20),
          offset: Map.get(search_params, :offset, 0)
        }
      })
    else
      {:error, reason} ->
        bad_request_response(conn, reason)
    end
  end

  # POST /api/v1/posts/:post_id/contact
  def contact(conn, %{"post_id" => post_id, "message" => message}) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, post} <- validate_contact_post(post_id, user.id),
         :ok <- check_contact_rate_limit(user.id, post.user_id),
         {:ok, _} <- send_contact_email(post, user, message) do
      conn
      |> json(%{
        data: %{
          message: "Your message has been sent to the post owner"
        }
      })
    else
      {:error, :unauthorized} ->
        unauthorized_response(conn)

      {:error, :not_found} ->
        not_found_response(conn)

      {:error, :cannot_contact_own_post} ->
        bad_request_response(conn, "Cannot contact own post")

      {:error, :rate_limit_exceeded} ->
        rate_limit_response(conn, "Contact rate limit exceeded")

      {:error, :message_too_long} ->
        bad_request_response(conn, "Message must be 1-1000 characters")
    end
  end

  def contact(conn, %{"post_id" => _post_id}) do
    # Missing message parameter - check auth first before returning error
    case get_current_user(conn) do
      {:ok, _user} ->
        bad_request_response(conn, "Message is required")

      {:error, :unauthorized} ->
        unauthorized_response(conn)
    end
  end

  # GET /api/v1/posts/:post_id/status
  def status(conn, %{"post_id" => id}) do
    case Posts.get_post(id) do
      nil ->
        not_found_response(conn)

      post ->
        conn
        |> json(%{
          data: %{
            id: post.id,
            status: post.status
          }
        })
    end
  end

  # DELETE /api/v1/posts/:id
  def delete(conn, %{"id" => id}) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, post} <- get_post_with_auth(id, user),
         {:ok, _} <- Posts.delete_post(post) do
      conn
      |> put_status(:no_content)
      |> send_resp(204, "")
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :not_found} -> not_found_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
    end
  end

  # Private helper functions

  defp validate_create_params(params, user) do
    with {:ok, type} <- validate_post_type(params["type"]),
         {:ok, location} <- validate_location(params["location"], type),
         {:ok, media_keys} <- validate_media_keys(params["media_keys"]) do
      attrs = %{
        type: type,
        title: params["title"],
        caption: params["caption"],
        tags: params["tags"] || [],
        location: location,
        user_id: user.id,
        org_id: user.org_id,
        media_keys: media_keys
      }

      {:ok, attrs}
    end
  end

  defp validate_post_type(type) when type in ["LOST", "FOUND"], do: {:ok, type}
  defp validate_post_type(_), do: {:error, "Type must be LOST or FOUND"}

  defp validate_location(nil, "LOST"), do: {:ok, nil}

  defp validate_location(%{"lat" => lat, "lng" => lng}, _type)
       when is_number(lat) and is_number(lng) and lat >= -90 and lat <= 90 and lng >= -180 and
              lng <= 180 do
    {:ok, %Geo.Point{coordinates: {lng, lat}, srid: 4326}}
  end

  defp validate_location(_, "FOUND"), do: {:error, "Location is required for FOUND posts"}
  defp validate_location(_, _), do: {:error, "Invalid location format"}

  defp validate_media_keys(keys) when is_list(keys) and length(keys) > 0 and length(keys) <= 10 do
    {:ok, keys}
  end

  defp validate_media_keys(_), do: {:error, "Media keys must be an array of 1-10 items"}

  defp validate_search_params(params) do
    case params do
      %{"type" => type} when type in ["LOST", "FOUND"] ->
        search_params = %{
          type: type,
          q: params["q"],
          lat: params["lat"],
          lng: params["lng"],
          radius: params["radius"] || 20,
          since: params["since"],
          org_id: params["org_id"],
          limit: min(params["limit"] || 20, 100),
          offset: params["offset"] || 0
        }

        {:ok, search_params}

      _ ->
        {:error, "Type parameter is required and must be LOST or FOUND"}
    end
  end

  defp validate_contact_post(post_id, user_id) do
    case Posts.get_post(post_id) do
      nil ->
        {:error, :not_found}

      post ->
        if post.user_id == user_id do
          {:error, :cannot_contact_own_post}
        else
          {:ok, post}
        end
    end
  end

  defp send_contact_email(post, sender, message) do
    if String.length(message) < 1 or String.length(message) > 1000 do
      {:error, :message_too_long}
    else
      # Trigger async email via Oban job
      case Mailers.send_contact_owner(post.id, sender.id, message) do
        {:ok, _job} -> {:ok, :email_sent}
        {:error, _reason} = error -> error
      end
    end
  end

  defp get_post_with_auth(id, user) do
    case Posts.get_post(id) do
      nil ->
        {:error, :not_found}

      post ->
        if can_modify_post?(user, post) do
          {:ok, post}
        else
          {:error, :forbidden}
        end
    end
  end

  defp can_modify_post?(user, post) do
    user.id == post.user_id or
      (user.org_id == post.org_id and user.role in ["staff", "org_admin"])
  end

  defp check_post_rate_limit(user_id) do
    key = "post:create:#{user_id}"
    # 10 posts per day = 86400 seconds
    RateLimiter.check_rate_limit(key, 10, 86_400)
  end

  defp check_contact_rate_limit(sender_id, recipient_id) do
    key = "post:contact:#{sender_id}:#{recipient_id}"
    # 3 contacts per day = 86400 seconds
    RateLimiter.check_rate_limit(key, 3, 86_400)
  end

  defp serialize_post(post, media, opts \\ []) do
    base = %{
      id: post.id,
      type: post.type,
      status: post.status,
      title: post.title,
      caption: post.caption,
      tags: post.tags || [],
      location: serialize_location(post.location),
      user_id: post.user_id,
      org_id: post.org_id,
      media: Enum.map(media, &serialize_media/1),
      inserted_at: post.inserted_at,
      updated_at: post.updated_at
    }

    if opts[:include_distance] && Map.has_key?(post, :distance_km) do
      Map.put(base, :distance_km, post.distance_km)
    else
      base
    end
  end

  defp serialize_location(nil), do: nil

  defp serialize_location(%Geo.Point{coordinates: {lng, lat}}) do
    %{lat: lat, lng: lng}
  end

  defp serialize_media(media) do
    %{
      id: media.id,
      kind: media.kind,
      public_url: media.public_url,
      thumbnail_512_url: media.thumbnail_512_url,
      thumbnail_128_url: media.thumbnail_128_url,
      poster_url: media.poster_url,
      order_index: media.order_index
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

  defp validation_error_response(conn, changeset) do
    errors =
      Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
        Enum.reduce(opts, msg, fn {key, value}, acc ->
          String.replace(acc, "%{#{key}}", to_string(value))
        end)
      end)

    conn
    |> put_status(:bad_request)
    |> json(%{
      errors:
        Enum.map(errors, fn {field, messages} ->
          %{
            code: "validation_error",
            field: field,
            message: List.first(messages)
          }
        end)
    })
  end

  defp rate_limit_response(conn, message) do
    conn
    |> put_status(:too_many_requests)
    |> put_resp_header("retry-after", "86400")
    |> json(%{
      errors: [
        %{code: "rate_limit_exceeded", message: message}
      ]
    })
  end
end
