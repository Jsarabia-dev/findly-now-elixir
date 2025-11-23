defmodule FindlyNowWeb.API.PostControllerTest do
  use FindlyNowWeb.ConnCase, async: true

  import Oban.Testing

  alias FindlyNow.{Posts, Media}

  describe "POST /api/v1/posts" do
    setup :register_and_log_in_user

    test "creates FOUND post with valid attributes", %{conn: conn, user: user} do
      params = %{
        "type" => "FOUND",
        "title" => "Black backpack",
        "location" => %{"lat" => 37.7749, "lng" => -122.4194},
        "media_keys" => ["key1", "key2"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 201)
      assert json["data"]["type"] == "FOUND"
      assert json["data"]["user_id"] == user.id
      assert json["data"]["location"] != nil
    end

    test "creates LOST post without location", %{conn: conn} do
      params = %{
        "type" => "LOST",
        "title" => "Lost wallet",
        "media_keys" => ["key1"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 201)
      assert json["data"]["type"] == "LOST"
      assert json["data"]["location"] == nil
    end

    test "returns error when type is missing", %{conn: conn} do
      params = %{
        "media_keys" => ["key1"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 400)
      assert is_list(json["errors"])
    end

    test "returns error when type is invalid", %{conn: conn} do
      params = %{
        "type" => "INVALID",
        "title" => "Test item",
        "media_keys" => ["key1"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Type must be LOST or FOUND"
    end

    test "returns error when FOUND post has no location", %{conn: conn} do
      params = %{
        "type" => "FOUND",
        "title" => "Found item",
        "media_keys" => ["key1"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Location is required for FOUND posts"
    end

    test "returns error when location has invalid latitude", %{conn: conn} do
      params = %{
        "type" => "FOUND",
        "title" => "Test item",
        "location" => %{"lat" => 91, "lng" => 0},
        "media_keys" => ["key1"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 400)
      assert is_list(json["errors"])
    end

    test "returns error when location has invalid longitude", %{conn: conn} do
      params = %{
        "type" => "FOUND",
        "title" => "Test item",
        "location" => %{"lat" => 0, "lng" => 181},
        "media_keys" => ["key1"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 400)
      assert is_list(json["errors"])
    end

    test "returns error when media_keys is missing", %{conn: conn} do
      params = %{
        "type" => "LOST",
        "title" => "Lost item"
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Media keys must be an array"
    end

    test "returns error when media_keys is empty", %{conn: conn} do
      params = %{
        "type" => "LOST",
        "title" => "Lost item",
        "media_keys" => []
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Media keys must be an array"
    end

    test "returns error when media_keys has more than 10 items", %{conn: conn} do
      params = %{
        "type" => "LOST",
        "title" => "Lost item",
        "media_keys" => Enum.map(1..11, &"key#{&1}")
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Media keys must be an array of 1-10 items"
    end

    test "requires authentication", %{conn: conn} do
      conn = build_conn()

      params = %{
        "type" => "LOST",
        "title" => "Lost item",
        "media_keys" => ["key1"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 401)
      assert [error] = json["errors"]
      assert error["code"] == "unauthorized"
    end

    test "associates post with user's organization when user has org_id", %{conn: conn} do
      org = insert(:organization)
      user = insert(:user, org_id: org.id)

      conn = authenticate_as(build_conn(), user)

      params = %{
        "type" => "LOST",
        "title" => "Lost item",
        "media_keys" => ["key1"]
      }

      conn = post(conn, ~p"/api/v1/posts", params)

      assert json = json_response(conn, 201)
      assert json["data"]["org_id"] == org.id
    end
  end

  describe "GET /api/v1/posts/:id" do
    test "returns post when it exists", %{conn: conn} do
      post = insert(:post)

      conn = get(conn, ~p"/api/v1/posts/#{post.id}")

      assert json = json_response(conn, 200)
      assert json["data"]["id"] == post.id
      assert json["data"]["type"] == post.type
    end

    test "returns 404 when post does not exist", %{conn: conn} do
      conn = get(conn, ~p"/api/v1/posts/#{Ecto.UUID.generate()}")

      assert json = json_response(conn, 404)
      assert [error] = json["errors"]
      assert error["code"] == "not_found"
    end

    test "includes media assets in response", %{conn: conn} do
      post = insert(:post)
      _media = insert(:media_asset, post_id: post.id, kind: "photo")

      conn = get(conn, ~p"/api/v1/posts/#{post.id}")

      assert json = json_response(conn, 200)
      assert is_list(json["data"]["media"])
    end

    test "does not require authentication", %{conn: conn} do
      post = insert(:post)
      conn = build_conn()

      conn = get(conn, ~p"/api/v1/posts/#{post.id}")

      assert json_response(conn, 200)
    end
  end

  describe "GET /api/v1/posts" do
    setup do
      user = insert(:user)

      found_post =
        insert(:found_post,
          user_id: user.id,
          caption: "Found a wallet",
          status: "active"
        )

      lost_post =
        insert(:lost_post,
          user_id: user.id,
          caption: "Lost my keys",
          status: "active"
        )

      %{found: found_post, lost: lost_post, user: user}
    end

    test "searches FOUND posts", %{conn: conn, found: found_post} do
      conn = get(conn, ~p"/api/v1/posts", %{"type" => "FOUND"})

      assert json = json_response(conn, 200)
      assert is_list(json["data"])
      assert json["meta"]["total"] >= 1

      post_ids = Enum.map(json["data"], & &1["id"])
      assert found_post.id in post_ids
    end

    test "searches LOST posts", %{conn: conn, lost: lost_post} do
      conn = get(conn, ~p"/api/v1/posts", %{"type" => "LOST"})

      assert json = json_response(conn, 200)
      assert is_list(json["data"])

      post_ids = Enum.map(json["data"], & &1["id"])
      assert lost_post.id in post_ids
    end

    test "returns error when type is missing", %{conn: conn} do
      conn = get(conn, ~p"/api/v1/posts", %{})

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Type parameter is required"
    end

    test "returns error when type is invalid", %{conn: conn} do
      conn = get(conn, ~p"/api/v1/posts", %{"type" => "INVALID"})

      assert json = json_response(conn, 400)
      assert is_list(json["errors"])
    end

    test "includes pagination metadata", %{conn: conn} do
      conn = get(conn, ~p"/api/v1/posts", %{"type" => "FOUND"})

      assert json = json_response(conn, 200)
      assert json["meta"]["total"] >= 0
      assert json["meta"]["limit"] != nil
      assert json["meta"]["offset"] != nil
    end

    test "does not require authentication", %{conn: conn} do
      conn = build_conn()
      conn = get(conn, ~p"/api/v1/posts", %{"type" => "FOUND"})

      assert json_response(conn, 200)
    end
  end

  describe "PATCH /api/v1/posts/:id" do
    setup :register_and_log_in_user

    test "updates own post", %{conn: conn, user: user} do
      post = insert(:post, user_id: user.id)

      params = %{
        "caption" => "Updated caption"
      }

      conn = patch(conn, ~p"/api/v1/posts/#{post.id}", params)

      assert json = json_response(conn, 200)
      assert json["data"]["caption"] == "Updated caption"
    end

    test "updates post status", %{conn: conn, user: user} do
      post = insert(:post, user_id: user.id, status: "active")

      params = %{
        "status" => "resolved"
      }

      conn = patch(conn, ~p"/api/v1/posts/#{post.id}", params)

      assert json = json_response(conn, 200)
      assert json["data"]["status"] == "resolved"
    end

    test "returns error when trying to update another user's post", %{conn: conn} do
      other_user = insert(:user)
      post = insert(:post, user_id: other_user.id)

      params = %{"caption" => "Hacked"}

      conn = patch(conn, ~p"/api/v1/posts/#{post.id}", params)

      assert json = json_response(conn, 403)
      assert [error] = json["errors"]
      assert error["code"] == "forbidden"
    end

    test "returns 404 when post does not exist", %{conn: conn} do
      conn = patch(conn, ~p"/api/v1/posts/#{Ecto.UUID.generate()}", %{})

      assert json = json_response(conn, 404)
      assert [error] = json["errors"]
      assert error["code"] == "not_found"
    end

    test "requires authentication", %{conn: conn} do
      post = insert(:post)
      conn = build_conn()

      conn = patch(conn, ~p"/api/v1/posts/#{post.id}", %{"caption" => "Test"})

      assert json = json_response(conn, 401)
      assert [error] = json["errors"]
      assert error["code"] == "unauthorized"
    end
  end

  describe "DELETE /api/v1/posts/:id" do
    setup :register_and_log_in_user

    test "deletes own post", %{conn: conn, user: user} do
      post = insert(:post, user_id: user.id)

      conn = delete(conn, ~p"/api/v1/posts/#{post.id}")

      assert response(conn, 204)
      assert Posts.get_post(post.id) == nil
    end

    test "returns error when trying to delete another user's post", %{conn: conn} do
      other_user = insert(:user)
      post = insert(:post, user_id: other_user.id)

      conn = delete(conn, ~p"/api/v1/posts/#{post.id}")

      assert json = json_response(conn, 403)
      assert [error] = json["errors"]
      assert error["code"] == "forbidden"
    end

    test "returns 404 when post does not exist", %{conn: conn} do
      conn = delete(conn, ~p"/api/v1/posts/#{Ecto.UUID.generate()}")

      assert json = json_response(conn, 404)
    end

    test "requires authentication", %{conn: conn} do
      post = insert(:post)
      conn = build_conn()

      conn = delete(conn, ~p"/api/v1/posts/#{post.id}")

      assert json = json_response(conn, 401)
    end
  end

  describe "GET /api/v1/posts/:id/status" do
    test "returns post status", %{conn: conn} do
      post = insert(:post, status: "active")

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/status")

      assert json = json_response(conn, 200)
      assert json["data"]["id"] == post.id
      assert json["data"]["status"] == "active"
    end

    test "returns 404 when post does not exist", %{conn: conn} do
      conn = get(conn, ~p"/api/v1/posts/#{Ecto.UUID.generate()}/status")

      assert json = json_response(conn, 404)
    end
  end

  describe "POST /api/v1/posts/:id/contact" do
    setup :register_and_log_in_user

    test "sends contact email to post owner", %{conn: conn, user: sender} do
      owner = insert(:user, email: "owner@example.com")
      post = insert(:post, user_id: owner.id)

      params = %{
        "message" => "Hello, I think I found your item!"
      }

      conn = post(conn, ~p"/api/v1/posts/#{post.id}/contact", params)

      assert json = json_response(conn, 200)
      assert json["data"]["message"] =~ "sent to the post owner"

      # Verify Oban job was enqueued
      assert_enqueued(
        worker: FindlyNow.Application.Mailers.Workers.ContactOwnerWorker,
        args: %{post_id: post.id, sender_id: sender.id, message: params["message"]}
      )
    end

    test "returns error when message is missing", %{conn: conn} do
      post = insert(:post)

      conn = post(conn, ~p"/api/v1/posts/#{post.id}/contact", %{})

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Message is required"
    end

    test "returns error when trying to contact own post", %{conn: conn, user: user} do
      post = insert(:post, user_id: user.id)

      params = %{"message" => "Test"}

      conn = post(conn, ~p"/api/v1/posts/#{post.id}/contact", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Cannot contact own post"
    end

    test "returns 404 when post does not exist", %{conn: conn} do
      params = %{"message" => "Test"}

      conn = post(conn, ~p"/api/v1/posts/#{Ecto.UUID.generate()}/contact", params)

      assert json = json_response(conn, 404)
    end

    test "requires authentication", %{conn: conn} do
      post = insert(:post)
      conn = build_conn()

      params = %{"message" => "Test"}

      conn = post(conn, ~p"/api/v1/posts/#{post.id}/contact", params)

      assert json = json_response(conn, 401)
    end
  end

end
