defmodule FindlyNowWeb.API.OrganizationControllerTest do
  use FindlyNowWeb.ConnCase, async: true

  import Oban.Testing

  alias FindlyNow.Organizations

  describe "POST /api/v1/organizations" do
    setup :register_and_log_in_user

    test "creates organization and makes user org_admin", %{conn: conn, user: user} do
      params = %{
        "name" => "Test Library",
        "slug" => "test-library"
      }

      conn = post(conn, ~p"/api/v1/organizations", params)

      assert json = json_response(conn, 201)
      assert json["data"]["name"] == "Test Library"
      assert json["data"]["slug"] == "test-library"
      assert json["data"]["plan"] == "free"

      # Verify user became org_admin
      updated_user = FindlyNow.Accounts.get_user(user.id)
      assert updated_user.role == "org_admin"
      assert updated_user.org_id == json["data"]["id"]
    end

    test "creates organization with custom plan", %{conn: conn} do
      params = %{
        "name" => "Pro Library",
        "slug" => "pro-library",
        "plan" => "pro"
      }

      conn = post(conn, ~p"/api/v1/organizations", params)

      assert json = json_response(conn, 201)
      assert json["data"]["plan"] == "pro"
    end

    test "creates organization with logo URL", %{conn: conn} do
      params = %{
        "name" => "Test Org",
        "slug" => "test-org",
        "logo_url" => "https://example.com/logo.png"
      }

      conn = post(conn, ~p"/api/v1/organizations", params)

      assert json = json_response(conn, 201)
      assert json["data"]["logo_url"] == "https://example.com/logo.png"
    end

    test "returns error when name is missing", %{conn: conn} do
      params = %{"slug" => "test-slug"}

      conn = post(conn, ~p"/api/v1/organizations", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Name and slug are required"
    end

    test "returns error when slug is missing", %{conn: conn} do
      params = %{"name" => "Test Org"}

      conn = post(conn, ~p"/api/v1/organizations", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
    end

    test "returns error when slug already exists", %{conn: conn} do
      insert(:organization, slug: "duplicate-slug")

      params = %{
        "name" => "Another Org",
        "slug" => "duplicate-slug"
      }

      conn = post(conn, ~p"/api/v1/organizations", params)

      assert json = json_response(conn, 422)
      assert is_list(json["errors"])
    end

    test "requires authentication", %{conn: conn} do
      conn = build_conn()

      params = %{
        "name" => "Test Org",
        "slug" => "test-org"
      }

      conn = post(conn, ~p"/api/v1/organizations", params)

      assert json = json_response(conn, 401)
      assert [error] = json["errors"]
      assert error["code"] == "unauthorized"
    end
  end

  describe "GET /api/v1/organizations/:id" do
    test "returns organization when it exists", %{conn: conn} do
      org = insert(:organization)

      conn = get(conn, ~p"/api/v1/organizations/#{org.id}")

      assert json = json_response(conn, 200)
      assert json["data"]["id"] == org.id
      assert json["data"]["name"] == org.name
      assert json["data"]["slug"] == org.slug
    end

    test "returns 404 when organization does not exist", %{conn: conn} do
      conn = get(conn, ~p"/api/v1/organizations/#{Ecto.UUID.generate()}")

      assert json = json_response(conn, 404)
      assert [error] = json["errors"]
      assert error["code"] == "not_found"
    end

    test "does not require authentication", %{conn: conn} do
      org = insert(:organization)
      conn = build_conn()

      conn = get(conn, ~p"/api/v1/organizations/#{org.id}")

      assert json_response(conn, 200)
    end
  end

  describe "PATCH /api/v1/organizations/:id" do
    setup :register_and_log_in_user

    test "updates organization when user is org_admin", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      params = %{"name" => "Updated Name"}

      conn = patch(conn, ~p"/api/v1/organizations/#{org.id}", params)

      assert json = json_response(conn, 200)
      assert json["data"]["name"] == "Updated Name"
    end

    test "updates organization slug", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      params = %{"slug" => "new-slug"}

      conn = patch(conn, ~p"/api/v1/organizations/#{org.id}", params)

      assert json = json_response(conn, 200)
      assert json["data"]["slug"] == "new-slug"
    end

    test "returns error when user is not org_admin", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "staff")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      params = %{"name" => "Hacked"}

      conn = patch(conn, ~p"/api/v1/organizations/#{org.id}", params)

      assert json = json_response(conn, 403)
      assert [error] = json["errors"]
      assert error["code"] == "forbidden"
    end

    test "returns error when user does not belong to org", %{conn: conn} do
      org = insert(:organization)

      params = %{"name" => "Hacked"}

      conn = patch(conn, ~p"/api/v1/organizations/#{org.id}", params)

      assert json = json_response(conn, 403)
    end

    test "requires authentication", %{conn: conn} do
      org = insert(:organization)
      conn = build_conn()

      params = %{"name" => "Updated"}

      conn = patch(conn, ~p"/api/v1/organizations/#{org.id}", params)

      assert json = json_response(conn, 401)
    end
  end

  describe "DELETE /api/v1/organizations/:id" do
    setup :register_and_log_in_user

    test "deletes organization when user is org_admin", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = delete(conn, ~p"/api/v1/organizations/#{org.id}")

      assert response(conn, 204)
    end

    test "returns error when user is not org_admin", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "staff")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      conn = delete(conn, ~p"/api/v1/organizations/#{org.id}")

      assert json = json_response(conn, 403)
    end

    test "requires authentication", %{conn: conn} do
      org = insert(:organization)
      conn = build_conn()

      conn = delete(conn, ~p"/api/v1/organizations/#{org.id}")

      assert json = json_response(conn, 401)
    end
  end

  describe "POST /api/v1/organizations/:id/invites" do
    setup :register_and_log_in_user

    test "creates invite when user is org_admin", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      params = %{
        "email" => "newstaff@example.com",
        "role" => "staff"
      }

      conn = post(conn, ~p"/api/v1/organizations/#{org.id}/invites", params)

      assert json = json_response(conn, 201)
      assert json["data"]["email"] == "newstaff@example.com"
      assert json["data"]["role"] == "staff"

      # Verify Oban job was enqueued to send invite email
      assert_enqueued(
        worker: FindlyNow.Application.Mailers.Workers.SendOrgInviteWorker,
        args: %{invite_id: json["data"]["id"]}
      )
    end

    test "creates org_admin invite", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      params = %{
        "email" => "admin@example.com",
        "role" => "org_admin"
      }

      conn = post(conn, ~p"/api/v1/organizations/#{org.id}/invites", params)

      assert json = json_response(conn, 201)
      assert json["data"]["role"] == "org_admin"

      # Verify Oban job was enqueued to send invite email
      assert_enqueued(
        worker: FindlyNow.Application.Mailers.Workers.SendOrgInviteWorker,
        args: %{invite_id: json["data"]["id"]}
      )
    end

    test "returns error when email is invalid", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      params = %{
        "email" => "invalid-email",
        "role" => "staff"
      }

      conn = post(conn, ~p"/api/v1/organizations/#{org.id}/invites", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Invalid email"
    end

    test "returns error when role is invalid", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "org_admin")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      params = %{
        "email" => "test@example.com",
        "role" => "invalid_role"
      }

      conn = post(conn, ~p"/api/v1/organizations/#{org.id}/invites", params)

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Role must be"
    end

    test "returns error when user is not org_admin", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "staff")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      params = %{
        "email" => "test@example.com",
        "role" => "staff"
      }

      conn = post(conn, ~p"/api/v1/organizations/#{org.id}/invites", params)

      assert json = json_response(conn, 403)
    end

    test "requires authentication", %{conn: conn} do
      org = insert(:organization)
      conn = build_conn()

      params = %{
        "email" => "test@example.com",
        "role" => "staff"
      }

      conn = post(conn, ~p"/api/v1/organizations/#{org.id}/invites", params)

      assert json = json_response(conn, 401)
    end
  end

  describe "GET /api/v1/organizations/:id/posts" do
    setup :register_and_log_in_user

    test "returns org posts when user is org member", %{conn: conn, user: user} do
      org = insert(:organization)
      {:ok, _} = FindlyNow.Accounts.assign_user_to_org(user, org.id, "staff")

      conn = authenticate_as(build_conn(), FindlyNow.Accounts.get_user(user.id))

      _post1 = insert(:post, user_id: user.id, org_id: org.id)
      _post2 = insert(:post, user_id: user.id, org_id: org.id)

      conn = get(conn, ~p"/api/v1/organizations/#{org.id}/posts")

      assert json = json_response(conn, 200)
      assert is_list(json["data"])
      assert json["meta"]["total"] >= 2
    end

    test "returns error when user is not org member", %{conn: conn} do
      org = insert(:organization)

      conn = get(conn, ~p"/api/v1/organizations/#{org.id}/posts")

      assert json = json_response(conn, 403)
    end

    test "requires authentication", %{conn: conn} do
      org = insert(:organization)
      conn = build_conn()

      conn = get(conn, ~p"/api/v1/organizations/#{org.id}/posts")

      assert json = json_response(conn, 401)
    end
  end
end
