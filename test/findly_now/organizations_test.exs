defmodule FindlyNow.OrganizationsTest do
  use FindlyNow.DataCase, async: true

  alias FindlyNow.{Organizations, Accounts}
  alias FindlyNow.Domain.Organizations.Organization

  describe "get_org/1" do
    test "returns the organization when it exists" do
      org = insert(:organization)
      assert Organizations.get_org(org.id) == org
    end

    test "returns nil when organization does not exist" do
      assert Organizations.get_org(Ecto.UUID.generate()) == nil
    end
  end

  describe "get_org_by_slug/1" do
    test "returns the organization when slug exists" do
      org = insert(:organization, slug: "test-org")
      assert Organizations.get_org_by_slug("test-org") == org
    end

    test "returns nil when slug does not exist" do
      assert Organizations.get_org_by_slug("nonexistent") == nil
    end
  end

  describe "create_org/2" do
    test "creates organization and assigns creator as org_admin" do
      user = insert(:user, role: "user")

      attrs = %{
        name: "Test Organization",
        slug: "test-org",
        plan: "free"
      }

      assert {:ok, %Organization{} = org} = Organizations.create_org(attrs, user.id)
      assert org.name == "Test Organization"
      assert org.slug == "test-org"
      assert org.plan == "free"

      # Verify user was updated to org_admin
      updated_user = Accounts.get_user(user.id)
      assert updated_user.org_id == org.id
      assert updated_user.role == "org_admin"
    end

    test "returns error when name is missing" do
      user = insert(:user)
      attrs = %{slug: "test-org"}

      assert {:error, changeset} = Organizations.create_org(attrs, user.id)
      assert "can't be blank" in errors_on(changeset).name
    end

    test "returns error when slug is missing" do
      user = insert(:user)
      attrs = %{name: "Test Organization"}

      assert {:error, changeset} = Organizations.create_org(attrs, user.id)
      assert "can't be blank" in errors_on(changeset).slug
    end

    test "returns error when name is too short" do
      user = insert(:user)
      attrs = %{name: "A", slug: "test-org"}

      assert {:error, changeset} = Organizations.create_org(attrs, user.id)
      assert "should be at least 2 character(s)" in errors_on(changeset).name
    end

    test "returns error when name is too long" do
      user = insert(:user)
      attrs = %{name: String.duplicate("a", 101), slug: "test-org"}

      assert {:error, changeset} = Organizations.create_org(attrs, user.id)
      assert "should be at most 100 character(s)" in errors_on(changeset).name
    end

    test "returns error when slug format is invalid" do
      user = insert(:user)
      attrs = %{name: "Test Org", slug: "Test Org!"}

      assert {:error, changeset} = Organizations.create_org(attrs, user.id)
      assert "must be lowercase alphanumeric with hyphens" in errors_on(changeset).slug
    end

    test "returns error when slug already exists" do
      insert(:organization, slug: "duplicate-slug")
      user = insert(:user)
      attrs = %{name: "Another Org", slug: "duplicate-slug"}

      assert {:error, changeset} = Organizations.create_org(attrs, user.id)
      assert "has already been taken" in errors_on(changeset).slug
    end

    test "accepts valid plan values: free, pro" do
      user1 = insert(:user, email: "user1@example.com")
      user2 = insert(:user, email: "user2@example.com")

      assert {:ok, org1} =
               Organizations.create_org(%{name: "Org 1", slug: "org-1", plan: "free"}, user1.id)

      assert org1.plan == "free"

      assert {:ok, org2} =
               Organizations.create_org(%{name: "Org 2", slug: "org-2", plan: "pro"}, user2.id)

      assert org2.plan == "pro"
    end

    test "returns error when plan is invalid" do
      user = insert(:user)
      attrs = %{name: "Test Org", slug: "test-org", plan: "enterprise"}

      assert {:error, changeset} = Organizations.create_org(attrs, user.id)
      assert "is invalid" in errors_on(changeset).plan
    end
  end

  describe "update_org/2" do
    test "updates organization with valid attributes" do
      org = insert(:organization)
      attrs = %{name: "Updated Name"}

      assert {:ok, %Organization{} = updated_org} = Organizations.update_org(org, attrs)
      assert updated_org.name == "Updated Name"
      assert updated_org.id == org.id
    end

    test "updates organization slug" do
      org = insert(:organization, slug: "old-slug")
      attrs = %{slug: "new-slug"}

      assert {:ok, %Organization{} = updated_org} = Organizations.update_org(org, attrs)
      assert updated_org.slug == "new-slug"
    end

    test "updates organization plan" do
      org = insert(:organization, plan: "free")
      attrs = %{plan: "pro"}

      assert {:ok, %Organization{} = updated_org} = Organizations.update_org(org, attrs)
      assert updated_org.plan == "pro"
    end

    test "updates organization logo_url" do
      org = insert(:organization)
      attrs = %{logo_url: "https://example.com/logo.png"}

      assert {:ok, %Organization{} = updated_org} = Organizations.update_org(org, attrs)
      assert updated_org.logo_url == "https://example.com/logo.png"
    end

    test "returns error when slug is already taken" do
      _existing_org = insert(:organization, slug: "taken-slug")
      org = insert(:organization, slug: "original-slug")

      assert {:error, changeset} = Organizations.update_org(org, %{slug: "taken-slug"})
      assert "has already been taken" in errors_on(changeset).slug
    end

    test "returns error when slug format is invalid" do
      org = insert(:organization)

      assert {:error, changeset} = Organizations.update_org(org, %{slug: "Invalid Slug!"})
      assert "must be lowercase alphanumeric with hyphens" in errors_on(changeset).slug
    end
  end

  describe "change_org/2" do
    test "returns a changeset for tracking changes" do
      org = insert(:organization)
      changeset = Organizations.change_org(org)

      assert %Ecto.Changeset{} = changeset
      assert changeset.data == org
    end

    test "returns a changeset with attributes" do
      org = insert(:organization)
      attrs = %{name: "New Name"}
      changeset = Organizations.change_org(org, attrs)

      assert %Ecto.Changeset{} = changeset
      assert changeset.changes.name == "New Name"
    end

    test "validates attributes in changeset" do
      org = insert(:organization)
      attrs = %{slug: "Invalid!"}
      changeset = Organizations.change_org(org, attrs)

      refute changeset.valid?
    end
  end

  describe "is_org_admin?/2" do
    test "returns true when user is org_admin of the organization" do
      org = insert(:organization)
      user = insert(:user, org_id: org.id, role: "org_admin")

      assert Organizations.is_org_admin?(user.id, org.id) == true
    end

    test "returns false when user is staff but not admin" do
      org = insert(:organization)
      user = insert(:user, org_id: org.id, role: "staff")

      assert Organizations.is_org_admin?(user.id, org.id) == false
    end

    test "returns false when user belongs to different organization" do
      org1 = insert(:organization)
      org2 = insert(:organization)
      user = insert(:user, org_id: org1.id, role: "org_admin")

      assert Organizations.is_org_admin?(user.id, org2.id) == false
    end

    test "returns false when user does not exist" do
      org = insert(:organization)
      assert Organizations.is_org_admin?(Ecto.UUID.generate(), org.id) == false
    end

    test "returns false when user has no org_id" do
      org = insert(:organization)
      user = insert(:user, org_id: nil, role: "user")

      assert Organizations.is_org_admin?(user.id, org.id) == false
    end
  end

  describe "is_org_member?/2" do
    test "returns true when user is org_admin" do
      org = insert(:organization)
      user = insert(:user, org_id: org.id, role: "org_admin")

      assert Organizations.is_org_member?(user.id, org.id) == true
    end

    test "returns true when user is staff" do
      org = insert(:organization)
      user = insert(:user, org_id: org.id, role: "staff")

      assert Organizations.is_org_member?(user.id, org.id) == true
    end

    test "returns false when user is regular user (not staff or admin)" do
      org = insert(:organization)
      user = insert(:user, org_id: org.id, role: "user")

      assert Organizations.is_org_member?(user.id, org.id) == false
    end

    test "returns false when user belongs to different organization" do
      org1 = insert(:organization)
      org2 = insert(:organization)
      user = insert(:user, org_id: org1.id, role: "staff")

      assert Organizations.is_org_member?(user.id, org2.id) == false
    end

    test "returns false when user does not exist" do
      org = insert(:organization)
      assert Organizations.is_org_member?(Ecto.UUID.generate(), org.id) == false
    end
  end

  describe "list_org_staff/1" do
    test "returns all staff and admin users in organization" do
      org = insert(:organization)
      staff = insert(:user, org_id: org.id, role: "staff")
      admin = insert(:user, org_id: org.id, role: "org_admin")
      _regular_user = insert(:user, org_id: org.id, role: "user")
      _other_org_staff = insert(:user, role: "staff")

      staff_list = Organizations.list_org_staff(org.id)

      assert length(staff_list) == 2
      assert staff in staff_list
      assert admin in staff_list
    end

    test "returns empty list when organization has no staff" do
      org = insert(:organization)
      assert Organizations.list_org_staff(org.id) == []
    end
  end
end
