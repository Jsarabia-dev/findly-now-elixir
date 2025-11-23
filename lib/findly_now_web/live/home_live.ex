defmodule FindlyNowWeb.HomeLive do
  @moduledoc """
  Homepage LiveView - Search and browse lost/found items
  """
  use FindlyNowWeb, :live_view

  alias FindlyNow.Posts
  alias FindlyNow.Media

  @impl true
  def mount(_params, session, socket) do
    # Load recent posts for homepage
    recent_posts =
      Posts.search_posts(%{"limit" => 12})
      |> enrich_posts_with_thumbnails()

    # SEO metadata
    seo_meta =
      FindlyNowWeb.SEO.page_meta(%{
        title: "Find Your Lost Items",
        description:
          "AI-powered lost and found platform. Post lost or found items and let our smart matching algorithm reunite you with your belongings instantly.",
        og_url: "https://findly-now.com",
        json_ld:
          FindlyNowWeb.SEO.organization_schema() <> "\n" <> FindlyNowWeb.SEO.website_schema()
      })

    {:ok,
     socket
     |> assign(:search_query, "")
     |> assign(:recent_posts, recent_posts)
     |> assign(:current_user_id, session["user_id"])
     |> assign(:page_title, "Find Your Lost Items")
     |> assign(seo_meta)}
  end

  @impl true
  def handle_event("search", %{"query" => query}, socket) when query != "" do
    # Redirect to search page with query
    {:noreply, push_navigate(socket, to: ~p"/posts?q=#{query}")}
  end

  def handle_event("search", _params, socket) do
    {:noreply, socket}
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
    <div class="bg-white">
      <!-- Hero Section - Full Viewport Height -->
      <div class="relative overflow-hidden min-h-[calc(100vh-4rem)] flex items-center justify-center bg-white">
        <div class="relative w-full max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-16">
          <div class="text-center">
            <!-- Main Heading -->
            <h1 class="text-4xl sm:text-5xl md:text-6xl font-bold text-gray-900 mb-6 leading-tight tracking-tight">
              From Heartbreak to Hope
            </h1>
            <!-- Subtitle -->
            <p class="text-lg sm:text-xl text-gray-600 mb-8 max-w-2xl mx-auto">
              Intelligent, photo-first lost & found platform reuniting people with their belongings
            </p>
            <!-- Impact Stats -->
            <div class="flex flex-wrap justify-center gap-6 sm:gap-8 mb-12 text-sm sm:text-base">
              <div class="text-center">
                <div class="text-2xl sm:text-3xl font-bold text-indigo-600">8B+</div>
                <div class="text-gray-600 text-xs sm:text-sm">Items Lost Annually</div>
              </div>
              <div class="text-center">
                <div class="text-2xl sm:text-3xl font-bold text-red-600">5%</div>
                <div class="text-gray-600 text-xs sm:text-sm">Currently Recovered</div>
              </div>
              <div class="text-center">
                <div class="text-2xl sm:text-3xl font-bold text-green-600">40%</div>
                <div class="text-gray-600 text-xs sm:text-sm">Our Target Recovery</div>
              </div>
            </div>
            <!-- Search Bar -->
            <div class="max-w-2xl mx-auto mb-8">
              <form phx-submit="search" class="relative">
                <div class="flex items-center bg-white border-2 border-gray-200 rounded-2xl overflow-hidden hover:border-gray-300 focus-within:border-indigo-600 transition-colors shadow-sm">
                  <input
                    type="text"
                    name="query"
                    value={@search_query}
                    placeholder="Search for lost items..."
                    class="flex-1 px-6 py-4 text-base text-gray-900 focus:outline-none placeholder:text-gray-400"
                  />
                  <button
                    type="submit"
                    class="px-8 py-4 bg-indigo-600 text-white font-medium hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200"
                  >
                    Search
                  </button>
                </div>
              </form>
            </div>
            <!-- CTA Buttons -->
            <div class="flex flex-col sm:flex-row gap-4 justify-center items-center max-w-lg mx-auto mb-12">
              <.link
                navigate={~p"/posts/new?type=LOST"}
                class="w-full sm:w-auto px-8 py-3.5 bg-red-500 text-white font-medium rounded-xl hover:bg-red-600 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200 text-center"
              >
                Report Lost Item
              </.link>
              <.link
                navigate={~p"/posts/new?type=FOUND"}
                class="w-full sm:w-auto px-8 py-3.5 bg-green-500 text-white font-medium rounded-xl hover:bg-green-600 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200 text-center"
              >
                Report Found Item
              </.link>
            </div>
            <!-- Trust Indicators -->
            <div class="flex flex-wrap justify-center items-center gap-8 text-sm text-gray-500">
              <div class="flex items-center gap-2">
                <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"
                  />
                </svg>
                <span>AI Powered</span>
              </div>
              <div class="flex items-center gap-2">
                <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M12 15v2m-6 4h12a2 2 0 002-2v-6a2 2 0 00-2-2H6a2 2 0 00-2 2v6a2 2 0 002 2zm10-10V7a4 4 0 00-8 0v4h8z"
                  />
                </svg>
                <span>Secure</span>
              </div>
              <div class="flex items-center gap-2">
                <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M13 10V3L4 14h7v7l9-11h-7z"
                  />
                </svg>
                <span>Fast Matching</span>
              </div>
            </div>
          </div>
        </div>
      </div>
      <!-- How It Works Section -->
      <div class="py-20 bg-gray-50">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div class="text-center mb-16">
            <h2 class="text-3xl sm:text-4xl font-bold text-gray-900 mb-4">
              The Complete Lost & Found Journey
            </h2>
            <p class="text-lg text-gray-600 max-w-2xl mx-auto">
              From loss to recovery in minutes, not days
            </p>
          </div>
          <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
            <div class="bg-white rounded-2xl p-6 border border-gray-200 hover:shadow-lg transition-shadow">
              <div class="flex items-center gap-3 mb-4">
                <div class="w-10 h-10 bg-indigo-100 rounded-xl flex items-center justify-center flex-shrink-0">
                  <span class="text-indigo-600 font-bold text-lg">1</span>
                </div>
                <h3 class="text-lg font-semibold text-gray-900">📱 Report</h3>
              </div>
              <p class="text-gray-600 text-sm leading-relaxed">
                Photo-first reporting in under 15 seconds
              </p>
            </div>
            <div class="bg-white rounded-2xl p-6 border border-gray-200 hover:shadow-lg transition-shadow">
              <div class="flex items-center gap-3 mb-4">
                <div class="w-10 h-10 bg-indigo-100 rounded-xl flex items-center justify-center flex-shrink-0">
                  <span class="text-indigo-600 font-bold text-lg">2</span>
                </div>
                <h3 class="text-lg font-semibold text-gray-900">📧 Confirm</h3>
              </div>
              <p class="text-gray-600 text-sm leading-relaxed">
                Instant confirmation with area alerts
              </p>
            </div>
            <div class="bg-white rounded-2xl p-6 border border-gray-200 hover:shadow-lg transition-shadow">
              <div class="flex items-center gap-3 mb-4">
                <div class="w-10 h-10 bg-indigo-100 rounded-xl flex items-center justify-center flex-shrink-0">
                  <span class="text-indigo-600 font-bold text-lg">3</span>
                </div>
                <h3 class="text-lg font-semibold text-gray-900">🔍 Discover</h3>
              </div>
              <p class="text-gray-600 text-sm leading-relaxed">
                Visual similarity matching + location search
              </p>
            </div>
            <div class="bg-white rounded-2xl p-6 border border-gray-200 hover:shadow-lg transition-shadow">
              <div class="flex items-center gap-3 mb-4">
                <div class="w-10 h-10 bg-indigo-100 rounded-xl flex items-center justify-center flex-shrink-0">
                  <span class="text-indigo-600 font-bold text-lg">4</span>
                </div>
                <h3 class="text-lg font-semibold text-gray-900">📱 Notify</h3>
              </div>
              <p class="text-gray-600 text-sm leading-relaxed">
                Smart multi-channel alerts when matches are found
              </p>
            </div>
            <div class="bg-white rounded-2xl p-6 border border-gray-200 hover:shadow-lg transition-shadow">
              <div class="flex items-center gap-3 mb-4">
                <div class="w-10 h-10 bg-indigo-100 rounded-xl flex items-center justify-center flex-shrink-0">
                  <span class="text-indigo-600 font-bold text-lg">5</span>
                </div>
                <h3 class="text-lg font-semibold text-gray-900">🤝 Connect</h3>
              </div>
              <p class="text-gray-600 text-sm leading-relaxed">
                Secure communication facilitation via email
              </p>
            </div>
            <div class="bg-white rounded-2xl p-6 border border-gray-200 hover:shadow-lg transition-shadow">
              <div class="flex items-center gap-3 mb-4">
                <div class="w-10 h-10 bg-green-100 rounded-xl flex items-center justify-center flex-shrink-0">
                  <span class="text-green-600 font-bold text-lg">✓</span>
                </div>
                <h3 class="text-lg font-semibold text-gray-900">✅ Recover</h3>
              </div>
              <p class="text-gray-600 text-sm leading-relaxed">
                Success tracking and community feedback
              </p>
            </div>
          </div>
        </div>
      </div>
      <!-- Why Findly Now Section -->
      <div class="py-20 bg-white border-t border-gray-100">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div class="text-center mb-16">
            <h2 class="text-3xl sm:text-4xl font-bold text-gray-900 mb-4">
              Why Findly Now?
            </h2>
            <p class="text-lg text-gray-600 max-w-2xl mx-auto">
              Purpose-built technology that turns loss into recovery
            </p>
          </div>
          <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-8">
            <div class="text-center">
              <div class="w-14 h-14 bg-indigo-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
                <svg
                  class="w-7 h-7 text-indigo-600"
                  fill="none"
                  stroke="currentColor"
                  viewBox="0 0 24 24"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z"
                  />
                </svg>
              </div>
              <h3 class="text-lg font-semibold text-gray-900 mb-2">Visual-First Discovery</h3>
              <p class="text-gray-600 text-sm leading-relaxed">
                Photo-centric approach eliminates description barriers. Show, don't tell.
              </p>
            </div>
            <div class="text-center">
              <div class="w-14 h-14 bg-indigo-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
                <svg
                  class="w-7 h-7 text-indigo-600"
                  fill="none"
                  stroke="currentColor"
                  viewBox="0 0 24 24"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M13 10V3L4 14h7v7l9-11h-7z"
                  />
                </svg>
              </div>
              <h3 class="text-lg font-semibold text-gray-900 mb-2">Real-Time Intelligence</h3>
              <p class="text-gray-600 text-sm leading-relaxed">
                Instant matching and notifications. Time is everything in recovery.
              </p>
            </div>
            <div class="text-center">
              <div class="w-14 h-14 bg-indigo-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
                <svg
                  class="w-7 h-7 text-indigo-600"
                  fill="none"
                  stroke="currentColor"
                  viewBox="0 0 24 24"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M9 12l2 2 4-4m5.618-4.016A11.955 11.955 0 0112 2.944a11.955 11.955 0 01-8.618 3.04A12.02 12.02 0 003 9c0 5.591 3.824 10.29 9 11.622 5.176-1.332 9-6.03 9-11.622 0-1.042-.133-2.052-.382-3.016z"
                  />
                </svg>
              </div>
              <h3 class="text-lg font-semibold text-gray-900 mb-2">Purpose-Built Security</h3>
              <p class="text-gray-600 text-sm leading-relaxed">
                Deep domain expertise in reunification workflows and privacy protection
              </p>
            </div>
            <div class="text-center">
              <div class="w-14 h-14 bg-indigo-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
                <svg
                  class="w-7 h-7 text-indigo-600"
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
              </div>
              <h3 class="text-lg font-semibold text-gray-900 mb-2">Global Recovery Network</h3>
              <p class="text-gray-600 text-sm leading-relaxed">
                Building the world's first intelligent Lost & Found ecosystem
              </p>
            </div>
          </div>
        </div>
      </div>
      <!-- For Organizations Section -->
      <div class="py-20 bg-gray-50">
        <div class="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
          <div class="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
            <div>
              <h2 class="text-3xl sm:text-4xl font-bold text-gray-900 mb-6">
                Enterprise-Grade for Venues
              </h2>
              <p class="text-lg text-gray-600 mb-8">
                Hotels, airports, transit systems, and venues managing hundreds of items daily. Reduce handling costs by 60% while improving customer satisfaction.
              </p>
              <ul class="space-y-4">
                <li class="flex items-start gap-3">
                  <div class="flex-shrink-0 w-6 h-6 bg-green-100 rounded-full flex items-center justify-center mt-0.5">
                    <svg
                      class="w-4 h-4 text-green-600"
                      fill="none"
                      stroke="currentColor"
                      viewBox="0 0 24 24"
                    >
                      <path
                        stroke-linecap="round"
                        stroke-linejoin="round"
                        stroke-width="2"
                        d="M5 13l4 4L19 7"
                      />
                    </svg>
                  </div>
                  <div>
                    <h4 class="font-semibold text-gray-900">Organization Feeds</h4>
                    <p class="text-gray-600 text-sm">
                      Public feed of all items found at your location
                    </p>
                  </div>
                </li>
                <li class="flex items-start gap-3">
                  <div class="flex-shrink-0 w-6 h-6 bg-green-100 rounded-full flex items-center justify-center mt-0.5">
                    <svg
                      class="w-4 h-4 text-green-600"
                      fill="none"
                      stroke="currentColor"
                      viewBox="0 0 24 24"
                    >
                      <path
                        stroke-linecap="round"
                        stroke-linejoin="round"
                        stroke-width="2"
                        d="M5 13l4 4L19 7"
                      />
                    </svg>
                  </div>
                  <div>
                    <h4 class="font-semibold text-gray-900">Team Management</h4>
                    <p class="text-gray-600 text-sm">Invite staff with role-based access control</p>
                  </div>
                </li>
                <li class="flex items-start gap-3">
                  <div class="flex-shrink-0 w-6 h-6 bg-green-100 rounded-full flex items-center justify-center mt-0.5">
                    <svg
                      class="w-4 h-4 text-green-600"
                      fill="none"
                      stroke="currentColor"
                      viewBox="0 0 24 24"
                    >
                      <path
                        stroke-linecap="round"
                        stroke-linejoin="round"
                        stroke-width="2"
                        d="M5 13l4 4L19 7"
                      />
                    </svg>
                  </div>
                  <div>
                    <h4 class="font-semibold text-gray-900">Free to Start</h4>
                    <p class="text-gray-600 text-sm">
                      Basic features free forever, upgrade for advanced tools
                    </p>
                  </div>
                </li>
              </ul>
            </div>
            <div class="bg-white rounded-2xl border border-gray-200 p-8 shadow-sm">
              <div class="aspect-video bg-gradient-to-br from-indigo-50 to-purple-50 rounded-xl flex items-center justify-center mb-6">
                <svg
                  class="w-20 h-20 text-indigo-600"
                  fill="none"
                  stroke="currentColor"
                  viewBox="0 0 24 24"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="1.5"
                    d="M19 21V5a2 2 0 00-2-2H7a2 2 0 00-2 2v16m14 0h2m-2 0h-5m-9 0H3m2 0h5M9 7h1m-1 4h1m4-4h1m-1 4h1m-5 10v-5a1 1 0 011-1h2a1 1 0 011 1v5m-4 0h4"
                  />
                </svg>
              </div>
              <h3 class="text-xl font-bold text-gray-900 mb-3 text-center">
                Join Pilot Organizations
              </h3>
              <p class="text-gray-600 text-center mb-6">
                Early access for venues. Help us build the best lost & found experience.
              </p>
              <button class="w-full px-6 py-3 bg-indigo-600 text-white font-medium rounded-xl hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200">
                Request Early Access
              </button>
            </div>
          </div>
        </div>
      </div>
      <!-- Recent Posts Section -->
      <div class="py-20 bg-white">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div class="flex flex-col sm:flex-row justify-between items-start sm:items-center mb-12 gap-2">
            <h2 class="text-3xl sm:text-4xl font-bold text-gray-900">Recent Posts</h2>
            <.link
              navigate={~p"/posts"}
              class="text-indigo-600 hover:text-indigo-800 hover:underline font-semibold text-base inline-flex items-center gap-1 touch-manipulation transition-all duration-200"
            >
              View All
              <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path
                  stroke-linecap="round"
                  stroke-linejoin="round"
                  stroke-width="2"
                  d="M9 5l7 7-7 7"
                />
              </svg>
            </.link>
          </div>

          <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-6">
            <%= if @recent_posts == [] do %>
              <div class="col-span-full text-center py-16">
                <div class="text-5xl mb-4">📭</div>
                <p class="text-xl text-gray-600 mb-6">No posts yet. Be the first to post!</p>
                <.link
                  navigate={~p"/posts/new"}
                  class="inline-block px-8 py-3.5 bg-indigo-600 text-white font-medium rounded-xl hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200"
                >
                  Create First Post
                </.link>
              </div>
            <% else %>
              <%= for post <- @recent_posts do %>
                <.link navigate={~p"/posts/#{post.id}"} class="block group touch-manipulation">
                  <div class="bg-white rounded-2xl border border-gray-200 overflow-hidden hover:shadow-lg transition-all h-full">
                    <!-- Image -->
                    <div class="aspect-square bg-gray-100 relative overflow-hidden">
                      <%= if post.thumbnail_url do %>
                        <img
                          src={post.thumbnail_url}
                          alt={post.caption || "Post image"}
                          class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
                          loading="lazy"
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
                    </div>
                    <!-- Details -->
                    <div class="p-4">
                      <p class="text-base text-gray-900 font-medium line-clamp-2 mb-3">
                        <%= post.caption || "No description" %>
                      </p>
                      <div class="flex items-center justify-between text-sm text-gray-500">
                        <div class="flex items-center gap-1">
                          <%= if post.location do %>
                            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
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
                            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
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
                        <span><%= format_date(post.inserted_at) %></span>
                      </div>
                    </div>
                  </div>
                </.link>
              <% end %>
            <% end %>
          </div>
        </div>
      </div>
    </div>
    """
  end

  defp format_date(%NaiveDateTime{} = datetime) do
    datetime
    |> NaiveDateTime.to_date()
    |> Date.to_string()
  end

  defp format_date(%DateTime{} = datetime) do
    datetime
    |> DateTime.to_date()
    |> Date.to_string()
  end
end
