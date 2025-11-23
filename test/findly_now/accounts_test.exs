defmodule FindlyNow.AccountsTest do
  use FindlyNow.DataCase, async: true

  alias FindlyNow.Accounts
  alias FindlyNow.Domain.Accounts.User

  describe "get_user/1" do
    test "returns the user when it exists" do
      user = insert(:user)
      assert Accounts.get_user(user.id) == user
    end

    test "returns nil when user does not exist" do
      assert Accounts.get_user(Ecto.UUID.generate()) == nil
    end
  end

  describe "get_user_by_email/1" do
    test "returns the user when email exists" do
      user = insert(:user, email: "test@example.com")
      assert Accounts.get_user_by_email("test@example.com") == user
    end

    test "returns the user case-insensitively" do
      user = insert(:user, email: "test@example.com")
      assert Accounts.get_user_by_email("TEST@EXAMPLE.COM") == user
    end

    test "returns nil when email does not exist" do
      assert Accounts.get_user_by_email("nonexistent@example.com") == nil
    end
  end

  describe "list_org_users/1" do
    test "returns all users in an organization" do
      org = insert(:organization)
      user1 = insert(:user, org_id: org.id)
      user2 = insert(:user, org_id: org.id)
      _other_user = insert(:user)

      users = Accounts.list_org_users(org.id)

      assert length(users) == 2
      assert user1 in users
      assert user2 in users
    end

    test "returns empty list when organization has no users" do
      org = insert(:organization)
      assert Accounts.list_org_users(org.id) == []
    end
  end

  describe "create_user/1" do
    test "creates a user with valid attributes" do
      attrs = %{
        email: "newuser@example.com",
        display_name: "New User",
        role: "user"
      }

      assert {:ok, %User{} = user} = Accounts.create_user(attrs)
      assert user.email == "newuser@example.com"
      assert user.display_name == "New User"
      assert user.role == "user"
    end

    test "creates a user with only email (minimal valid attributes)" do
      attrs = %{email: "minimal@example.com"}

      assert {:ok, %User{} = user} = Accounts.create_user(attrs)
      assert user.email == "minimal@example.com"
      assert user.role == "user"
    end

    test "returns error when email is missing" do
      attrs = %{display_name: "No Email"}

      assert {:error, changeset} = Accounts.create_user(attrs)
      assert "can't be blank" in errors_on(changeset).email
    end

    test "returns error when email is invalid" do
      attrs = %{email: "invalid-email"}

      assert {:error, changeset} = Accounts.create_user(attrs)
      assert "must be a valid email" in errors_on(changeset).email
    end

    test "returns error when email already exists" do
      insert(:user, email: "duplicate@example.com")
      attrs = %{email: "duplicate@example.com"}

      assert {:error, changeset} = Accounts.create_user(attrs)
      assert "has already been taken" in errors_on(changeset).email
    end

    test "returns error when role is invalid" do
      attrs = %{email: "test@example.com", role: "invalid_role"}

      assert {:error, changeset} = Accounts.create_user(attrs)
      assert "is invalid" in errors_on(changeset).role
    end

    test "accepts valid roles: user, staff, org_admin" do
      assert {:ok, user1} = Accounts.create_user(%{email: "user@example.com", role: "user"})
      assert user1.role == "user"

      assert {:ok, user2} = Accounts.create_user(%{email: "staff@example.com", role: "staff"})
      assert user2.role == "staff"

      assert {:ok, user3} =
               Accounts.create_user(%{email: "admin@example.com", role: "org_admin"})

      assert user3.role == "org_admin"
    end

    test "returns error when display_name is too long" do
      attrs = %{email: "test@example.com", display_name: String.duplicate("a", 101)}

      assert {:error, changeset} = Accounts.create_user(attrs)
      assert "should be at most 100 character(s)" in errors_on(changeset).display_name
    end
  end

  describe "update_user/2" do
    test "updates user with valid attributes" do
      user = insert(:user)
      attrs = %{display_name: "Updated Name"}

      assert {:ok, %User{} = updated_user} = Accounts.update_user(user, attrs)
      assert updated_user.display_name == "Updated Name"
      assert updated_user.id == user.id
    end

    test "updates user email" do
      user = insert(:user, email: "old@example.com")
      attrs = %{email: "new@example.com"}

      assert {:ok, %User{} = updated_user} = Accounts.update_user(user, attrs)
      assert updated_user.email == "new@example.com"
    end

    test "updates user role" do
      user = insert(:user, role: "user")
      attrs = %{role: "staff"}

      assert {:ok, %User{} = updated_user} = Accounts.update_user(user, attrs)
      assert updated_user.role == "staff"
    end

    test "returns error when email is already taken" do
      _existing_user = insert(:user, email: "taken@example.com")
      user = insert(:user, email: "original@example.com")

      assert {:error, changeset} = Accounts.update_user(user, %{email: "taken@example.com"})
      assert "has already been taken" in errors_on(changeset).email
    end

    test "returns error when email is invalid" do
      user = insert(:user)

      assert {:error, changeset} = Accounts.update_user(user, %{email: "invalid"})
      assert "must be a valid email" in errors_on(changeset).email
    end

    test "returns error when role is invalid" do
      user = insert(:user)

      assert {:error, changeset} = Accounts.update_user(user, %{role: "hacker"})
      assert "is invalid" in errors_on(changeset).role
    end
  end

  describe "assign_user_to_org/3" do
    test "assigns user to organization with staff role" do
      user = insert(:user, org_id: nil)
      org = insert(:organization)

      assert {:ok, %User{} = updated_user} = Accounts.assign_user_to_org(user, org.id, "staff")
      assert updated_user.org_id == org.id
      assert updated_user.role == "staff"
    end

    test "assigns user to organization with org_admin role" do
      user = insert(:user)
      org = insert(:organization)

      assert {:ok, %User{} = updated_user} =
               Accounts.assign_user_to_org(user, org.id, "org_admin")

      assert updated_user.org_id == org.id
      assert updated_user.role == "org_admin"
    end

    test "can reassign user to different organization" do
      org1 = insert(:organization)
      org2 = insert(:organization)
      user = insert(:user, org_id: org1.id)

      assert {:ok, %User{} = updated_user} = Accounts.assign_user_to_org(user, org2.id, "staff")
      assert updated_user.org_id == org2.id
    end
  end

  describe "change_user/2" do
    test "returns a changeset for tracking changes" do
      user = insert(:user)
      changeset = Accounts.change_user(user)

      assert %Ecto.Changeset{} = changeset
      assert changeset.data == user
    end

    test "returns a changeset with attributes" do
      user = insert(:user)
      attrs = %{display_name: "New Name"}
      changeset = Accounts.change_user(user, attrs)

      assert %Ecto.Changeset{} = changeset
      assert changeset.changes.display_name == "New Name"
    end

    test "validates attributes in changeset" do
      user = insert(:user)
      attrs = %{email: "invalid"}
      changeset = Accounts.change_user(user, attrs)

      refute changeset.valid?
    end
  end
end
