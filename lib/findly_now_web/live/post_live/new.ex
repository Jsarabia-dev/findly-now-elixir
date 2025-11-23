defmodule FindlyNowWeb.PostLive.New do
  @moduledoc """
  Post Creation Wizard - Multi-step form for creating LOST/FOUND posts
  """
  use FindlyNowWeb, :live_view
  require Logger

  alias FindlyNow.Posts
  alias FindlyNow.Media
  alias FindlyNow.Infrastructure.Storage.SupabaseStorage

  @impl true
  def mount(params, session, socket) do
    # Get post type from params (LOST or FOUND)
    post_type = params["type"] || "LOST"
    user_id = session["user_id"]

    # If no user_id, redirect to auth page
    if is_nil(user_id) do
      {:ok,
       socket
       |> put_flash(:error, "Please sign in to create a post")
       |> redirect(to: ~p"/auth")}
    else
      # Suggested tags for quick selection
      suggested_tags = [
        # Electronics
        "Phone",
        "Laptop",
        "Tablet",
        "Headphones",
        "Charger",
        "Keys",
        "AirPods",
        # Personal Items
        "Wallet",
        "ID",
        "Passport",
        "Credit Card",
        "Watch",
        "Glasses",
        # Accessories
        "Sunglasses",
        "Jewelry",
        "Ring",
        "Necklace",
        "Bracelet",
        "Earrings",
        # Bags
        "Backpack",
        "Purse",
        "Luggage",
        "Briefcase",
        "Handbag",
        # Clothing
        "Jacket",
        "Hat",
        "Scarf",
        "Gloves",
        "Shoes",
        # Documents
        "Papers",
        "Notebook",
        "Book",
        "Documents",
        # Pets
        "Dog",
        "Cat",
        "Pet"
      ]

      {:ok,
       socket
       |> assign(:editing, false)
       |> assign(:post_id, nil)
       |> assign(:existing_media, [])
       |> assign(:post_type, post_type)
       |> assign(:title, "")
       |> assign(:caption, "")
       |> assign(:tags, [])
       |> assign(:tag_search, "")
       |> assign(:suggested_tags, suggested_tags)
       |> assign(:location, nil)
       |> assign(:location_name, nil)
       |> assign(:location_address, nil)
       |> assign(:user_id, user_id)
       |> assign(:current_user_id, user_id)
       |> assign(:submitting, false)
       |> assign(:show_success_modal, false)
       |> assign(:created_post_id, nil)
       |> assign(:page_title, "Report #{post_type} Item")
       |> assign(:upload_errors, [])
       |> allow_upload(:media,
         accept: ~w(image/jpeg image/png image/heic video/mp4 video/quicktime),
         max_entries: 10,
         # Max for videos
         max_file_size: 100_000_000,
         auto_upload: false
       )}
    end
  end

  @impl true
  def handle_params(params, _uri, socket) do
    case params["id"] do
      nil ->
        # Create mode: Reset form state when navigating (e.g., "Create Another" button)
        # This ensures uploads and form fields are cleared for the next post
        post_type = params["type"] || socket.assigns[:post_type] || "LOST"

        {:noreply,
         socket
         |> assign(:editing, false)
         |> assign(:post_id, nil)
         |> assign(:existing_media, [])
         |> assign(:post_type, post_type)
         |> assign(:title, "")
         |> assign(:caption, "")
         |> assign(:tags, [])
         |> assign(:tag_search, "")
         |> assign(:location, nil)
         |> assign(:location_name, nil)
         |> assign(:location_address, nil)
         |> assign(:submitting, false)
         |> assign(:show_success_modal, false)
         |> assign(:created_post_id, nil)
         |> assign(:upload_errors, [])
         |> assign(:page_title, "Report #{post_type} Item")}

      post_id ->
        # Edit mode: Load existing post and pre-populate form
        case Posts.get_post(post_id) do
          nil ->
            {:noreply,
             socket
             |> put_flash(:error, "Post not found")
             |> redirect(to: ~p"/")}

          post ->
            # Load media assets for this post
            media_assets = Media.get_post_media(post_id)

            # Parse location if it exists
            {location, location_name, location_address} =
              case post.location do
                %Geo.Point{coordinates: {lng, lat}} ->
                  {%{lat: lat, lng: lng}, nil, nil}

                _ ->
                  {nil, nil, nil}
              end

            {:noreply,
             socket
             |> assign(:editing, true)
             |> assign(:post_id, post.id)
             |> assign(:existing_media, media_assets)
             |> assign(:post_type, post.type)
             |> assign(:title, post.title || "")
             |> assign(:caption, post.caption || "")
             |> assign(:tags, post.tags || [])
             |> assign(:tag_search, "")
             |> assign(:location, location)
             |> assign(:location_name, location_name)
             |> assign(:location_address, location_address)
             |> assign(:submitting, false)
             |> assign(:show_success_modal, false)
             |> assign(:created_post_id, nil)
             |> assign(:upload_errors, [])
             |> assign(:page_title, "Edit #{post.type} Post")}
        end
    end
  end

  @impl true
  def handle_event("select_type", %{"type" => type}, socket) do
    {:noreply, assign(socket, :post_type, type)}
  end

  def handle_event("update_title", params, socket) do
    title = params["title"] || ""
    {:noreply, assign(socket, :title, title)}
  end

  def handle_event("update_caption", params, socket) do
    caption = params["caption"] || ""
    {:noreply, assign(socket, :caption, caption)}
  end

  def handle_event("update_tag_search", %{"tag" => search}, socket) do
    {:noreply, assign(socket, :tag_search, search)}
  end

  def handle_event("update_tag_search", _params, socket) do
    {:noreply, socket}
  end

  def handle_event("add_tag_on_enter", %{"tag" => tag}, socket) when tag != "" do
    tags = [tag | socket.assigns.tags] |> Enum.uniq()
    {:noreply, socket |> assign(:tags, tags) |> assign(:tag_search, "")}
  end

  def handle_event("add_tag_on_enter", _params, socket) do
    {:noreply, socket}
  end

  def handle_event("add_tag_from_input", %{"tag" => tag}, socket) when tag != "" do
    tags = [tag | socket.assigns.tags] |> Enum.uniq()
    {:noreply, socket |> assign(:tags, tags) |> assign(:tag_search, "")}
  end

  def handle_event("add_tag_from_input", _params, socket) do
    {:noreply, socket}
  end

  def handle_event("remove_tag", %{"tag" => tag}, socket) do
    tags = Enum.reject(socket.assigns.tags, &(&1 == tag))
    {:noreply, assign(socket, :tags, tags)}
  end

  def handle_event("add_tag_from_suggestion", %{"tag" => tag}, socket) when tag != "" do
    tags = [tag | socket.assigns.tags] |> Enum.uniq()
    {:noreply, socket |> assign(:tags, tags) |> assign(:tag_search, "")}
  end

  def handle_event("add_tag_from_suggestion", _params, socket) do
    {:noreply, socket}
  end

  def handle_event("set_location", %{"lat" => lat, "lng" => lng}, socket) do
    {:noreply, assign(socket, :location, %{lat: lat, lng: lng})}
  end

  def handle_event(
        "location_selected",
        %{"lat" => lat, "lng" => lng, "address" => address, "name" => name},
        socket
      ) do
    {:noreply,
     socket
     |> assign(:location, %{lat: lat, lng: lng})
     |> assign(:location_name, name)
     |> assign(:location_address, address)}
  end

  def handle_event("validate", params, socket) do
    # Count photos and videos
    {photo_count, video_count, errors} =
      Enum.reduce(socket.assigns.uploads.media.entries, {0, 0, []}, fn entry, {p, v, errs} ->
        is_video = String.starts_with?(entry.client_type, "video/")

        # Check file size limits
        size_error =
          cond do
            !is_video and entry.client_size > 10_000_000 ->
              ["#{entry.client_name}: Photos must be under 10MB"]

            is_video and entry.client_size > 100_000_000 ->
              ["#{entry.client_name}: Videos must be under 100MB"]

            true ->
              []
          end

        if is_video do
          {p, v + 1, errs ++ size_error}
        else
          {p + 1, v, errs ++ size_error}
        end
      end)

    # Check count limits
    count_errors =
      cond do
        photo_count == 0 -> ["At least 1 photo is required"]
        photo_count > 7 -> ["Maximum 7 photos allowed (currently #{photo_count})"]
        video_count > 3 -> ["Maximum 3 videos allowed (currently #{video_count})"]
        true -> []
      end

    # Check title length
    title_error =
      if String.length(params["title"] || "") > 50 do
        ["Title must be 50 characters or less"]
      else
        []
      end

    # Check caption length
    caption_error =
      if String.length(params["caption"] || "") > 150 do
        ["Caption must be 150 characters or less"]
      else
        []
      end

    # Check tag count and lengths
    tag_errors =
      if length(socket.assigns.tags) > 10 do
        ["Maximum 10 tags allowed"]
      else
        socket.assigns.tags
        |> Enum.filter(fn tag -> String.length(tag) > 30 end)
        |> Enum.map(fn tag -> "Tag '#{tag}' exceeds 30 character limit" end)
      end

    all_errors = errors ++ count_errors ++ title_error ++ caption_error ++ tag_errors

    {:noreply, assign(socket, :upload_errors, all_errors)}
  end

  def handle_event("cancel-upload", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :media, ref)}
  end

  def handle_event("submit_post", _params, socket) do
    # Count photos from new uploads
    new_photo_count =
      socket.assigns.uploads.media.entries
      |> Enum.count(fn entry -> !String.starts_with?(entry.client_type, "video/") end)

    # Count existing photos (in edit mode)
    existing_photo_count =
      if socket.assigns.editing do
        socket.assigns.existing_media
        |> Enum.count(fn media -> media.kind == "photo" end)
      else
        0
      end

    total_photo_count = new_photo_count + existing_photo_count

    cond do
      # Validate at least 1 photo (new or existing)
      total_photo_count == 0 ->
        {:noreply,
         socket
         |> put_flash(:error, "At least 1 photo is required.")
         |> assign(:upload_errors, ["At least 1 photo is required"])}

      # Validate FOUND posts must have location
      socket.assigns.post_type == "FOUND" and is_nil(socket.assigns.location) ->
        {:noreply,
         socket
         |> put_flash(:error, "Location is required for FOUND posts. Please set the location.")
         |> assign(:upload_errors, ["Location is required for FOUND posts"])}

      # Validate no errors present
      socket.assigns.upload_errors != [] ->
        {:noreply,
         socket
         |> put_flash(:error, "Please fix validation errors before submitting.")}

      # All validations passed
      true ->
        # Set submitting state and trigger re-render
        # Then send message to self to do actual work
        send(self(), :do_submit_post)
        {:noreply, assign(socket, :submitting, true)}
    end
  end

  def handle_event("close_success_modal", _params, socket) do
    post_id = socket.assigns.created_post_id

    {:noreply,
     socket
     |> assign(:show_success_modal, false)
     |> push_navigate(to: ~p"/posts/#{post_id}")}
  end

  @impl true
  def handle_info(:do_submit_post, socket) do
    if socket.assigns.editing do
      # Edit mode: Update existing post
      handle_update_post(socket)
    else
      # Create mode: Create new post
      handle_create_post(socket)
    end
  end

  defp handle_create_post(socket) do
    # Get user_id from assigns (set in mount, guaranteed to exist due to mount check)
    user_id = socket.assigns[:user_id] ||
      raise "user_id not set in socket assigns - authentication check failed"

    # Create post via API
    attrs = %{
      type: socket.assigns.post_type,
      title: socket.assigns.title,
      caption: socket.assigns.caption,
      tags: socket.assigns.tags,
      status: "active"
    }

    # Add location if present (required for FOUND posts, validated in submit_post event)
    attrs =
      if socket.assigns.location do
        Map.put(attrs, :location, socket.assigns.location)
      else
        attrs
      end

    case Posts.create_post(user_id, attrs) do
      {:ok, post} ->
        # Process uploaded files
        uploaded_files =
          consume_uploaded_entries(socket, :media, fn %{path: path}, entry ->
            # Determine file type from content type
            kind =
              case entry.client_type do
                "video/" <> _ -> "video"
                _ -> "photo"
              end

            # Generate unique storage path
            ext = Path.extname(entry.client_name)
            storage_path = "posts/#{post.id}/#{Ecto.UUID.generate()}#{ext}"

            # Read file contents
            case File.read(path) do
              {:ok, file_binary} ->
                # Upload to Supabase Storage
                case SupabaseStorage.upload_file(storage_path, file_binary,
                       content_type: entry.client_type
                     ) do
                  {:ok, public_url} ->
                    # Create media asset record
                    case Media.create_media_asset(%{
                           kind: kind,
                           storage_path: storage_path,
                           public_url: public_url,
                           post_id: post.id,
                           order_index: entry.upload_ref |> :erlang.phash2() |> rem(100)
                         }) do
                      {:ok, media_asset} ->
                        {:ok, media_asset}

                      {:error, changeset} ->
                        Logger.error("[PostLive.New] Failed to create MediaAsset",
                          post_id: post.id,
                          filename: entry.client_name,
                          errors: inspect(changeset.errors)
                        )

                        {:postpone, :error}
                    end

                  {:error, reason} ->
                    Logger.error("[PostLive.New] Supabase upload failed",
                      post_id: post.id,
                      filename: entry.client_name,
                      storage_path: storage_path,
                      error: inspect(reason)
                    )

                    {:postpone, :error}
                end

              {:error, reason} ->
                Logger.error("[PostLive.New] Failed to read file",
                  post_id: post.id,
                  filename: entry.client_name,
                  temp_path: path,
                  error: inspect(reason)
                )

                {:postpone, :error}
            end
          end)

        # Check if any uploads failed
        failed_uploads = Enum.filter(uploaded_files, &match?({:error, _}, &1))

        if length(failed_uploads) > 0 do
          Logger.error("[PostLive.New] Some file uploads failed",
            post_id: post.id,
            failed_count: length(failed_uploads),
            total_count: length(uploaded_files)
          )

          {:noreply,
           socket
           |> assign(:submitting, false)
           |> put_flash(:error, "Failed to upload some files. Please try again.")}
        else
          {:noreply,
           socket
           |> assign(:submitting, false)
           |> assign(:show_success_modal, true)
           |> assign(:created_post_id, post.id)}
        end

      {:error, changeset} ->
        Logger.error("[PostLive.New] Post creation failed",
          user_id: user_id,
          changeset_errors: inspect(changeset.errors),
          changeset_valid: changeset.valid?
        )

        # Extract and display actual validation errors
        error_msg =
          changeset
          |> Ecto.Changeset.traverse_errors(fn {msg, opts} ->
            Enum.reduce(opts, msg, fn {key, value}, acc ->
              String.replace(acc, "%{#{key}}", to_string(value))
            end)
          end)
          |> Enum.map(fn {field, errors} -> "#{field}: #{Enum.join(errors, ", ")}" end)
          |> Enum.join("; ")

        {:noreply,
         socket
         |> assign(:submitting, false)
         |> put_flash(:error, "Failed to create post: #{error_msg}")}
    end
  end

  defp handle_update_post(socket) do
    post_id = socket.assigns.post_id

    # First, fetch the post struct
    case Posts.get_post(post_id) do
      nil ->
        {:noreply,
         socket
         |> assign(:submitting, false)
         |> put_flash(:error, "Post not found")}

      post ->
        # Update post via API
        attrs = %{
          type: socket.assigns.post_type,
          title: socket.assigns.title,
          caption: socket.assigns.caption,
          tags: socket.assigns.tags
        }

        # Add location if present
        attrs =
          if socket.assigns.location do
            Map.put(attrs, :location, socket.assigns.location)
          else
            attrs
          end

        case Posts.update_post(post, attrs) do
          {:ok, post} ->
            # Process any new uploaded files (append to existing media)
            uploaded_files =
              consume_uploaded_entries(socket, :media, fn %{path: path}, entry ->
                kind =
                  case entry.client_type do
                    "video/" <> _ -> "video"
                    _ -> "photo"
                  end

                ext = Path.extname(entry.client_name)
                storage_path = "posts/#{post.id}/#{Ecto.UUID.generate()}#{ext}"

                case File.read(path) do
                  {:ok, file_binary} ->
                    case SupabaseStorage.upload_file(storage_path, file_binary,
                           content_type: entry.client_type
                         ) do
                      {:ok, public_url} ->
                        case Media.create_media_asset(%{
                               kind: kind,
                               storage_path: storage_path,
                               public_url: public_url,
                               post_id: post.id,
                               order_index: entry.upload_ref |> :erlang.phash2() |> rem(100)
                             }) do
                          {:ok, media_asset} ->
                            {:ok, media_asset}

                          {:error, changeset} ->
                            Logger.error("[PostLive.New] Failed to create MediaAsset during update",
                              post_id: post.id,
                              filename: entry.client_name,
                              errors: inspect(changeset.errors)
                            )

                            {:postpone, :error}
                        end

                      {:error, reason} ->
                        Logger.error("[PostLive.New] Supabase upload failed during update",
                          post_id: post.id,
                          filename: entry.client_name,
                          error: inspect(reason)
                        )

                        {:postpone, :error}
                    end

                  {:error, reason} ->
                    Logger.error("[PostLive.New] Failed to read file during update",
                      post_id: post.id,
                      filename: entry.client_name,
                      error: inspect(reason)
                    )

                    {:postpone, :error}
                end
              end)

            failed_uploads = Enum.filter(uploaded_files, &match?({:error, _}, &1))

            if length(failed_uploads) > 0 do
              {:noreply,
               socket
               |> assign(:submitting, false)
               |> put_flash(:error, "Failed to upload some files. Please try again.")}
            else
              {:noreply,
               socket
               |> assign(:submitting, false)
               |> assign(:show_success_modal, true)
               |> assign(:created_post_id, post.id)}
            end

          {:error, changeset} ->
            Logger.error("[PostLive.New] Post update failed",
              post_id: post_id,
              changeset_errors: inspect(changeset.errors)
            )

            error_msg =
              changeset
              |> Ecto.Changeset.traverse_errors(fn {msg, opts} ->
                Enum.reduce(opts, msg, fn {key, value}, acc ->
                  String.replace(acc, "%{#{key}}", to_string(value))
                end)
              end)
              |> Enum.map(fn {field, errors} -> "#{field}: #{Enum.join(errors, ", ")}" end)
              |> Enum.join("; ")

            {:noreply,
             socket
             |> assign(:submitting, false)
             |> put_flash(:error, "Failed to update post: #{error_msg}")}
        end
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <!-- Success Modal -->
    <div hidden={!@show_success_modal} class="fixed inset-0 z-50 overflow-y-auto">
      <div class="fixed inset-0 bg-gray-900/50 backdrop-blur-sm"></div>
      <div class="flex min-h-full items-center justify-center p-4">
        <div class="relative bg-white rounded-2xl shadow-xl max-w-md w-full p-8 text-center">
          <div class="text-6xl mb-4">
            <%= if @post_type == "LOST", do: "🔍", else: "✅" %>
          </div>
          <h2 class="text-2xl font-bold text-gray-900 mb-2">
            <%= if @editing, do: "Post Updated Successfully!", else: "Post Created Successfully!" %>
          </h2>
          <p class="text-lg text-gray-700 mb-2">
            Your <%= @post_type %> post has been <%= if @editing, do: "updated", else: "published" %>
          </p>
          <p class="text-sm text-gray-500 mb-6">
            The community will be notified and can help you reconnect!
          </p>
          <div class="flex gap-3 justify-center">
            <button
              type="button"
              phx-click="close_success_modal"
              class="px-6 py-2.5 bg-indigo-600 text-white font-medium rounded-lg hover:bg-indigo-700 transition-colors"
            >
              View Post
            </button>
            <.link
              patch={~p"/posts/new"}
              class="px-6 py-2.5 text-gray-700 border border-gray-300 font-medium rounded-lg hover:bg-gray-50 transition-colors"
            >
              Create Another
            </.link>
          </div>
        </div>
      </div>
    </div>

    <div class="min-h-screen bg-white py-8">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <!-- Header -->
        <div class="text-center mb-8">
          <h1 class="text-3xl sm:text-4xl font-bold text-gray-900 mb-2">
            Report in Under 15 Seconds
          </h1>
          <p class="text-gray-600">Photo-first lost & found reporting</p>
        </div>
        <!-- Flash Messages -->
        <%= if @flash["info"] do %>
          <div class="mb-6 bg-green-50 border border-green-200 text-green-800 rounded-xl p-4">
            <p class="text-sm font-medium"><%= @flash["info"] %></p>
          </div>
        <% end %>
        <%= if @flash["error"] do %>
          <div class="mb-6 bg-red-50 border border-red-200 text-red-800 rounded-xl p-4">
            <p class="text-sm font-medium"><%= @flash["error"] %></p>
          </div>
        <% end %>
        <!-- Single Form -->
        <form
          phx-change="validate"
          phx-submit="submit_post"
          class={[
            "bg-white rounded-2xl border border-gray-200 p-6 sm:p-8 shadow-sm space-y-6 transition-opacity duration-200",
            if(@submitting, do: "opacity-60 pointer-events-none", else: "")
          ]}
        >
          <!-- Type Selector -->
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-3">What happened?</label>
            <div class="grid grid-cols-2 gap-4">
              <button
                type="button"
                phx-click="select_type"
                phx-value-type="LOST"
                disabled={@submitting}
                class={[
                  "p-6 rounded-xl transition-all border-2 text-center",
                  if(@submitting,
                    do: "opacity-50 cursor-not-allowed",
                    else:
                      if(@post_type == "LOST",
                        do: "border-red-500 bg-red-50",
                        else: "border-gray-200 hover:border-gray-300 hover:shadow-md"
                      )
                  )
                ]}
              >
                <div class="text-4xl mb-2">😢</div>
                <h3 class="font-bold text-gray-900">I Lost Something</h3>
              </button>
              <button
                type="button"
                phx-click="select_type"
                phx-value-type="FOUND"
                disabled={@submitting}
                class={[
                  "p-6 rounded-xl transition-all border-2 text-center",
                  if(@submitting,
                    do: "opacity-50 cursor-not-allowed",
                    else:
                      if(@post_type == "FOUND",
                        do: "border-green-500 bg-green-50",
                        else: "border-gray-200 hover:border-gray-300 hover:shadow-md"
                      )
                  )
                ]}
              >
                <div class="text-4xl mb-2">🎉</div>
                <h3 class="font-bold text-gray-900">I Found Something</h3>
              </button>
            </div>
          </div>
          <!-- Photo Upload -->
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-3">
              Photo/Video <span class="text-red-600">*</span>
              <span class="text-gray-500 text-xs">(at least 1 photo required)</span>
            </label>
            <!-- Existing Media (Edit Mode Only) -->
            <%= if @editing and @existing_media != [] do %>
              <div class="mb-4">
                <p class="text-sm font-medium text-gray-600 mb-2">Existing Photos/Videos</p>
                <div class="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 gap-4">
                  <%= for media <- @existing_media do %>
                    <div class="relative group transition-all duration-200">
                      <div class="aspect-square overflow-hidden rounded-xl border-2 border-gray-300 shadow-md bg-white">
                        <img
                          src={media.public_url}
                          alt="Existing media"
                          class="w-full h-full object-cover"
                        />
                      </div>
                      <div class="absolute top-2 left-2 px-2 py-1 bg-green-600 text-white text-xs rounded-full font-medium">
                        Saved
                      </div>
                    </div>
                  <% end %>
                </div>
              </div>
            <% end %>
            <!-- Upload Area for New Media -->
            <div
              phx-drop-target={@uploads.media.ref}
              onclick={
                unless @submitting, do: "document.getElementById('#{@uploads.media.ref}').click()"
              }
              class={[
                "block border-2 border-dashed rounded-xl p-10 text-center transition-all bg-gradient-to-br from-indigo-50 to-purple-50",
                if(@submitting,
                  do: "border-gray-300 opacity-50 cursor-not-allowed",
                  else: "border-indigo-300 hover:border-indigo-500 hover:bg-indigo-50 cursor-pointer"
                )
              ]}
            >
              <%= if @uploads.media.entries == [] do %>
                <div>
                  <div class="text-6xl mb-4">📸</div>
                  <p class="text-lg font-semibold text-gray-900 mb-2">
                    <%= if @editing do %>
                      Add more photos/videos
                    <% else %>
                      Select or drop your photos/videos
                    <% end %>
                  </p>
                  <p class="text-sm text-gray-600 mb-1">
                    Click to browse • Drag & drop multiple files
                  </p>
                  <p class="text-xs text-gray-500 mb-2">
                    💡 Tip: Hold <strong>Ctrl</strong>
                    (Windows) or <strong>Cmd</strong>
                    (Mac) to select multiple files
                  </p>
                  <p class="text-xs text-gray-400">
                    Photos: JPG, PNG, HEIC (max 7 × 10MB) • Videos: MP4, MOV (max 3 × 100MB)
                  </p>
                </div>
              <% else %>
                <!-- File Previews Inside Upload Area -->
                <div class="space-y-3">
                  <div class="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 gap-4">
                    <%= for entry <- @uploads.media.entries do %>
                      <div class="relative group transition-all duration-200">
                        <div class="aspect-square overflow-hidden rounded-xl border-2 border-white shadow-lg bg-white group-hover:shadow-xl transition-all duration-200">
                          <.live_img_preview
                            entry={entry}
                            class="w-full h-full object-cover transition-transform duration-200 group-hover:scale-105"
                          />
                        </div>
                        <!-- Remove Button with smooth animation -->
                        <button
                          type="button"
                          phx-click="cancel-upload"
                          phx-value-ref={entry.ref}
                          class="absolute -top-2 -right-2 w-9 h-9 bg-red-500 text-white rounded-full hover:bg-red-600 hover:scale-110 active:scale-95 transition-all duration-200 ease-out shadow-lg hover:shadow-xl opacity-0 group-hover:opacity-100 flex items-center justify-center font-bold text-lg"
                        >
                          ×
                        </button>
                      </div>
                    <% end %>
                  </div>
                  <!-- Helper text -->
                  <p class="text-xs text-gray-500 text-center">
                    <span class="inline-flex items-center gap-1">
                      <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path
                          stroke-linecap="round"
                          stroke-linejoin="round"
                          stroke-width="2"
                          d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"
                        />
                      </svg>
                      Click the dropzone border to reselect files • Use × to remove individual files
                    </span>
                  </p>
                </div>
              <% end %>
              <.live_file_input upload={@uploads.media} class="hidden" />
            </div>
            <!-- Upload Errors -->
            <%= for entry <- @uploads.media.entries do %>
              <%= for err <- upload_errors(@uploads.media, entry) do %>
                <div class="mt-3 p-3 bg-red-50 border-l-4 border-red-500 rounded text-sm text-red-700 flex items-center gap-2">
                  <span class="text-lg">⚠️</span>
                  <span><%= error_to_string(err) %></span>
                </div>
              <% end %>
            <% end %>
          </div>
          <!-- Validation Errors -->
          <%= if @upload_errors != [] do %>
            <div class="p-4 bg-red-50 border border-red-200 rounded-xl">
              <div class="flex items-start gap-2">
                <svg
                  class="w-5 h-5 text-red-600 mt-0.5 flex-shrink-0"
                  fill="none"
                  stroke="currentColor"
                  viewBox="0 0 24 24"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z"
                  />
                </svg>
                <div>
                  <p class="text-sm font-medium text-red-900 mb-1">
                    Please fix the following issues:
                  </p>
                  <ul class="text-xs text-red-700 space-y-1">
                    <%= for error <- @upload_errors do %>
                      <li>• <%= error %></li>
                    <% end %>
                  </ul>
                </div>
              </div>
            </div>
          <% end %>
          <!-- Title -->
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-2">
              Title <span class="text-red-600">*</span>
              <span class="text-xs text-gray-500 ml-2">
                <%= String.length(@title) %>/50 characters
              </span>
            </label>
            <input
              type="text"
              name="title"
              value={@title}
              phx-change="update_title"
              disabled={@submitting}
              maxlength="50"
              placeholder="e.g., Black backpack with laptop"
              class={[
                "w-full px-4 py-3 text-gray-900 text-base border rounded-xl focus:outline-none focus:ring-2 focus:ring-indigo-500 placeholder:text-gray-400",
                if(String.length(@title) > 50, do: "border-red-500", else: "border-gray-300"),
                if(@submitting, do: "opacity-50 cursor-not-allowed", else: "")
              ]}
            />
            <p class="mt-1 text-xs text-gray-500">
              Quick identifier for the item (required)
            </p>
          </div>
          <!-- Additional Details -->
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-2">
              Additional Details (optional)
              <span class="text-xs text-gray-500 ml-2">
                <%= String.length(@caption) %>/150 characters
              </span>
            </label>
            <textarea
              name="caption"
              phx-change="update_caption"
              rows="3"
              disabled={@submitting}
              maxlength="150"
              placeholder="Distinguishing features, brand, color, etc..."
              class={[
                "w-full px-4 py-3 text-gray-900 text-base border rounded-xl focus:outline-none focus:ring-2 focus:ring-indigo-500 placeholder:text-gray-400",
                if(String.length(@caption) > 150, do: "border-red-500", else: "border-gray-300"),
                if(@submitting, do: "opacity-50 cursor-not-allowed", else: "")
              ]}
            ><%= @caption %></textarea>
          </div>
          <!-- Tags -->
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-2">
              Tags (optional)
              <span class="text-xs text-gray-500 ml-2">
                <%= length(@tags) %>/10 tags
              </span>
            </label>
            <div class="flex flex-wrap gap-2 mb-2">
              <%= for tag <- @tags do %>
                <span class="inline-flex items-center gap-1 px-3 py-1 bg-gray-100 text-gray-700 text-sm rounded-full">
                  <%= tag %>
                  <button
                    type="button"
                    phx-click="remove_tag"
                    phx-value-tag={tag}
                    disabled={@submitting}
                    class={[
                      "font-semibold",
                      if(@submitting,
                        do: "text-gray-400 cursor-not-allowed",
                        else: "text-red-500 hover:text-red-600"
                      )
                    ]}
                  >
                    ×
                  </button>
                </span>
              <% end %>
            </div>
            <div id="tag-input-wrapper" phx-hook="TagInput" class="flex gap-2">
              <input
                type="text"
                id="tag-input"
                name="tag"
                value={@tag_search}
                disabled={@submitting}
                placeholder="Add a tag..."
                phx-change="update_tag_search"
                phx-keyup="add_tag_on_enter"
                phx-key="Enter"
                class={[
                  "flex-1 px-4 py-2.5 text-gray-900 text-base border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 placeholder:text-gray-400",
                  if(@submitting, do: "opacity-50 cursor-not-allowed", else: "")
                ]}
              />
              <button
                type="button"
                data-add-tag
                disabled={@submitting}
                class={[
                  "px-6 py-2.5 text-white font-medium rounded-lg transition-colors",
                  if(@submitting,
                    do: "bg-gray-400 cursor-not-allowed",
                    else: "bg-gray-600 hover:bg-gray-700"
                  )
                ]}
              >
                Add
              </button>
            </div>
            <!-- Tag Suggestions -->
            <% search_lower = String.downcase(@tag_search)

            filtered_suggestions =
              @suggested_tags
              |> Enum.reject(fn tag -> tag in @tags end)
              |> Enum.filter(fn tag -> String.contains?(String.downcase(tag), search_lower) end)
              |> Enum.take(5) %>
            <%= if filtered_suggestions != [] do %>
              <div class="mt-3">
                <p class="text-xs text-gray-500 mb-2 font-medium">
                  <%= if @tag_search != "", do: "Matching tags:", else: "Quick select:" %>
                </p>
                <div class="flex flex-wrap gap-2">
                  <%= for tag <- filtered_suggestions do %>
                    <button
                      type="button"
                      phx-click="add_tag_from_suggestion"
                      phx-value-tag={tag}
                      disabled={@submitting}
                      class={[
                        "px-3 py-1.5 text-sm border rounded-full transition-all touch-manipulation",
                        if(@submitting,
                          do: "bg-gray-100 text-gray-400 border-gray-200 cursor-not-allowed",
                          else:
                            "bg-gray-50 text-gray-700 border-gray-200 hover:bg-indigo-50 hover:text-indigo-700 hover:border-indigo-300"
                        )
                      ]}
                    >
                      <%= tag %>
                    </button>
                  <% end %>
                </div>
              </div>
            <% end %>
          </div>
          <!-- Location Picker -->
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-3">
              Location
              <%= if @post_type == "FOUND" do %>
                <span class="text-red-600 font-semibold">(required)</span>
              <% else %>
                <span class="text-gray-500">(optional)</span>
              <% end %>
            </label>
            <!-- Map Picker -->
            <div
              id="map-picker"
              phx-hook="MapPicker"
              data-lat={if @location, do: @location.lat, else: "37.7749"}
              data-lng={if @location, do: @location.lng, else: "-122.4194"}
              class="bg-white rounded-xl border-2 border-gray-300 overflow-hidden"
            >
              <!-- Search Input -->
              <div class="p-4 bg-gray-50 border-b border-gray-200">
                <div class="relative">
                  <input
                    id="place-search"
                    type="text"
                    placeholder="Search for a place (e.g., McDonald's downtown)..."
                    class="w-full px-4 py-3 pr-10 text-gray-900 text-base border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 placeholder:text-gray-400"
                  />
                  <svg
                    class="absolute right-3 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-400"
                    fill="none"
                    stroke="currentColor"
                    viewBox="0 0 24 24"
                  >
                    <path
                      stroke-linecap="round"
                      stroke-linejoin="round"
                      stroke-width="2"
                      d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"
                    />
                  </svg>
                </div>
              </div>
              <!-- Map Container -->
              <div id="map-container" phx-update="ignore" class="h-80 bg-gray-100"></div>
              <!-- Map Controls -->
              <div class="p-4 bg-gray-50 border-t border-gray-200">
                <div class="flex items-start justify-between gap-4">
                  <div class="flex-1 min-w-0">
                    <%= if @location do %>
                      <p class="text-sm font-medium text-green-900 mb-1">
                        ✓ Location selected
                      </p>
                      <%= if @location_name do %>
                        <p class="text-xs text-gray-700 font-medium truncate">
                          <%= @location_name %>
                        </p>
                      <% end %>
                      <%= if @location_address do %>
                        <p class="text-xs text-gray-500 truncate">
                          <%= @location_address %>
                        </p>
                      <% end %>
                    <% else %>
                      <%= if @post_type == "FOUND" do %>
                        <p class="text-sm font-medium text-red-900 mb-1">
                          ⚠️ Please select a location
                        </p>
                        <p class="text-xs text-red-700">
                          Click on the map, search for a place, or use your current location
                        </p>
                      <% else %>
                        <p class="text-sm font-medium text-gray-700 mb-1">
                          📍 No location selected
                        </p>
                        <p class="text-xs text-gray-500">
                          Optional: Click on the map, search for a place, or use your current location
                        </p>
                      <% end %>
                    <% end %>
                  </div>

                  <button
                    id="current-location-btn"
                    type="button"
                    class="flex-shrink-0 px-4 py-2 bg-indigo-600 text-white rounded-lg hover:bg-indigo-700 transition-colors flex items-center gap-2 text-sm font-medium"
                  >
                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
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
                    <span class="hidden sm:inline">Use Current Location</span>
                    <span class="sm:hidden">Current</span>
                  </button>
                </div>

                <p class="text-xs text-gray-500 mt-3">
                  💡 Tip: You can also drag the marker to adjust the exact location
                </p>
              </div>
            </div>
          </div>
          <!-- Submit Button -->
          <button
            type="submit"
            disabled={@submitting}
            class={[
              "w-full px-8 py-4 font-semibold rounded-xl text-lg transition-all duration-200",
              if(@submitting,
                do: "bg-gray-400 cursor-not-allowed",
                else:
                  if(@post_type == "LOST",
                    do:
                      "bg-red-600 text-white hover:bg-red-700 hover:-translate-y-0.5 hover:shadow-lg",
                    else:
                      "bg-green-600 text-white hover:bg-green-700 hover:-translate-y-0.5 hover:shadow-lg"
                  )
              )
            ]}
          >
            <%= if @submitting do %>
              <span class="inline-flex items-center gap-2">
                <svg
                  class="animate-spin h-5 w-5"
                  xmlns="http://www.w3.org/2000/svg"
                  fill="none"
                  viewBox="0 0 24 24"
                >
                  <circle
                    class="opacity-25"
                    cx="12"
                    cy="12"
                    r="10"
                    stroke="currentColor"
                    stroke-width="4"
                  >
                  </circle>
                  <path
                    class="opacity-75"
                    fill="currentColor"
                    d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"
                  >
                  </path>
                </svg>
                Submitting...
              </span>
            <% else %>
              <%= if @editing do %>
                ✓ Update <%= @post_type %> Post
              <% else %>
                ✓ Submit <%= @post_type %> Report
              <% end %>
            <% end %>
          </button>
        </form>
      </div>
    </div>
    """
  end

  defp error_to_string(:too_large), do: "File is too large (photos: max 10MB, videos: max 100MB)"

  defp error_to_string(:not_accepted),
    do: "File type not accepted (photos: JPG/PNG/HEIC, videos: MP4/MOV)"

  defp error_to_string(:too_many_files), do: "Too many files (max 7 photos + 3 videos)"
  defp error_to_string(_), do: "Unknown error"
end
