defmodule FindlyNow.PostsTest do
  use FindlyNow.DataCase, async: true

  alias FindlyNow.Posts
  alias FindlyNow.Domain.Posts.Post

  describe "get_post/1" do
    test "returns the post when it exists" do
      post = insert(:post)
      assert Posts.get_post(post.id) == post
    end

    test "returns nil when post does not exist" do
      assert Posts.get_post(Ecto.UUID.generate()) == nil
    end
  end

  describe "create_post/1" do
    test "creates a FOUND post with valid attributes" do
      user = insert(:user)

      attrs = %{
        type: "FOUND",
        title: "Found wallet",
        user_id: user.id,
        caption: "Found a wallet",
        tags: ["wallet", "leather"],
        location: %{type: "Point", coordinates: [-122.4194, 37.7749]}
      }

      assert {:ok, %Post{} = post} = Posts.create_post(attrs)
      assert post.type == "FOUND"
      assert post.title == "Found wallet"
      assert post.caption == "Found a wallet"
      assert post.tags == ["wallet", "leather"]
      assert post.location != nil
      assert post.status == "active"
    end

    test "creates a LOST post without location" do
      user = insert(:user)

      attrs = %{
        type: "LOST",
        title: "Lost keys",
        user_id: user.id,
        caption: "Lost my keys"
      }

      assert {:ok, %Post{} = post} = Posts.create_post(attrs)
      assert post.type == "LOST"
      assert post.title == "Lost keys"
      assert post.location == nil
    end

    test "returns error when type is missing" do
      user = insert(:user)
      attrs = %{user_id: user.id, caption: "A post"}

      assert {:error, changeset} = Posts.create_post(attrs)
      assert "can't be blank" in errors_on(changeset).type
    end

    test "returns error when user_id is missing" do
      attrs = %{type: "FOUND", caption: "A post"}

      assert {:error, changeset} = Posts.create_post(attrs)
      assert "can't be blank" in errors_on(changeset).user_id
    end

    test "returns error when type is invalid" do
      user = insert(:user)
      attrs = %{type: "INVALID", user_id: user.id}

      assert {:error, changeset} = Posts.create_post(attrs)
      assert "is invalid" in errors_on(changeset).type
    end

    test "returns error when FOUND post has no location" do
      user = insert(:user)
      attrs = %{type: "FOUND", title: "Found item", user_id: user.id, caption: "Missing location"}

      assert {:error, changeset} = Posts.create_post(attrs)
      assert "is required for FOUND posts" in errors_on(changeset).location
    end

    test "returns error when caption is too long" do
      user = insert(:user)

      attrs = %{
        type: "FOUND",
        title: "Found item",
        user_id: user.id,
        caption: String.duplicate("a", 151),
        location: %{type: "Point", coordinates: [-122.4194, 37.7749]}
      }

      assert {:error, changeset} = Posts.create_post(attrs)
      assert "should be at most 150 character(s)" in errors_on(changeset).caption
    end

    test "accepts valid status values" do
      user = insert(:user)

      base_attrs = %{
        type: "FOUND",
        title: "Test item",
        user_id: user.id,
        location: %{type: "Point", coordinates: [-122.4194, 37.7749]}
      }

      assert {:ok, post1} = Posts.create_post(Map.put(base_attrs, :status, "active"))
      assert post1.status == "active"

      assert {:ok, post2} = Posts.create_post(Map.put(base_attrs, :status, "resolved"))
      assert post2.status == "resolved"
    end
  end

  describe "update_post/2" do
    test "updates post with valid attributes" do
      post = insert(:post)
      attrs = %{caption: "Updated caption"}

      assert {:ok, %Post{} = updated_post} = Posts.update_post(post, attrs)
      assert updated_post.caption == "Updated caption"
      assert updated_post.id == post.id
    end

    test "updates post status" do
      post = insert(:post, status: "active")
      attrs = %{status: "resolved"}

      assert {:ok, %Post{} = updated_post} = Posts.update_post(post, attrs)
      assert updated_post.status == "resolved"
    end

    test "updates post tags" do
      post = insert(:post, tags: ["old", "tags"])
      attrs = %{tags: ["new", "tags", "updated"]}

      assert {:ok, %Post{} = updated_post} = Posts.update_post(post, attrs)
      assert updated_post.tags == ["new", "tags", "updated"]
    end

    test "updates post location" do
      post = insert(:post)
      new_location = %{type: "Point", coordinates: [-118.2437, 34.0522]}
      attrs = %{location: new_location}

      assert {:ok, %Post{} = updated_post} = Posts.update_post(post, attrs)
      assert updated_post.location != nil
    end

    test "returns error when caption is too long" do
      post = insert(:post)
      attrs = %{caption: String.duplicate("a", 151)}

      assert {:error, changeset} = Posts.update_post(post, attrs)
      assert "should be at most 150 character(s)" in errors_on(changeset).caption
    end

    test "returns error when status is invalid" do
      post = insert(:post)
      attrs = %{status: "invalid_status"}

      assert {:error, changeset} = Posts.update_post(post, attrs)
      assert "is invalid" in errors_on(changeset).status
    end
  end

  describe "delete_post/1" do
    test "deletes the post" do
      post = insert(:post)

      assert {:ok, %Post{}} = Posts.delete_post(post)
      assert Posts.get_post(post.id) == nil
    end
  end

  describe "mark_resolved/1" do
    test "marks post as resolved" do
      post = insert(:post, status: "active")

      assert {:ok, %Post{} = updated_post} = Posts.mark_resolved(post.id)
      assert updated_post.status == "resolved"
    end

    test "returns error when post does not exist" do
      assert {:error, :post_not_found} = Posts.mark_resolved(Ecto.UUID.generate())
    end
  end

  describe "search_posts/1" do
    setup do
      user = insert(:user)

      lost_post =
        insert(:lost_post,
          user_id: user.id,
          caption: "Lost my wallet",
          tags: ["wallet", "leather"],
          status: "active"
        )

      found_post =
        insert(:found_post,
          user_id: user.id,
          caption: "Found a phone",
          tags: ["phone", "iphone"],
          status: "active",
          location: %Geo.Point{coordinates: {-122.4194, 37.7749}, srid: 4326}
        )

      resolved_post =
        insert(:found_post,
          user_id: user.id,
          caption: "Found keys",
          status: "resolved"
        )

      %{lost: lost_post, found: found_post, resolved: resolved_post, user: user}
    end

    test "searches posts by type", %{lost: lost, found: found} do
      results = Posts.search_posts(%{"type" => "LOST"})
      assert lost in results
      refute found in results

      results = Posts.search_posts(%{"type" => "FOUND"})
      assert found in results
      refute lost in results
    end

    test "searches posts by status", %{found: found, resolved: resolved} do
      results = Posts.search_posts(%{"type" => "FOUND", "status" => "active"})
      assert found in results
      refute resolved in results
    end

    test "searches posts by user_id", %{lost: lost, found: found, user: user} do
      other_user = insert(:user)
      other_post = insert(:post, user_id: other_user.id)

      results = Posts.search_posts(%{"type" => "FOUND", "user_id" => user.id})
      assert found in results
      refute other_post in results
    end

    test "returns empty list when no posts match filters" do
      results = Posts.search_posts(%{"type" => "FOUND", "status" => "nonexistent"})
      assert results == []
    end
  end

  describe "count_posts/1" do
    setup do
      user = insert(:user)
      insert(:lost_post, user_id: user.id, status: "active")
      insert(:lost_post, user_id: user.id, status: "active")
      insert(:found_post, user_id: user.id, status: "active")
      insert(:found_post, user_id: user.id, status: "resolved")

      %{user: user}
    end

    test "counts all posts by type" do
      assert Posts.count_posts(%{"type" => "LOST"}) == 2
      assert Posts.count_posts(%{"type" => "FOUND"}) == 2
    end

    test "counts posts by status" do
      assert Posts.count_posts(%{"type" => "FOUND", "status" => "active"}) == 1
      assert Posts.count_posts(%{"type" => "FOUND", "status" => "resolved"}) == 1
    end
  end

  describe "list_org_posts/2" do
    test "lists posts for an organization" do
      org = insert(:organization)
      user = insert(:user, org_id: org.id)

      org_post1 = insert(:post, user_id: user.id, org_id: org.id)
      org_post2 = insert(:post, user_id: user.id, org_id: org.id)
      _other_post = insert(:post)

      results = Posts.list_org_posts(org.id, %{"type" => "FOUND"})

      assert org_post1 in results
      assert org_post2 in results
    end

    test "returns empty list when organization has no posts" do
      org = insert(:organization)
      assert Posts.list_org_posts(org.id, %{"type" => "FOUND"}) == []
    end
  end

  describe "count_org_posts/2" do
    test "counts posts for an organization" do
      org = insert(:organization)
      user = insert(:user, org_id: org.id)

      insert(:post, user_id: user.id, org_id: org.id, type: "FOUND")
      insert(:post, user_id: user.id, org_id: org.id, type: "FOUND")
      insert(:post, user_id: user.id, org_id: org.id, type: "LOST")

      assert Posts.count_org_posts(org.id, %{"type" => "FOUND"}) == 2
      assert Posts.count_org_posts(org.id, %{"type" => "LOST"}) == 1
    end
  end

  describe "change_post/2" do
    test "returns a changeset for tracking changes" do
      post = insert(:post)
      changeset = Posts.change_post(post)

      assert %Ecto.Changeset{} = changeset
      assert changeset.data == post
    end

    test "returns a changeset with attributes" do
      post = insert(:post)
      attrs = %{caption: "New caption"}
      changeset = Posts.change_post(post, attrs)

      assert %Ecto.Changeset{} = changeset
      assert changeset.changes.caption == "New caption"
    end

    test "validates attributes in changeset" do
      post = insert(:post)
      attrs = %{caption: String.duplicate("a", 151)}
      changeset = Posts.change_post(post, attrs)

      refute changeset.valid?
    end
  end

  describe "contact_owner/3" do
    test "enqueues email when post exists" do
      post = insert(:post)
      sender = insert(:user)

      assert {:ok, :email_queued} = Posts.contact_owner(post.id, sender.id, "Hello!")
    end

    test "returns error when post does not exist" do
      sender = insert(:user)

      assert {:error, :post_not_found} =
               Posts.contact_owner(Ecto.UUID.generate(), sender.id, "Hello!")
    end
  end
end
