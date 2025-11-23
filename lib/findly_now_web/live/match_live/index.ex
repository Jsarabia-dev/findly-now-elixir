defmodule FindlyNowWeb.MatchLive.Index do
  @moduledoc """
  Matches View - Review and confirm AI-powered match suggestions
  """
  use FindlyNowWeb, :live_view

  alias FindlyNow.Matching
  alias FindlyNow.Posts
  alias FindlyNow.Media

  @impl true
  def mount(params, session, socket) do
    # Get user_id from session - redirect if not authenticated
    user_id = session["user_id"]

    if is_nil(user_id) do
      {:ok,
       socket
       |> put_flash(:error, "Please sign in to view matches")
       |> redirect(to: ~p"/auth")}
    else
      # Get matches for specific post or all user matches
      raw_matches =
        if post_id = params["post_id"] do
          Matching.get_post_matches(post_id)
        else
          Matching.get_user_matches(user_id)
        end

      # Enrich matches with full post details and media
      matches = enrich_matches_with_details(raw_matches)

      # SEO metadata (private page)
      seo_meta =
        FindlyNowWeb.SEO.page_meta(%{
          title: "Match Suggestions",
          description: "AI-powered match suggestions for your lost and found posts",
          og_url: "https://findly-now.com/matches",
          robots: "noindex, nofollow"
        })

      {:ok,
       socket
       |> assign(:matches, matches)
       |> assign(:selected_match, nil)
       |> assign(:current_user_id, user_id)
       |> assign(:page_title, "Match Suggestions")
       |> assign(seo_meta)}
    end
  end

  @impl true
  def handle_event("confirm_match", %{"id" => match_id}, socket) do
    case Matching.confirm_match(match_id) do
      {:ok, _} ->
        matches =
          Enum.reject(socket.assigns.matches, fn m -> m.id == String.to_integer(match_id) end)

        {:noreply,
         socket
         |> assign(:matches, matches)
         |> put_flash(:info, "Match confirmed! The owner has been notified.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Failed to confirm match")}
    end
  end

  def handle_event("reject_match", %{"id" => match_id}, socket) do
    case Matching.reject_match(match_id) do
      {:ok, _} ->
        matches =
          Enum.reject(socket.assigns.matches, fn m -> m.id == String.to_integer(match_id) end)

        {:noreply,
         socket
         |> assign(:matches, matches)
         |> put_flash(:info, "Match rejected")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Failed to reject match")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="bg-white py-8 min-h-screen">
      <div class="max-w-6xl mx-auto px-4">
        <!-- Header -->
        <div class="flex justify-between items-center mb-8">
          <div>
            <h1 class="text-4xl font-bold text-gray-900">Match Suggestions</h1>
            <p class="text-gray-600 mt-2">AI-powered matches between lost and found items</p>
          </div>
          <.link
            navigate={~p"/dashboard"}
            class="neumorphic-button px-6 py-3 text-gray-700 rounded-xl hover:bg-gray-100 font-semibold"
          >
            ← Dashboard
          </.link>
        </div>

        <%= if @matches == [] do %>
          <div class="neumorphic-card p-12 text-center">
            <div class="text-6xl mb-4">🎯</div>
            <h3 class="text-2xl font-bold text-gray-900 mb-2">No matches yet</h3>
            <p class="text-gray-600 mb-6">
              Our AI analyzes posts continuously to find potential matches.
              Check back soon!
            </p>
            <.link
              navigate={~p"/posts"}
              class="inline-block neumorphic-button px-8 py-3 bg-indigo-600 text-white rounded-xl hover:bg-indigo-700 font-semibold"
            >
              Browse Posts
            </.link>
          </div>
        <% else %>
          <div class="space-y-6">
            <%= for match <- @matches do %>
              <div class="neumorphic-card overflow-hidden">
                <div class="p-6">
                  <div class="flex items-start gap-6">
                    <!-- Match Score Circle -->
                    <div class="flex-shrink-0">
                      <div class={"w-24 h-24 rounded-full flex items-center justify-center text-white font-bold text-3xl shadow-xl #{score_gradient(match.score)}"}>
                        <%= match.score %>%
                      </div>
                      <p class="text-center text-sm text-gray-600 mt-2 font-medium">
                        <%= score_label(match.score) %>
                      </p>
                    </div>
                    <!-- Match Details -->
                    <div class="flex-1">
                      <h3 class="text-2xl font-bold text-gray-900 mb-3">Potential Match</h3>
                      <!-- Match Reasons -->
                      <div class="bg-yellow-50 border-l-4 border-yellow-400 p-4 rounded-lg mb-4">
                        <h4 class="font-semibold text-gray-900 mb-2">Why this might match:</h4>
                        <ul class="space-y-1">
                          <%= for reason <- match.reasons do %>
                            <li class="flex items-start">
                              <span class="text-yellow-600 mr-2">✓</span>
                              <span class="text-gray-700"><%= reason %></span>
                            </li>
                          <% end %>
                        </ul>
                      </div>
                      <!-- Matched Posts Comparison -->
                      <div class="grid grid-cols-2 gap-4 mb-4">
                        <!-- LOST Post -->
                        <div class="bg-white rounded-2xl border-2 border-red-200 p-4 shadow-sm">
                          <div class="flex items-center gap-2 mb-2">
                            <span class="px-2 py-1 bg-red-500 text-white text-xs font-semibold rounded-full">
                              LOST
                            </span>
                            <h4 class="font-semibold text-gray-900">Lost Item</h4>
                          </div>
                          <div class="aspect-video bg-gray-100 rounded-lg mb-2 overflow-hidden">
                            <%= if match.lost_thumbnail do %>
                              <img
                                src={match.lost_thumbnail}
                                alt="Lost item"
                                class="w-full h-full object-cover"
                              />
                            <% else %>
                              <div class="w-full h-full flex items-center justify-center text-gray-400 text-4xl">
                                😢
                              </div>
                            <% end %>
                          </div>
                          <p class="text-sm text-gray-700 line-clamp-2 mb-2">
                            <%= if match.lost_post do %>
                              <%= match.lost_post.caption || "No description" %>
                            <% else %>
                              No post details available
                            <% end %>
                          </p>
                          <%= if match.lost_post && match.lost_post.tags && match.lost_post.tags != [] do %>
                            <div class="flex flex-wrap gap-1">
                              <%= for tag <- Enum.take(match.lost_post.tags, 3) do %>
                                <span class="px-2 py-0.5 bg-gray-100 text-gray-600 text-xs rounded-full">
                                  <%= tag %>
                                </span>
                              <% end %>
                            </div>
                          <% end %>
                        </div>
                        <!-- FOUND Post -->
                        <div class="bg-white rounded-2xl border-2 border-green-200 p-4 shadow-sm">
                          <div class="flex items-center gap-2 mb-2">
                            <span class="px-2 py-1 bg-green-500 text-white text-xs font-semibold rounded-full">
                              FOUND
                            </span>
                            <h4 class="font-semibold text-gray-900">Found Item</h4>
                          </div>
                          <div class="aspect-video bg-gray-100 rounded-lg mb-2 overflow-hidden">
                            <%= if match.found_thumbnail do %>
                              <img
                                src={match.found_thumbnail}
                                alt="Found item"
                                class="w-full h-full object-cover"
                              />
                            <% else %>
                              <div class="w-full h-full flex items-center justify-center text-gray-400 text-4xl">
                                🎉
                              </div>
                            <% end %>
                          </div>
                          <p class="text-sm text-gray-700 line-clamp-2 mb-2">
                            <%= if match.found_post do %>
                              <%= match.found_post.caption || "No description" %>
                            <% else %>
                              No post details available
                            <% end %>
                          </p>
                          <%= if match.found_post && match.found_post.tags && match.found_post.tags != [] do %>
                            <div class="flex flex-wrap gap-1">
                              <%= for tag <- Enum.take(match.found_post.tags, 3) do %>
                                <span class="px-2 py-0.5 bg-gray-100 text-gray-600 text-xs rounded-full">
                                  <%= tag %>
                                </span>
                              <% end %>
                            </div>
                          <% end %>
                        </div>
                      </div>
                      <!-- Actions -->
                      <div class="flex gap-3">
                        <button
                          phx-click="confirm_match"
                          phx-value-id={match.id}
                          class="flex-1 neumorphic-button px-6 py-3 bg-green-600 text-white rounded-xl hover:bg-green-700 font-semibold"
                        >
                          ✓ This is a Match!
                        </button>
                        <button
                          phx-click="reject_match"
                          phx-value-id={match.id}
                          class="flex-1 neumorphic-button px-6 py-3 bg-red-600 text-white rounded-xl hover:bg-red-700 font-semibold"
                        >
                          ✗ Not a Match
                        </button>
                      </div>
                    </div>
                  </div>
                </div>
              </div>
            <% end %>
          </div>
        <% end %>
      </div>
    </div>
    """
  end

  # Enrich matches with full post details and thumbnails
  defp enrich_matches_with_details(matches) do
    Enum.map(matches, fn match ->
      # Get full post data
      lost_post = Posts.get_post(match.lost_post_id)
      found_post = Posts.get_post(match.found_post_id)

      # Get media assets
      lost_media = Media.get_post_media(match.lost_post_id)
      found_media = Media.get_post_media(match.found_post_id)

      # Extract first photo thumbnail
      lost_thumbnail =
        case Enum.find(lost_media, fn asset -> asset.kind == "photo" end) do
          nil -> nil
          asset -> asset.public_url
        end

      found_thumbnail =
        case Enum.find(found_media, fn asset -> asset.kind == "photo" end) do
          nil -> nil
          asset -> asset.public_url
        end

      # Add enriched data to match
      Map.merge(match, %{
        lost_post: lost_post,
        found_post: found_post,
        lost_thumbnail: lost_thumbnail,
        found_thumbnail: found_thumbnail
      })
    end)
  end

  defp score_gradient(score) when score >= 80,
    do: "bg-gradient-to-br from-green-400 to-green-600"

  defp score_gradient(score) when score >= 60,
    do: "bg-gradient-to-br from-yellow-400 to-yellow-600"

  defp score_gradient(_score), do: "bg-gradient-to-br from-orange-400 to-orange-600"

  defp score_label(score) when score >= 80, do: "Excellent"
  defp score_label(score) when score >= 60, do: "Good"
  defp score_label(_score), do: "Fair"
end
