defmodule FindlyNowWeb.PostLive.Index do
  @moduledoc """
  Search and Browse Posts - Filter and discover lost/found items
  """
  use FindlyNowWeb, :live_view

  alias FindlyNow.Posts
  alias FindlyNow.Media

  @impl true
  def mount(params, session, socket) do
    # Get search parameters from URL
    filters = build_filters(params)

    posts =
      Posts.search_posts(filters)
      |> enrich_posts_with_thumbnails()

    # SEO metadata
    seo_meta =
      FindlyNowWeb.SEO.page_meta(%{
        title: "Browse Posts - Lost & Found Items",
        description:
          "Search and filter lost and found items. Find what you're looking for with our comprehensive database of lost and found posts.",
        og_url: "https://findly-now.com/posts"
      })

    {:ok,
     socket
     |> assign(:posts, posts)
     |> assign(:filters, filters)
     |> assign(:current_user_id, session["user_id"])
     |> assign(:page_title, "Browse Posts")
     |> assign(seo_meta)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    filters = build_filters(params)

    posts =
      Posts.search_posts(filters)
      |> enrich_posts_with_thumbnails()

    {:noreply,
     socket
     |> assign(:posts, posts)
     |> assign(:filters, filters)}
  end

  @impl true
  def handle_event("filter", params, socket) do
    {:noreply, push_patch(socket, to: ~p"/posts?#{params}")}
  end

  def handle_event("clear_filters", _params, socket) do
    {:noreply, push_patch(socket, to: ~p"/posts")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-white">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <!-- Header -->
        <div class="flex flex-col sm:flex-row justify-between items-start sm:items-center mb-8 gap-4">
          <div>
            <h1 class="text-3xl sm:text-4xl font-bold text-gray-900">Browse Posts</h1>
            <p class="text-gray-600 mt-1">Search and filter lost & found items</p>
          </div>
          <.link
            navigate={~p"/posts/new"}
            class="px-6 py-3 bg-indigo-600 text-white font-medium rounded-xl hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200 inline-flex items-center gap-2 touch-manipulation"
          >
            <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path
                stroke-linecap="round"
                stroke-linejoin="round"
                stroke-width="2"
                d="M12 4v16m8-8H4"
              />
            </svg>
            Create Post
          </.link>
        </div>

        <div class="flex flex-col lg:flex-row gap-6">
          <!-- Filters Sidebar -->
          <aside class="lg:w-64 flex-shrink-0">
            <div class="bg-white rounded-2xl border border-gray-200 p-6 lg:sticky lg:top-24">
              <h2 class="text-lg font-bold text-gray-900 mb-4">Filters</h2>

              <form phx-change="filter" class="space-y-4">
                <!-- Type Filter -->
                <div>
                  <label class="block text-sm font-medium text-gray-700 mb-2">Type</label>
                  <select
                    name="type"
                    class="w-full px-4 py-2.5 text-gray-900 text-base border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                  >
                    <option value="">All</option>
                    <option value="LOST" selected={@filters["type"] == "LOST"}>Lost</option>
                    <option value="FOUND" selected={@filters["type"] == "FOUND"}>Found</option>
                  </select>
                </div>
                <!-- Search Query -->
                <div>
                  <label class="block text-sm font-medium text-gray-700 mb-2">Search</label>
                  <input
                    type="text"
                    name="q"
                    value={@filters["q"]}
                    placeholder="Keywords..."
                    class="w-full px-4 py-2.5 text-gray-900 text-base border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent placeholder:text-gray-400"
                  />
                </div>
                <!-- Location Radius -->
                <div>
                  <label class="block text-sm font-medium text-gray-700 mb-2">
                    Radius (km)
                  </label>
                  <input
                    type="number"
                    name="radius"
                    value={@filters["radius"]}
                    placeholder="50"
                    class="w-full px-4 py-2.5 text-gray-900 text-base border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent placeholder:text-gray-400"
                  />
                </div>
                <!-- Clear Filters -->
                <button
                  type="button"
                  phx-click="clear_filters"
                  class="w-full px-4 py-2 text-gray-700 border border-gray-300 rounded-lg hover:bg-gray-50 transition-colors text-sm font-medium touch-manipulation"
                >
                  Clear Filters
                </button>
              </form>
            </div>
          </aside>
          <!-- Posts Grid -->
          <div class="flex-1">
            <!-- Results Count -->
            <div class="mb-6 text-gray-600">
              <span class="font-semibold text-gray-900"><%= length(@posts) %></span>
              <%= if length(@posts) == 1, do: "result", else: "results" %> found
            </div>

            <%= if @posts == [] do %>
              <div class="text-center py-16">
                <div class="text-5xl mb-4">🔍</div>
                <h3 class="text-xl font-semibold text-gray-900 mb-2">No posts found</h3>
                <p class="text-gray-600 mb-6">Try adjusting your filters or create a new post</p>
                <.link
                  navigate={~p"/posts/new"}
                  class="inline-block px-8 py-3 bg-indigo-600 text-white font-medium rounded-xl hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200"
                >
                  Create Post
                </.link>
              </div>
            <% else %>
              <div class="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-6">
                <%= for post <- @posts do %>
                  <.link navigate={~p"/posts/#{post.id}"} class="block group">
                    <div class="bg-white rounded-2xl border border-gray-200 overflow-hidden hover:shadow-lg transition-all h-full">
                      <!-- Image -->
                      <div class="aspect-square bg-gray-100 relative overflow-hidden">
                        <%= if post.thumbnail_url do %>
                          <img
                            src={post.thumbnail_url}
                            alt={post.caption || "Post image"}
                            class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
                          />
                        <% else %>
                          <div class="w-full h-full flex items-center justify-center text-gray-400 text-5xl">
                            📦
                          </div>
                        <% end %>
                        <!-- Type Badge -->
                        <div class={[
                          "absolute top-3 left-3 px-3 py-1.5 rounded-full text-xs font-semibold text-white shadow-md",
                          if(post.type == "LOST", do: "bg-red-500", else: "bg-green-500")
                        ]}>
                          <%= post.type %>
                        </div>
                        <!-- Status Badge -->
                        <%= if post.status != "active" do %>
                          <div class="absolute top-3 right-3 px-3 py-1.5 rounded-full text-xs font-semibold text-white bg-gray-500 shadow-md uppercase">
                            <%= post.status %>
                          </div>
                        <% end %>
                      </div>
                      <!-- Details -->
                      <div class="p-4">
                        <p class="text-gray-900 font-medium line-clamp-2 mb-2">
                          <%= post.caption || "No description" %>
                        </p>
                        <!-- Tags -->
                        <%= if post.tags && post.tags != [] do %>
                          <div class="flex flex-wrap gap-1 mb-3">
                            <%= for tag <- Enum.take(post.tags, 3) do %>
                              <span class="px-2 py-0.5 bg-gray-100 text-gray-700 text-xs rounded-full">
                                <%= tag %>
                              </span>
                            <% end %>
                          </div>
                        <% end %>

                        <div class="flex items-center justify-between text-sm text-gray-500">
                          <div class="flex items-center gap-1">
                            <%= if post.location do %>
                              <svg
                                class="w-4 h-4"
                                fill="none"
                                stroke="currentColor"
                                viewBox="0 0 24 24"
                              >
                                <path
                                  stroke-linecap="round"
                                  stroke-linejoin="round"
                                  stroke-width="2"
                                  d="M17.657 16.657L13.414 20.9a1.998 1.998 0 01-2.827 0l-4.244-4.243a8 8 0 1111.314 0z"
                                />
                                <path
                                  stroke-linecap="round"
                                  stroke-linejoin="round"
                                  stroke-width="2"
                                  d="M15 11a3 3 0 11-6 0 3 3 0 016 0z"
                                />
                              </svg>
                              <span>Location</span>
                            <% else %>
                              <svg
                                class="w-4 h-4"
                                fill="none"
                                stroke="currentColor"
                                viewBox="0 0 24 24"
                              >
                                <path
                                  stroke-linecap="round"
                                  stroke-linejoin="round"
                                  stroke-width="2"
                                  d="M3.055 11H5a2 2 0 012 2v1a2 2 0 002 2 2 2 0 012 2v2.945M8 3.935V5.5A2.5 2.5 0 0010.5 8h.5a2 2 0 012 2 2 2 0 104 0 2 2 0 012-2h1.064M15 20.488V18a2 2 0 012-2h3.064M21 12a9 9 0 11-18 0 9 9 0 0118 0z"
                                />
                              </svg>
                              <span>No location</span>
                            <% end %>
                          </div>
                          <span><%= format_relative_time(post.inserted_at) %></span>
                        </div>
                      </div>
                    </div>
                  </.link>
                <% end %>
              </div>
            <% end %>
          </div>
        </div>
      </div>
    </div>
    """
  end

  defp build_filters(params) do
    %{}
    |> maybe_put_filter("type", params["type"])
    |> maybe_put_filter("q", params["q"])
    |> maybe_put_filter("radius", params["radius"])
    |> maybe_put_filter("lat", params["lat"])
    |> maybe_put_filter("lng", params["lng"])
    |> Map.put("limit", 50)
  end

  defp maybe_put_filter(filters, _key, nil), do: filters
  defp maybe_put_filter(filters, _key, ""), do: filters
  defp maybe_put_filter(filters, key, value), do: Map.put(filters, key, value)

  defp format_relative_time(%NaiveDateTime{} = naive_datetime) do
    # Convert NaiveDateTime to DateTime (assume UTC)
    datetime = DateTime.from_naive!(naive_datetime, "Etc/UTC")
    now = DateTime.utc_now()
    diff_seconds = DateTime.diff(now, datetime)

    cond do
      diff_seconds < 60 -> "Just now"
      diff_seconds < 3600 -> "#{div(diff_seconds, 60)}m ago"
      diff_seconds < 86400 -> "#{div(diff_seconds, 3600)}h ago"
      diff_seconds < 604_800 -> "#{div(diff_seconds, 86400)}d ago"
      true -> "#{div(diff_seconds, 604_800)}w ago"
    end
  end

  defp format_relative_time(%DateTime{} = datetime) do
    now = DateTime.utc_now()
    diff_seconds = DateTime.diff(now, datetime)

    cond do
      diff_seconds < 60 -> "Just now"
      diff_seconds < 3600 -> "#{div(diff_seconds, 60)}m ago"
      diff_seconds < 86400 -> "#{div(diff_seconds, 3600)}h ago"
      diff_seconds < 604_800 -> "#{div(diff_seconds, 86400)}d ago"
      true -> "#{div(diff_seconds, 604_800)}w ago"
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
end
