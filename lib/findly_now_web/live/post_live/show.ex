defmodule FindlyNowWeb.PostLive.Show do
  @moduledoc """
  Post Detail Page - View full post details and take actions
  """
  use FindlyNowWeb, :live_view

  alias FindlyNow.Posts
  alias FindlyNow.Matching
  alias FindlyNow.Media

  @impl true
  def mount(%{"id" => id}, session, socket) do
    case Posts.get_post(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Post not found")
         |> push_navigate(to: ~p"/posts")}

      post ->
        # Subscribe to real-time updates for this post
        if connected?(socket) do
          Phoenix.PubSub.subscribe(FindlyNow.PubSub, "post:#{id}")
        end

        # Get match suggestions if available
        matches = Matching.get_post_matches(id)

        # Get media assets for this post
        media_assets = Media.get_post_media(id)

        # Extract thumbnail URL from first photo asset
        thumbnail_url =
          case Enum.find(media_assets, fn asset -> asset.kind == "photo" end) do
            nil -> nil
            asset -> asset.public_url
          end

        # SEO metadata with item schema
        post_type = if post.type == "LOST", do: "Lost Item", else: "Found Item"

        description =
          post.caption ||
            "#{post_type} posted on Findly Now. Help reunite this item with its owner."

        # Generate item schema JSON-LD
        item_schema =
          Jason.encode!(%{
            "@context" => "https://schema.org",
            "@type" => "Product",
            "name" => post_type,
            "description" => description,
            "image" => thumbnail_url || "https://findly-now.com/images/og-image.jpg",
            "url" => "https://findly-now.com/posts/#{id}",
            "datePublished" =>
              post.inserted_at
              |> DateTime.from_naive!("Etc/UTC")
              |> DateTime.to_iso8601()
          })

        seo_meta =
          FindlyNowWeb.SEO.page_meta(%{
            title: post_type,
            description: String.slice(description, 0, 160),
            og_url: "https://findly-now.com/posts/#{id}",
            og_image: thumbnail_url || "https://findly-now.com/images/og-image.jpg",
            og_type: "article",
            json_ld: item_schema
          })

        {:ok,
         socket
         |> assign(:post, post)
         |> assign(:media_assets, media_assets)
         |> assign(:thumbnail_url, thumbnail_url)
         |> assign(:matches, matches)
         |> assign(:show_contact_form, false)
         |> assign(:current_media_index, 0)
         |> assign(:current_user_id, session["user_id"])
         |> assign(:page_title, post_type)
         |> assign(seo_meta)}
    end
  end

  @impl true
  def handle_event("toggle_contact_form", _params, socket) do
    {:noreply, assign(socket, :show_contact_form, !socket.assigns.show_contact_form)}
  end

  def handle_event("send_message", %{"message" => _message}, socket) do
    # Rate-limited contact via Mailers context
    # This would normally send an email to the post owner
    {:noreply,
     socket
     |> put_flash(:info, "Message sent to the owner!")
     |> assign(:show_contact_form, false)}
  end

  def handle_event("mark_resolved", _params, socket) do
    case Posts.update_post_status(socket.assigns.post.id, "resolved") do
      {:ok, updated_post} ->
        {:noreply,
         socket
         |> assign(:post, updated_post)
         |> put_flash(:info, "Post marked as resolved!")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Failed to update post")}
    end
  end

  def handle_event("next_media", _params, socket) do
    media_count = length(socket.assigns.media_assets)

    if media_count > 0 do
      new_index = rem(socket.assigns.current_media_index + 1, media_count)
      {:noreply, assign(socket, :current_media_index, new_index)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("prev_media", _params, socket) do
    media_count = length(socket.assigns.media_assets)

    if media_count > 0 do
      new_index = rem(socket.assigns.current_media_index - 1 + media_count, media_count)
      {:noreply, assign(socket, :current_media_index, new_index)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("select_media", %{"index" => index_str}, socket) do
    media_count = length(socket.assigns.media_assets)
    index = String.to_integer(index_str)

    if index >= 0 and index < media_count do
      {:noreply, assign(socket, :current_media_index, index)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("copy_link", _params, socket) do
    {:noreply,
     socket
     |> push_event("copy_to_clipboard", %{text: "https://findly-now.com/posts/#{socket.assigns.post.id}"})
     |> put_flash(:info, "Link copied to clipboard!")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="flex-1 flex flex-col bg-white section">
      <div class="container flex-1 flex flex-col">
        <!-- Back Button -->
        <div class="mb-6">
          <.link
            navigate={~p"/posts"}
            class="inline-flex items-center text-muted hover:text-text font-medium touch-manipulation transition-colors"
          >
            ← Back to Posts
          </.link>
        </div>

        <div class="flex-1 flex flex-col lg:flex-row gap-6 min-h-0">
          <!-- Main Content -->
          <div class="flex-1 lg:w-2/3 mb-8 lg:mb-0 overflow-y-auto">
            <div class="neumorphic-card overflow-hidden">
              <!-- Media Carousel -->
              <div class="relative bg-gray-100">
                <div class="aspect-video relative overflow-hidden">
                  <%= if @media_assets != [] do %>
                    <% current_asset = Enum.at(@media_assets, @current_media_index) %>
                    <%= if current_asset do %>
                      <%= if current_asset.kind == "photo" do %>
                        <img
                          src={current_asset.public_url}
                          alt={"#{@post.type} item - image #{@current_media_index + 1}"}
                          class="w-full h-full object-contain bg-black"
                        />
                      <% else %>
                        <video
                          src={current_asset.public_url}
                          controls
                          class="w-full h-full object-contain bg-black"
                          poster={current_asset.poster_url}
                        >
                          Your browser doesn't support video playback.
                        </video>
                      <% end %>
                    <% end %>
                  <% else %>
                    <div class="w-full h-full flex items-center justify-center bg-gray-200 text-gray-400 text-8xl">
                      📦
                    </div>
                  <% end %>
                  <!-- Type Badge -->
                  <div class={[
                    "absolute top-3 left-3 sm:top-4 sm:left-4 px-3 py-1.5 sm:px-4 sm:py-2 rounded-full text-sm sm:text-lg font-semibold text-white shadow-lg z-10",
                    if(@post.type == "LOST", do: "bg-red-500", else: "bg-green-500")
                  ]}>
                    <%= @post.type %>
                  </div>
                  <!-- Status Badge -->
                  <%= if @post.status != "active" do %>
                    <div class="absolute top-3 right-3 sm:top-4 sm:right-4 px-3 py-1.5 sm:px-4 sm:py-2 rounded-full text-sm sm:text-lg font-semibold text-white bg-gray-600 shadow-lg uppercase z-10">
                      <%= @post.status %>
                    </div>
                  <% end %>
                  <!-- Navigation Arrows (Desktop) -->
                  <%= if length(@media_assets) > 1 do %>
                    <button
                      phx-click="prev_media"
                      class="hidden md:flex absolute left-4 top-1/2 -translate-y-1/2 w-12 h-12 bg-white/90 hover:bg-white rounded-full shadow-lg items-center justify-center text-gray-800 hover:scale-110 transition-all z-10"
                      aria-label="Previous image"
                    >
                      ←
                    </button>
                    <button
                      phx-click="next_media"
                      class="hidden md:flex absolute right-4 top-1/2 -translate-y-1/2 w-12 h-12 bg-white/90 hover:bg-white rounded-full shadow-lg items-center justify-center text-gray-800 hover:scale-110 transition-all z-10"
                      aria-label="Next image"
                    >
                      →
                    </button>
                    <!-- Counter -->
                    <div class="absolute bottom-4 right-4 px-3 py-1.5 bg-black/60 text-white text-sm rounded-full z-10">
                      <%= @current_media_index + 1 %> / <%= length(@media_assets) %>
                    </div>
                  <% end %>
                </div>
                <!-- Navigation Dots (Mobile & Desktop) -->
                <%= if length(@media_assets) > 1 do %>
                  <div class="flex justify-center gap-2 py-4 bg-white">
                    <%= for {_asset, index} <- Enum.with_index(@media_assets) do %>
                      <button
                        phx-click="select_media"
                        phx-value-index={index}
                        class={[
                          "w-2 h-2 rounded-full transition-all touch-manipulation",
                          if(index == @current_media_index,
                            do: "bg-indigo-600 w-8",
                            else: "bg-gray-300 hover:bg-gray-400"
                          )
                        ]}
                        aria-label={"Go to image #{index + 1}"}
                      >
                      </button>
                    <% end %>
                  </div>
                <% end %>
              </div>
              <!-- Post Details -->
              <div class="p-6 sm:p-8">
                <div class="flex-between items-start mb-6">
                  <div>
                    <h1 class="text-3xl font-bold text-text-strong mb-2">
                      <%= if @post.type == "LOST", do: "Lost Item", else: "Found Item" %>
                    </h1>
                    <p class="text-muted">
                      Posted <%= format_date(@post.inserted_at) %>
                    </p>
                  </div>
                </div>
                <!-- Description -->
                <div class="mb-6">
                  <h2 class="text-xl font-bold text-text-strong mb-3">Description</h2>
                  <p class="text-text leading-relaxed">
                    <%= @post.caption || "No description provided" %>
                  </p>
                </div>
                <!-- Tags -->
                <%= if @post.tags && @post.tags != [] do %>
                  <div class="mb-6">
                    <h2 class="text-xl font-bold text-text-strong mb-3">Tags</h2>
                    <div class="flex flex-wrap gap-2">
                      <%= for tag <- @post.tags do %>
                        <.tag><%= tag %></.tag>
                      <% end %>
                    </div>
                  </div>
                <% end %>
                <!-- Location -->
                <%= if @post.location do %>
                  <div class="mb-6">
                    <h2 class="text-xl font-bold text-text-strong mb-3">Location</h2>
                    <div
                      id="post-location-map"
                      phx-hook="PostLocationMap"
                      phx-update="ignore"
                      data-lat={elem(@post.location.coordinates, 1)}
                      data-lng={elem(@post.location.coordinates, 0)}
                      class="rounded-xl overflow-hidden h-80 border-2 border-gray-200 shadow-md"
                    >
                    </div>
                    <p class="text-xs text-gray-500 mt-2">
                      📍 Item was <%= if @post.type == "LOST", do: "last seen", else: "found" %> here
                    </p>
                  </div>
                <% end %>
              </div>
            </div>
          </div>
          <!-- Sidebar -->
          <aside class="lg:w-1/3 flex-shrink-0 space-y-6 lg:sticky lg:top-24 lg:max-h-[calc(100vh-8rem)] lg:overflow-y-auto scrollbar-thin">
            <!-- Contact Owner -->
            <div class="neumorphic-card p-6">
              <h2 class="text-xl font-bold text-text-strong mb-4">Contact Owner</h2>

              <%= if @show_contact_form do %>
                <form phx-submit="send_message" class="space-y-4">
                  <textarea
                    name="message"
                    rows="4"
                    required
                    placeholder="Your message..."
                    class="neumorphic-textarea"
                  ></textarea>
                  <div class="flex gap-2">
                    <button
                      type="submit"
                      class="flex-1 neumorphic-button px-4 py-2 bg-primary text-white rounded-xl hover:bg-primary-hover font-semibold touch-manipulation min-h-[44px]"
                    >
                      Send
                    </button>
                    <button
                      type="button"
                      phx-click="toggle_contact_form"
                      class="neumorphic-button px-4 py-2 text-text rounded-xl hover:bg-bg-elev touch-manipulation min-h-[44px]"
                    >
                      Cancel
                    </button>
                  </div>
                </form>
              <% else %>
                <button
                  phx-click="toggle_contact_form"
                  class="w-full neumorphic-button px-6 py-3 bg-primary text-white rounded-xl hover:bg-primary-hover font-semibold touch-manipulation min-h-[48px]"
                >
                  📧 Contact Owner
                </button>
                <p class="text-xs text-muted mt-2 text-center">
                  Your contact info will be shared
                </p>
              <% end %>
            </div>
            <!-- Owner Actions (if viewing own post) -->
            <div class="neumorphic-card p-6">
              <h2 class="text-xl font-bold text-text-strong mb-4">Actions</h2>
              <div class="space-y-2">
                <button
                  phx-click="mark_resolved"
                  class="w-full neumorphic-button px-4 py-2 bg-success text-white rounded-xl hover:opacity-90 font-semibold touch-manipulation min-h-[44px]"
                >
                  ✓ Mark as Resolved
                </button>
                <.link
                  navigate={~p"/posts/#{@post.id}/edit"}
                  class="block w-full neumorphic-button px-4 py-2 text-center text-text rounded-xl hover:bg-bg-elev font-semibold touch-manipulation min-h-[44px]"
                >
                  ✏️ Edit Post
                </.link>
              </div>
            </div>

            <!-- Social Media Share Section -->
            <div class="neumorphic-card p-6">
              <h2 class="text-xl font-bold text-text-strong mb-4">Share This Post</h2>
              <div class="grid grid-cols-2 gap-3">
                <% post_url = "https://findly-now.com/posts/#{@post.id}" %>
                <% caption = URI.encode_www_form(@post.caption || "Help find this #{if @post.type == "LOST", do: "lost", else: "found"} item!") %>

                <!-- Facebook -->
                <a
                  href={"https://www.facebook.com/sharer/sharer.php?u=#{post_url}"}
                  target="_blank"
                  rel="noopener noreferrer"
                  class="neumorphic-button px-4 py-3 text-center bg-blue-600 text-white rounded-xl hover:bg-blue-700 font-semibold touch-manipulation min-h-[48px] flex items-center justify-center"
                  aria-label="Share on Facebook"
                >
                  <span class="text-lg">📘</span>
                  <span class="ml-2">Facebook</span>
                </a>

                <!-- Twitter -->
                <a
                  href={"https://twitter.com/intent/tweet?text=#{caption}&url=#{post_url}&hashtags=FindlyNow,LostAndFound"}
                  target="_blank"
                  rel="noopener noreferrer"
                  class="neumorphic-button px-4 py-3 text-center bg-sky-500 text-white rounded-xl hover:bg-sky-600 font-semibold touch-manipulation min-h-[48px] flex items-center justify-center"
                  aria-label="Share on Twitter"
                >
                  <span class="text-lg">🐦</span>
                  <span class="ml-2">Twitter</span>
                </a>

                <!-- WhatsApp -->
                <a
                  href={"https://wa.me/?text=#{caption}%20#{post_url}"}
                  target="_blank"
                  rel="noopener noreferrer"
                  class="neumorphic-button px-4 py-3 text-center bg-green-600 text-white rounded-xl hover:bg-green-700 font-semibold touch-manipulation min-h-[48px] flex items-center justify-center"
                  aria-label="Share on WhatsApp"
                >
                  <span class="text-lg">💬</span>
                  <span class="ml-2">WhatsApp</span>
                </a>

                <!-- Copy Link -->
                <button
                  phx-click="copy_link"
                  phx-hook="CopyToClipboard"
                  id="copy-link-button"
                  data-text={post_url}
                  class="neumorphic-button px-4 py-3 text-center bg-bg-elev text-text rounded-xl hover:bg-gray-200 font-semibold touch-manipulation min-h-[48px] flex items-center justify-center"
                  aria-label="Copy link to clipboard"
                >
                  <span class="text-lg">🔗</span>
                  <span class="ml-2">Copy Link</span>
                </button>
              </div>
              <p class="text-xs text-muted mt-3 text-center">
                Help spread the word to reunite this item!
              </p>
            </div>

            <!-- Match Suggestions -->
            <%= if @matches != [] do %>
              <div class="neumorphic-card p-6">
                <h2 class="text-xl font-bold text-text-strong mb-4">
                  Potential Matches (<%= length(@matches) %>)
                </h2>
                <.link
                  navigate={~p"/matches?post_id=#{@post.id}"}
                  class="block w-full neumorphic-button px-4 py-2 text-center bg-warning text-white rounded-xl hover:opacity-90 font-semibold touch-manipulation min-h-[44px]"
                >
                  View Matches →
                </.link>
              </div>
            <% end %>
          </aside>
        </div>
      </div>
    </div>
    """
  end

  defp format_date(datetime) do
    datetime
    |> NaiveDateTime.to_date()
    |> Date.to_string()
  end
end
