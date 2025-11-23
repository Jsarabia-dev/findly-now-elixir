defmodule FindlyNow.Factory do
  @moduledoc """
  ExMachina factories for test data generation.

  Provides factories for all domain entities across bounded contexts.
  """
  use ExMachina.Ecto, repo: FindlyNow.Repo

  alias FindlyNow.Domain.Accounts.User
  alias FindlyNow.Domain.Organizations.{Organization, OrgInvite}
  alias FindlyNow.Domain.Posts.Post
  alias FindlyNow.Domain.Media.MediaAsset
  alias FindlyNow.Domain.Matching.Match
  alias FindlyNow.Domain.Mailers.OutboundEmail

  # ============================================================================
  # Accounts Context
  # ============================================================================

  def user_factory do
    %User{
      email: sequence(:email, &"user#{&1}@example.com"),
      display_name: sequence(:display_name, &"User #{&1}"),
      role: "user"
    }
  end

  def staff_user_factory do
    struct!(
      user_factory(),
      %{role: "staff"}
    )
  end

  def org_admin_factory do
    struct!(
      user_factory(),
      %{role: "org_admin"}
    )
  end

  # ============================================================================
  # Organizations Context
  # ============================================================================

  def organization_factory do
    %Organization{
      name: sequence(:org_name, &"Organization #{&1}"),
      slug: sequence(:org_slug, &"org-#{&1}"),
      plan: "free"
    }
  end

  def org_invite_factory do
    %OrgInvite{
      email: sequence(:invite_email, &"invite#{&1}@example.com"),
      role: "staff",
      org_id: insert(:organization).id
    }
  end

  # ============================================================================
  # Posts Context
  # ============================================================================

  def post_factory do
    %Post{
      type: "FOUND",
      status: "active",
      title: sequence(:title, &"Test Item #{&1}"),
      caption: "Test post caption",
      tags: ["test", "item"],
      location: %Geo.Point{coordinates: {-122.4194, 37.7749}, srid: 4326},
      metadata: %{},
      user_id: insert(:user).id
    }
  end

  def lost_post_factory do
    struct!(
      post_factory(),
      %{
        type: "LOST",
        title: sequence(:lost_title, &"Lost Item #{&1}"),
        location: nil,
        caption: "Lost my item"
      }
    )
  end

  def found_post_factory do
    struct!(
      post_factory(),
      %{
        type: "FOUND",
        title: sequence(:found_title, &"Found Item #{&1}"),
        location: %Geo.Point{coordinates: {-122.4194, 37.7749}, srid: 4326},
        caption: "Found an item"
      }
    )
  end

  def active_post_factory do
    struct!(
      post_factory(),
      %{
        status: "active"
      }
    )
  end

  def resolved_post_factory do
    struct!(
      post_factory(),
      %{
        status: "resolved"
      }
    )
  end

  # ============================================================================
  # Media Context
  # ============================================================================

  def media_asset_factory do
    %MediaAsset{
      kind: "photo",
      storage_path: sequence(:storage_path, &"posts/media/photo-#{&1}.jpg"),
      public_url: sequence(:public_url, &"https://storage.example.com/photo-#{&1}.jpg"),
      order_index: 0,
      metadata: %{},
      post_id: insert(:post).id
    }
  end

  def photo_factory do
    struct!(
      media_asset_factory(),
      %{
        kind: "photo",
        thumbnail_512_url: "https://storage.example.com/thumb-512.jpg",
        thumbnail_128_url: "https://storage.example.com/thumb-128.jpg"
      }
    )
  end

  def video_factory do
    struct!(
      media_asset_factory(),
      %{
        kind: "video",
        storage_path: "posts/media/video.mp4",
        public_url: "https://storage.example.com/video.mp4",
        poster_url: "https://storage.example.com/poster.jpg"
      }
    )
  end

  # ============================================================================
  # Matching Context
  # ============================================================================

  def match_factory do
    %Match{
      score: 75,
      status: "pending",
      reasons: ["Similar description", "Matching location"],
      post_id: insert(:found_post).id,
      candidate_post_id: insert(:lost_post).id
    }
  end

  def confirmed_match_factory do
    struct!(
      match_factory(),
      %{
        status: "confirmed",
        confirmed_by_user_id: insert(:user).id
      }
    )
  end

  def mutual_match_factory do
    struct!(
      match_factory(),
      %{
        status: "mutual",
        both_confirmed_at: DateTime.utc_now()
      }
    )
  end

  # ============================================================================
  # Mailers Context
  # ============================================================================

  def outbound_email_factory do
    %OutboundEmail{
      to: "recipient@example.com",
      reply_to: "sender@example.com",
      template: "contact_owner",
      status: "sent",
      sent_at: DateTime.utc_now(),
      metadata: %{"post_id" => Ecto.UUID.generate()}
    }
  end

  def failed_email_factory do
    struct!(
      outbound_email_factory(),
      %{
        status: "failed",
        sent_at: nil,
        metadata: %{"error" => "SMTP connection failed"}
      }
    )
  end

  # ============================================================================
  # Helper Functions
  # ============================================================================

  @doc """
  Creates a post with associated media assets.

  ## Examples

      post = post_with_media(photo_count: 3, video_count: 1)
  """
  def post_with_media(attrs \\ []) do
    photo_count = Keyword.get(attrs, :photo_count, 2)
    video_count = Keyword.get(attrs, :video_count, 0)

    post = insert(:post, Map.new(Keyword.drop(attrs, [:photo_count, :video_count])))

    # Insert photos
    for i <- 0..(photo_count - 1) do
      insert(:photo, post_id: post.id, order_index: i)
    end

    # Insert videos
    for i <- 0..(video_count - 1) do
      insert(:video, post_id: post.id, order_index: photo_count + i)
    end

    post
  end

  @doc """
  Creates a user belonging to an organization.

  ## Examples

      user = user_with_org(role: "staff")
  """
  def user_with_org(attrs \\ []) do
    org = insert(:organization)
    insert(:user, Map.merge(%{org_id: org.id}, Map.new(attrs)))
  end
end
