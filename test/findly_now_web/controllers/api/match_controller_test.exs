defmodule FindlyNowWeb.API.MatchControllerTest do
  use FindlyNowWeb.ConnCase, async: true

  alias FindlyNow.Matching

  describe "GET /api/v1/posts/:id/matches" do
    setup :register_and_log_in_user

    test "returns matches for own post", %{conn: conn, user: user} do
      post = insert(:found_post, user_id: user.id)
      lost_post = insert(:lost_post)

      match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id)

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 200)
      assert is_list(json["data"])
      assert length(json["data"]) == 1

      match_data = List.first(json["data"])
      assert match_data["id"] == match.id
      assert match_data["score"] == match.score
      assert match_data["status"] == match.status
      assert is_list(match_data["reasons"])
      assert match_data["candidate_post"]["id"] == lost_post.id
    end

    test "returns empty list when post has no matches", %{conn: conn, user: user} do
      post = insert(:post, user_id: user.id)

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 200)
      assert json["data"] == []
    end

    test "returns error when trying to view matches for another user's post", %{conn: conn} do
      other_user = insert(:user)
      post = insert(:post, user_id: other_user.id)

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 403)
      assert [error] = json["errors"]
      assert error["code"] == "forbidden"
    end

    test "allows org staff to view matches for org posts", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "staff")

      # Create post by another user in same org
      other_user = insert(:user, org_id: org.id)
      post = insert(:post, user_id: other_user.id, org_id: org.id)
      lost_post = insert(:lost_post)
      _match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id)

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 200)
      assert is_list(json["data"])
    end

    test "allows org_admin to view matches for org posts", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")

      other_user = insert(:user, org_id: org.id)
      post = insert(:post, user_id: other_user.id, org_id: org.id)
      lost_post = insert(:lost_post)
      _match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id)

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 200)
      assert is_list(json["data"])
    end

    test "returns 404 when post does not exist", %{conn: conn} do
      conn = get(conn, ~p"/api/v1/posts/#{Ecto.UUID.generate()}/matches")

      assert json = json_response(conn, 404)
      assert [error] = json["errors"]
      assert error["code"] == "not_found"
    end

    test "requires authentication", %{conn: conn} do
      post = insert(:post)
      conn = build_conn()

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 401)
      assert [error] = json["errors"]
      assert error["code"] == "unauthorized"
    end

    test "includes match details in response", %{conn: conn, user: user} do
      post = insert(:found_post, user_id: user.id)
      lost_post = insert(:lost_post, caption: "Lost my wallet")

      match =
        insert(:match,
          post_id: post.id,
          candidate_post_id: lost_post.id,
          score: 85,
          reasons: ["Similar description", "Close location"],
          status: "pending"
        )

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 200)
      match_data = List.first(json["data"])

      assert match_data["score"] == 85
      assert match_data["reasons"] == ["Similar description", "Close location"]
      assert match_data["status"] == "pending"
      assert match_data["candidate_post"]["caption"] == "Lost my wallet"
    end
  end

  describe "POST /api/v1/matches/:id/confirm" do
    setup :register_and_log_in_user

    test "confirms match when user owns the post", %{conn: conn, user: user} do
      post = insert(:found_post, user_id: user.id)
      lost_post = insert(:lost_post)
      match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id, status: "pending")

      conn = post(conn, ~p"/api/v1/matches/#{match.id}/confirm")

      assert json = json_response(conn, 200)
      assert json["data"]["id"] == match.id
      assert json["data"]["status"] == "confirmed"

      # Verify match was actually confirmed
      updated_match = Matching.get_match(match.id)
      assert updated_match.status == "confirmed"
      assert updated_match.confirmed_by_user_id == user.id
    end

    test "returns error when trying to confirm another user's match", %{conn: conn} do
      other_user = insert(:user)
      post = insert(:post, user_id: other_user.id)
      lost_post = insert(:lost_post)
      match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id)

      conn = post(conn, ~p"/api/v1/matches/#{match.id}/confirm")

      assert json = json_response(conn, 403)
      assert [error] = json["errors"]
      assert error["code"] == "forbidden"
    end

    test "allows org staff to confirm matches for org posts", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "staff")

      other_user = insert(:user, org_id: org.id)
      post = insert(:post, user_id: other_user.id, org_id: org.id)
      lost_post = insert(:lost_post)
      match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id)

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = post(conn, ~p"/api/v1/matches/#{match.id}/confirm")

      assert json = json_response(conn, 200)
      assert json["data"]["status"] == "confirmed"
    end

    test "returns 404 when match does not exist", %{conn: conn} do
      conn = post(conn, ~p"/api/v1/matches/#{Ecto.UUID.generate()}/confirm")

      assert json = json_response(conn, 404)
      assert [error] = json["errors"]
      assert error["code"] == "not_found"
    end

    test "requires authentication", %{conn: conn} do
      match = insert(:match)
      conn = build_conn()

      conn = post(conn, ~p"/api/v1/matches/#{match.id}/confirm")

      assert json = json_response(conn, 401)
    end
  end

  describe "POST /api/v1/matches/:id/reject" do
    setup :register_and_log_in_user

    test "rejects match when user owns the post", %{conn: conn, user: user} do
      post = insert(:found_post, user_id: user.id)
      lost_post = insert(:lost_post)
      match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id, status: "pending")

      conn = post(conn, ~p"/api/v1/matches/#{match.id}/reject")

      assert json = json_response(conn, 200)
      assert json["data"]["id"] == match.id
      assert json["data"]["status"] == "rejected"

      # Verify match was actually rejected
      updated_match = Matching.get_match(match.id)
      assert updated_match.status == "rejected"
    end

    test "returns error when trying to reject another user's match", %{conn: conn} do
      other_user = insert(:user)
      post = insert(:post, user_id: other_user.id)
      lost_post = insert(:lost_post)
      match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id)

      conn = post(conn, ~p"/api/v1/matches/#{match.id}/reject")

      assert json = json_response(conn, 403)
      assert [error] = json["errors"]
      assert error["code"] == "forbidden"
    end

    test "allows org staff to reject matches for org posts", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "staff")

      other_user = insert(:user, org_id: org.id)
      post = insert(:post, user_id: other_user.id, org_id: org.id)
      lost_post = insert(:lost_post)
      match = insert(:match, post_id: post.id, candidate_post_id: lost_post.id)

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = post(conn, ~p"/api/v1/matches/#{match.id}/reject")

      assert json = json_response(conn, 200)
      assert json["data"]["status"] == "rejected"
    end

    test "returns 404 when match does not exist", %{conn: conn} do
      conn = post(conn, ~p"/api/v1/matches/#{Ecto.UUID.generate()}/reject")

      assert json = json_response(conn, 404)
    end

    test "requires authentication", %{conn: conn} do
      match = insert(:match)
      conn = build_conn()

      conn = post(conn, ~p"/api/v1/matches/#{match.id}/reject")

      assert json = json_response(conn, 401)
    end
  end

  describe "authorization logic" do
    setup :register_and_log_in_user

    test "user can access own post's matches", %{conn: conn, user: user} do
      post = insert(:post, user_id: user.id)
      _match = insert(:match, post_id: post.id)

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json_response(conn, 200)
    end

    test "org staff can access org post's matches", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "staff")

      other_user = insert(:user, org_id: org.id)
      post = insert(:post, user_id: other_user.id, org_id: org.id)
      _match = insert(:match, post_id: post.id)

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json_response(conn, 200)
    end

    test "regular user in org cannot access org post's matches", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.update_user(user, %{org_id: org.id, role: "user"})

      other_user = insert(:user, org_id: org.id)
      post = insert(:post, user_id: other_user.id, org_id: org.id)

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 403)
      assert [error] = json["errors"]
      assert error["code"] == "forbidden"
    end

    test "user from different org cannot access post's matches", %{conn: conn, user: user} do
      org1 = insert(:organization)
      org2 = insert(:organization)

      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org1.id, "staff")

      other_user = insert(:user, org_id: org2.id)
      post = insert(:post, user_id: other_user.id, org_id: org2.id)

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = get(conn, ~p"/api/v1/posts/#{post.id}/matches")

      assert json = json_response(conn, 403)
    end
  end
end
