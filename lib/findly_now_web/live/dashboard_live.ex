defmodule FindlyNowWeb.DashboardLive do
  @moduledoc """
  User Dashboard - View my posts, matches, and activity
  """
  use FindlyNowWeb, :live_view

  alias FindlyNow.Posts
  alias FindlyNow.Matching
  alias FindlyNow.Media

  @impl true
  def mount(_params, session, socket) do
    # Get current user from session - redirect if not authenticated
    user_id = session["user_id"]

    if is_nil(user_id) do
      {:ok,
       socket
       |> put_flash(:error, "Please sign in to view your dashboard")
       |> redirect(to: ~p"/auth")}
    else
      my_posts =
        Posts.list_user_posts(user_id)
        |> enrich_posts_with_thumbnails()

        my_matches = Matching.get_user_matches(user_id)

      # SEO metadata (private page)
      seo_meta =
        FindlyNowWeb.SEO.page_meta(%{
          title: "My Dashboard",
          description: "Manage your lost and found posts and view match suggestions",
          og_url: "https://findly-now.com/dashboard",
          robots: "noindex, nofollow"
        })

      {:ok,
       socket
       |> assign(:user_id, user_id)
       |> assign(:my_posts, my_posts)
       |> assign(:my_matches, my_matches)
       |> assign(:active_tab, :posts)
       |> assign(:current_user_id, user_id)
       |> assign(:page_title, "My Dashboard")
       |> assign(seo_meta)}
    end
  end

  @impl true
  def handle_event("switch_tab", %{"tab" => tab}, socket) do
    {:noreply, assign(socket, :active_tab, String.to_atom(tab))}
  end

  def handle_event("delete_post", %{"id" => id}, socket) do
    case Posts.delete_post(id) do
      {:ok, _} ->
        my_posts =
          Posts.list_user_posts(socket.assigns.user_id)
          |> enrich_posts_with_thumbnails()

        {:noreply,
         socket
         |> assign(:my_posts, my_posts)
         |> put_flash(:info, "Post deleted successfully")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Failed to delete post")}
    end
  end

  # Helper to enrich posts with thumbnails from media assets
  defp enrich_posts_with_thumbnails(posts) do
    Enum.map(posts, fn post ->
      media_assets = Media.get_post_media(post.id)

      thumbnail_url =
        case Enum.find(media_assets, fn asset -> asset.kind == "photo" end) do
          nil -> nil
          asset -> asset.public_url
        end

      Map.put(post, :thumbnail_url, thumbnail_url)
    end)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="bg-white py-6 sm:py-8 min-h-screen">
      <div class="max-w-7xl mx-auto px-4">
        <!-- Header -->
        <div class="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4 mb-6 sm:mb-8">
          <h1 class="text-2xl sm:text-3xl md:text-4xl font-bold text-gray-900">My Dashboard</h1>
          <.link
            navigate={~p"/posts/new"}
            class="w-full sm:w-auto px-6 py-3 bg-indigo-600 text-white rounded-xl hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200 font-semibold text-center min-h-[48px] flex items-center justify-center"
          >
            + Create Post
          </.link>
        </div>
        <!-- Tabs -->
        <div class="mb-6 sm:mb-8">
          <div class="flex gap-1 sm:gap-2 border-b border-gray-300 overflow-x-auto">
            <button
              phx-click="switch_tab"
              phx-value-tab="posts"
              class={"px-4 sm:px-6 py-3 font-semibold transition-colors whitespace-nowrap touch-manipulation #{if @active_tab == :posts, do: "text-indigo-600 border-b-2 border-indigo-600", else: "text-gray-600 hover:text-gray-900"}"}
            >
              My Posts (<%= length(@my_posts) %>)
            </button>
            <button
              phx-click="switch_tab"
              phx-value-tab="matches"
              class={"px-4 sm:px-6 py-3 font-semibold transition-colors whitespace-nowrap touch-manipulation #{if @active_tab == :matches, do: "text-indigo-600 border-b-2 border-indigo-600", else: "text-gray-600 hover:text-gray-900"}"}
            >
              Matches (<%= length(@my_matches) %>)
            </button>
          </div>
        </div>
        <!-- Tab Content -->
        <%= case @active_tab do %>
          <% :posts -> %>
            <%= render_posts_tab(assigns) %>
          <% :matches -> %>
            <%= render_matches_tab(assigns) %>
        <% end %>
      </div>
    </div>
    """
  end

  defp render_posts_tab(assigns) do
    ~H"""
    <div>
      <%= if @my_posts == [] do %>
        <div class="bg-white rounded-2xl border border-gray-200 p-8 sm:p-12 text-center shadow-sm">
          <div class="text-5xl sm:text-6xl mb-4">📝</div>
          <h3 class="text-xl sm:text-2xl font-bold text-gray-900 mb-2">No posts yet</h3>
          <p class="text-gray-600 mb-6">Create your first post to get started</p>
          <.link
            navigate={~p"/posts/new"}
            class="inline-block px-6 sm:px-8 py-3 bg-indigo-600 text-white rounded-xl hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200 font-semibold min-h-[48px]"
          >
            Create Post
          </.link>
        </div>
      <% else %>
        <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4 sm:gap-6">
          <%= for post <- @my_posts do %>
            <article class="neumorphic-card overflow-hidden group hover:shadow-lg transition-all duration-300">
              <!-- Image Container with Badges -->
              <div class="relative aspect-[4/3] sm:aspect-square bg-gradient-to-br from-gray-100 to-gray-200 overflow-hidden">
                <%= if post.thumbnail_url do %>
                  <img
                    src={post.thumbnail_url}
                    alt={post.caption || "Post image"}
                    class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
                    loading="lazy"
                  />
                <% else %>
                  <div class="w-full h-full flex items-center justify-center">
                    <div class="text-center">
                      <div class="text-5xl sm:text-6xl text-gray-400 mb-2">
                        <%= if post.type == "LOST", do: "🔍", else: "📦" %>
                      </div>
                      <span class="text-xs text-gray-500">No image</span>
                    </div>
                  </div>
                <% end %>

                <!-- Badge Container -->
                <div class="absolute top-0 left-0 right-0 p-3 flex justify-between items-start">
                  <!-- Type Badge with better contrast -->
                  <div class={"px-3 py-1.5 rounded-full text-xs sm:text-sm font-bold text-white shadow-md backdrop-blur-sm #{if post.type == "LOST", do: "bg-red-500/90", else: "bg-green-500/90"}"}>
                    <%= if post.type == "LOST", do: "LOST", else: "FOUND" %>
                  </div>
                  <!-- Status Badge -->
                  <div class={"px-3 py-1.5 rounded-full text-xs sm:text-sm font-semibold text-white shadow-md backdrop-blur-sm uppercase #{status_color_with_opacity(post.status)}"}>
                    <%= post.status %>
                  </div>
                </div>
              </div>

              <!-- Content Section -->
              <div class="p-4 sm:p-5 space-y-4">
                <!-- Title/Caption Section - Made More Prominent -->
                <div class="space-y-2">
                  <h3 class="text-lg sm:text-xl font-bold text-gray-900 line-clamp-2 min-h-[3rem]">
                    <%= format_title(post.caption) || "Untitled Post" %>
                  </h3>

                  <!-- Description if different from title or additional details -->
                  <%= if post.caption && String.length(post.caption) > 50 do %>
                    <p class="text-sm sm:text-base text-gray-600 line-clamp-3">
                      <%= post.caption %>
                    </p>
                  <% end %>

                  <!-- Meta Information -->
                  <div class="flex flex-wrap gap-2 text-xs text-gray-500">
                    <%= if post.location do %>
                      <span class="flex items-center gap-1">
                        <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17.657 16.657L13.414 20.9a1.998 1.998 0 01-2.827 0l-4.244-4.243a8 8 0 1111.314 0z" />
                          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 11a3 3 0 11-6 0 3 3 0 016 0z" />
                        </svg>
                        Location set
                      </span>
                    <% end %>
                    <span class="flex items-center gap-1">
                      <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
                      </svg>
                      <%= format_date(post.inserted_at) %>
                    </span>
                  </div>
                </div>

                <!-- Action Buttons - Improved Mobile Layout -->
                <div class="flex flex-col sm:flex-row gap-2">
                  <.link
                    navigate={~p"/posts/#{post.id}"}
                    class="flex-1 neumorphic-button px-4 py-3 text-center text-sm font-semibold bg-indigo-600 text-white rounded-xl hover:bg-indigo-700 active:scale-[0.98] transition-all touch-manipulation min-h-[48px] flex items-center justify-center gap-2 group"
                    aria-label={"View #{post.type} post details"}
                  >
                    <span>View Details</span>
                    <svg class="w-4 h-4 group-hover:translate-x-0.5 transition-transform" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7" />
                    </svg>
                  </.link>

                  <div class="flex gap-2 sm:gap-2">
                    <.link
                      navigate={~p"/posts/#{post.id}/edit"}
                      class="flex-1 neumorphic-button px-4 py-3 text-center text-sm font-semibold text-gray-700 bg-gray-50 rounded-xl hover:bg-gray-100 active:scale-[0.98] transition-all touch-manipulation min-h-[48px] flex items-center justify-center"
                      aria-label={"Edit #{post.type} post"}
                    >
                      <svg class="w-4 h-4 sm:mr-1" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M11 5H6a2 2 0 00-2 2v11a2 2 0 002 2h11a2 2 0 002-2v-5m-1.414-9.414a2 2 0 112.828 2.828L11.828 15H9v-2.828l8.586-8.586z" />
                      </svg>
                      <span class="hidden sm:inline">Edit</span>
                    </.link>

                    <button
                      phx-click="delete_post"
                      phx-value-id={post.id}
                      data-confirm="Are you sure you want to delete this post?"
                      class="neumorphic-button px-4 py-3 text-sm font-semibold text-red-600 bg-red-50 rounded-xl hover:bg-red-100 active:scale-[0.98] transition-all touch-manipulation min-h-[48px] flex items-center justify-center"
                      aria-label={"Delete #{post.type} post"}
                    >
                      <svg class="w-4 h-4 sm:mr-1" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
                      </svg>
                      <span class="hidden sm:inline">Delete</span>
                    </button>
                  </div>
                </div>
              </div>
            </article>
          <% end %>
        </div>
      <% end %>
    </div>
    """
  end

  defp render_matches_tab(assigns) do
    ~H"""
    <div>
      <%= if @my_matches == [] do %>
        <div class="bg-white rounded-2xl border border-gray-200 p-8 sm:p-12 text-center shadow-sm">
          <div class="text-5xl sm:text-6xl mb-4">🔍</div>
          <h3 class="text-xl sm:text-2xl font-bold text-gray-900 mb-2">No matches yet</h3>
          <p class="text-gray-600 mb-6">
            Our AI will find potential matches for your posts automatically
          </p>
        </div>
      <% else %>
        <div class="space-y-4">
          <%= for match <- @my_matches do %>
            <article class="neumorphic-card p-4 sm:p-6 hover:shadow-lg transition-all duration-300">
              <div class="flex flex-col sm:flex-row items-start gap-4 sm:gap-6">
                <!-- Match Score -->
                <div class="flex sm:flex-col items-center gap-3 sm:gap-2 w-full sm:w-auto">
                  <div class="w-16 h-16 sm:w-20 sm:h-20 rounded-full bg-gradient-to-br from-yellow-400 to-yellow-600 flex items-center justify-center text-white font-bold text-xl sm:text-2xl shadow-lg flex-shrink-0">
                    <%= match.score %>%
                  </div>
                  <span class="text-sm sm:text-xs text-gray-500">Match Confidence</span>
                </div>

                <!-- Match Details -->
                <div class="flex-1 space-y-3">
                  <h3 class="text-lg sm:text-xl font-bold text-gray-900">Potential Match Found!</h3>

                  <ul class="text-sm text-gray-600 space-y-1.5">
                    <%= for reason <- match.reasons || [] do %>
                      <li class="flex items-start gap-2">
                        <svg class="w-4 h-4 text-green-500 flex-shrink-0 mt-0.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="3" d="M5 13l4 4L19 7" />
                        </svg>
                        <span><%= reason %></span>
                      </li>
                    <% end %>
                  </ul>

                  <.link
                    navigate={~p"/matches/#{match.id}"}
                    class="inline-flex neumorphic-button px-5 py-2.5 bg-indigo-600 text-white rounded-xl hover:bg-indigo-700 active:scale-[0.98] transition-all font-semibold touch-manipulation min-h-[48px] items-center justify-center gap-2 w-full sm:w-auto"
                    aria-label="View match details"
                  >
                    <span>View Match Details</span>
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 7l5 5m0 0l-5 5m5-5H6" />
                    </svg>
                  </.link>
                </div>
              </div>
            </article>
          <% end %>
        </div>
      <% end %>
    </div>
    """
  end

  defp status_color(status) do
    case status do
      "active" -> "bg-green-500"
      "resolved" -> "bg-blue-500"
      "expired" -> "bg-gray-500"
      _ -> "bg-gray-500"
    end
  end

  defp status_color_with_opacity(status) do
    case status do
      "active" -> "bg-green-500/90"
      "resolved" -> "bg-blue-500/90"
      "expired" -> "bg-gray-500/90"
      _ -> "bg-gray-500/90"
    end
  end

  defp format_title(nil), do: nil
  defp format_title(caption) do
    # Extract first meaningful part of caption as title
    caption
    |> String.trim()
    |> String.split([". ", "! ", "? "], parts: 2)
    |> List.first()
    |> String.slice(0..100)
  end

  defp format_date(nil), do: "Unknown"
  defp format_date(datetime) do
    # Format as relative time if recent, otherwise as date
    now = DateTime.utc_now()

    # Convert NaiveDateTime to DateTime (assume UTC)
    datetime_utc =
      case datetime do
        %DateTime{} = dt -> dt
        %NaiveDateTime{} = ndt -> DateTime.from_naive!(ndt, "Etc/UTC")
      end

    diff_seconds = DateTime.diff(now, datetime_utc, :second)

    cond do
      diff_seconds < 3600 ->
        minutes = div(diff_seconds, 60)
        "#{minutes}m ago"

      diff_seconds < 86400 ->
        hours = div(diff_seconds, 3600)
        "#{hours}h ago"

      diff_seconds < 604800 ->
        days = div(diff_seconds, 86400)
        "#{days}d ago"

      true ->
        Calendar.strftime(datetime_utc, "%b %d")
    end
  end
end
