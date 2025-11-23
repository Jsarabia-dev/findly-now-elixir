defmodule FindlyNowWeb.API.OrganizationController do
  use FindlyNowWeb, :controller

  alias FindlyNow.{Organizations, Posts}

  @doc """
  POST /api/v1/organizations
  Creates a new organization.
  """
  def create(conn, params) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, attrs} <- validate_org_params(params),
         {:ok, org} <- Organizations.create_org(attrs, user.id) do
      conn
      |> put_status(:created)
      |> json(%{data: serialize_organization(org)})
    else
      {:error, :unauthorized} ->
        unauthorized_response(conn)

      {:error, %Ecto.Changeset{} = changeset} ->
        validation_error_response(conn, changeset)

      {:error, reason} ->
        bad_request_response(conn, reason)
    end
  end

  @doc """
  GET /api/v1/organizations/:id
  Gets an organization by ID.
  """
  def show(conn, %{"id" => id}) do
    case Organizations.get_org(id) do
      nil ->
        not_found_response(conn)

      org ->
        conn
        |> json(%{data: serialize_organization(org)})
    end
  end

  @doc """
  PATCH /api/v1/organizations/:id
  Updates an organization.
  """
  def update(conn, %{"id" => id} = params) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, org} <- get_org_with_admin_auth(id, user),
         {:ok, updated_org} <- Organizations.update_org(org, params) do
      conn
      |> json(%{data: serialize_organization(updated_org)})
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :not_found} -> not_found_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
      {:error, %Ecto.Changeset{} = changeset} -> validation_error_response(conn, changeset)
    end
  end

  @doc """
  DELETE /api/v1/organizations/:id
  Deletes an organization.
  """
  def delete(conn, %{"id" => id}) do
    with {:ok, user} <- get_current_user(conn),
         {:ok, org} <- get_org_with_admin_auth(id, user),
         {:ok, _deleted_org} <- Organizations.delete_org(org) do
      conn
      |> put_status(:no_content)
      |> send_resp(204, "")
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :not_found} -> not_found_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
    end
  end

  @doc """
  POST /api/v1/organizations/:id/invites
  Creates an invitation for a staff member.
  """
  def create_invite(conn, %{"organization_id" => org_id} = params) do
    with {:ok, user} <- get_current_user(conn),
         :ok <- verify_org_admin(user, org_id),
         {:ok, email} <- validate_email(params["email"]),
         {:ok, role} <- validate_role(params["role"]),
         {:ok, invite} <- Organizations.invite_staff(org_id, email, role) do
      conn
      |> put_status(:created)
      |> json(%{data: serialize_invite(invite)})
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
      {:error, :invalid_email} -> bad_request_response(conn, "Invalid email address")
      {:error, :invalid_role} -> bad_request_response(conn, "Role must be 'staff' or 'org_admin'")
      {:error, %Ecto.Changeset{} = changeset} -> validation_error_response(conn, changeset)
    end
  end

  @doc """
  POST /api/v1/organizations/invites/accept
  Accepts an organization invitation.
  """
  def accept_invite(conn, %{"token" => token}) do
    case Organizations.accept_invite(token) do
      {:ok, invite} ->
        org = Organizations.get_org(invite.org_id)

        conn
        |> json(%{
          data: %{
            message: "Invitation accepted successfully",
            organization: serialize_organization(org)
          }
        })

      {:error, :invalid_token} ->
        bad_request_response(conn, "Invalid invitation token")

      {:error, :invite_already_used} ->
        bad_request_response(conn, "This invitation has already been used")

      {:error, :invite_expired} ->
        bad_request_response(conn, "This invitation has expired")

      {:error, reason} ->
        bad_request_response(conn, "Failed to accept invitation: #{inspect(reason)}")
    end
  end

  def accept_invite(conn, _params) do
    bad_request_response(conn, "Token is required")
  end

  @doc """
  GET /api/v1/organizations/:id/posts
  Gets the organization's post feed.
  """
  def posts(conn, %{"organization_id" => org_id} = params) do
    with {:ok, user} <- get_current_user(conn),
         :ok <- verify_org_member(user, org_id) do
      # Build search params
      search_params = %{
        org_id: org_id,
        status: params["status"],
        type: params["type"],
        limit: min(params["limit"] || 20, 100),
        offset: params["offset"] || 0
      }

      posts = Posts.list_org_posts(org_id, search_params)
      total = Posts.count_org_posts(org_id, search_params)

      serialized_posts =
        Enum.map(posts, fn post ->
          serialize_post_summary(post)
        end)

      conn
      |> json(%{
        data: serialized_posts,
        meta: %{
          total: total,
          limit: search_params.limit,
          offset: search_params.offset
        }
      })
    else
      {:error, :unauthorized} -> unauthorized_response(conn)
      {:error, :forbidden} -> forbidden_response(conn)
    end
  end

  # Private helper functions

  defp validate_org_params(params) do
    case params do
      %{"name" => name, "slug" => slug} when is_binary(name) and is_binary(slug) ->
        {:ok,
         %{
           name: name,
           slug: slug,
           logo_url: params["logo_url"],
           plan: params["plan"] || "free"
         }}

      _ ->
        {:error, "Name and slug are required"}
    end
  end

  defp validate_email(email) when is_binary(email) do
    if String.match?(email, ~r/^[^\s]+@[^\s]+$/) do
      {:ok, email}
    else
      {:error, :invalid_email}
    end
  end

  defp validate_email(_), do: {:error, :invalid_email}

  defp validate_role(role) when role in ["staff", "org_admin"], do: {:ok, role}
  defp validate_role(_), do: {:error, :invalid_role}

  defp get_org_with_admin_auth(org_id, user) do
    case Organizations.get_org(org_id) do
      nil ->
        {:error, :not_found}

      org ->
        if Organizations.is_org_admin?(user.id, org.id) do
          {:ok, org}
        else
          {:error, :forbidden}
        end
    end
  end

  defp verify_org_admin(user, org_id) do
    if Organizations.is_org_admin?(user.id, org_id) do
      :ok
    else
      {:error, :forbidden}
    end
  end

  defp verify_org_member(user, org_id) do
    if Organizations.is_org_member?(user.id, org_id) do
      :ok
    else
      {:error, :forbidden}
    end
  end

  defp serialize_organization(org) do
    %{
      id: org.id,
      name: org.name,
      slug: org.slug,
      logo_url: org.logo_url,
      plan: org.plan,
      inserted_at: org.inserted_at,
      updated_at: org.updated_at
    }
  end

  defp serialize_invite(invite) do
    %{
      id: invite.id,
      email: invite.email,
      role: invite.role,
      status: invite.status,
      expires_at: invite.expires_at,
      inserted_at: invite.inserted_at
    }
  end

  defp serialize_post_summary(post) do
    %{
      id: post.id,
      type: post.type,
      status: post.status,
      caption: post.caption,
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
end
