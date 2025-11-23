defmodule FindlyNow.MatchingTest do
  use FindlyNow.DataCase, async: true

  alias FindlyNow.Matching
  alias FindlyNow.Domain.Matching.Match

  describe "get_match/1" do
    test "returns the match when it exists" do
      match = insert(:match)
      assert Matching.get_match(match.id) == match
    end

    test "returns nil when match does not exist" do
      assert Matching.get_match(Ecto.UUID.generate()) == nil
    end
  end

  describe "get_matches_for_post/1 and get_post_matches/1" do
    test "returns all matches for a post" do
      found_post = insert(:found_post)
      lost_post1 = insert(:lost_post)
      lost_post2 = insert(:lost_post)

      match1 = insert(:match, post_id: found_post.id, candidate_post_id: lost_post1.id)
      match2 = insert(:match, post_id: found_post.id, candidate_post_id: lost_post2.id)

      # Match for different post
      _other_match = insert(:match)

      matches = Matching.get_matches_for_post(found_post.id)

      assert length(matches) == 2
      assert match1 in matches
      assert match2 in matches
    end

    test "get_post_matches/1 is an alias for get_matches_for_post/1" do
      post = insert(:post)
      match = insert(:match, post_id: post.id)

      assert Matching.get_post_matches(post.id) == Matching.get_matches_for_post(post.id)
      assert match in Matching.get_post_matches(post.id)
    end

    test "returns empty list when post has no matches" do
      post = insert(:post)
      assert Matching.get_matches_for_post(post.id) == []
    end
  end

  describe "create_match/1" do
    test "creates a match with valid attributes" do
      found_post = insert(:found_post)
      lost_post = insert(:lost_post)

      attrs = %{
        post_id: found_post.id,
        candidate_post_id: lost_post.id,
        score: 85,
        status: "pending",
        reasons: ["Similar description", "Close location"]
      }

      assert {:ok, %Match{} = match} = Matching.create_match(attrs)
      assert match.post_id == found_post.id
      assert match.candidate_post_id == lost_post.id
      assert match.score == 85
      assert match.status == "pending"
      assert match.reasons == ["Similar description", "Close location"]
    end

    test "returns error when post_id is missing" do
      lost_post = insert(:lost_post)
      attrs = %{candidate_post_id: lost_post.id, score: 85}

      assert {:error, changeset} = Matching.create_match(attrs)
      assert "can't be blank" in errors_on(changeset).post_id
    end

    test "returns error when candidate_post_id is missing" do
      found_post = insert(:found_post)
      attrs = %{post_id: found_post.id, score: 85}

      assert {:error, changeset} = Matching.create_match(attrs)
      assert "can't be blank" in errors_on(changeset).candidate_post_id
    end

    test "returns error when score is missing" do
      found_post = insert(:found_post)
      lost_post = insert(:lost_post)
      attrs = %{post_id: found_post.id, candidate_post_id: lost_post.id}

      assert {:error, changeset} = Matching.create_match(attrs)
      assert "can't be blank" in errors_on(changeset).score
    end

    test "returns error when score is below 0" do
      found_post = insert(:found_post)
      lost_post = insert(:lost_post)
      attrs = %{post_id: found_post.id, candidate_post_id: lost_post.id, score: -1}

      assert {:error, changeset} = Matching.create_match(attrs)
      assert "must be greater than or equal to 0" in errors_on(changeset).score
    end

    test "returns error when score is above 100" do
      found_post = insert(:found_post)
      lost_post = insert(:lost_post)
      attrs = %{post_id: found_post.id, candidate_post_id: lost_post.id, score: 101}

      assert {:error, changeset} = Matching.create_match(attrs)
      assert "must be less than or equal to 100" in errors_on(changeset).score
    end

    test "accepts valid status values: pending, confirmed, rejected, mutual" do
      found_post = insert(:found_post)
      lost_post1 = insert(:lost_post, user_id: insert(:user, email: "user1@example.com").id)
      lost_post2 = insert(:lost_post, user_id: insert(:user, email: "user2@example.com").id)
      lost_post3 = insert(:lost_post, user_id: insert(:user, email: "user3@example.com").id)
      lost_post4 = insert(:lost_post, user_id: insert(:user, email: "user4@example.com").id)

      assert {:ok, match1} =
               Matching.create_match(%{
                 post_id: found_post.id,
                 candidate_post_id: lost_post1.id,
                 score: 80,
                 status: "pending"
               })

      assert match1.status == "pending"

      assert {:ok, match2} =
               Matching.create_match(%{
                 post_id: found_post.id,
                 candidate_post_id: lost_post2.id,
                 score: 80,
                 status: "confirmed"
               })

      assert match2.status == "confirmed"

      assert {:ok, match3} =
               Matching.create_match(%{
                 post_id: found_post.id,
                 candidate_post_id: lost_post3.id,
                 score: 80,
                 status: "rejected"
               })

      assert match3.status == "rejected"

      assert {:ok, match4} =
               Matching.create_match(%{
                 post_id: found_post.id,
                 candidate_post_id: lost_post4.id,
                 score: 80,
                 status: "mutual"
               })

      assert match4.status == "mutual"
    end

    test "returns error when status is invalid" do
      found_post = insert(:found_post)
      lost_post = insert(:lost_post)

      attrs = %{
        post_id: found_post.id,
        candidate_post_id: lost_post.id,
        score: 80,
        status: "invalid_status"
      }

      assert {:error, changeset} = Matching.create_match(attrs)
      assert "is invalid" in errors_on(changeset).status
    end
  end

  describe "confirm_match/2" do
    test "confirms a match and updates confirmed_by_user_id" do
      match = insert(:match, status: "pending")
      user = insert(:user)

      assert {:ok, %Match{} = confirmed_match} = Matching.confirm_match(match.id, user.id)
      assert confirmed_match.status == "confirmed"
      assert confirmed_match.confirmed_by_user_id == user.id
    end

    test "returns error when match does not exist" do
      user = insert(:user)
      assert {:error, :match_not_found} = Matching.confirm_match(Ecto.UUID.generate(), user.id)
    end
  end

  describe "reject_match/2" do
    test "rejects a match" do
      match = insert(:match, status: "pending")
      user = insert(:user)

      assert {:ok, %Match{} = rejected_match} = Matching.reject_match(match.id, user.id)
      assert rejected_match.status == "rejected"
    end

    test "returns error when match does not exist" do
      user = insert(:user)
      assert {:error, :match_not_found} = Matching.reject_match(Ecto.UUID.generate(), user.id)
    end
  end

  describe "generate_candidates/1" do
    test "enqueues candidate generation job" do
      post = insert(:post)

      assert {:ok, %Oban.Job{}} = Matching.generate_candidates(post.id)
    end
  end
end
