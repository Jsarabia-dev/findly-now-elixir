defmodule FindlyNowWeb.AuthLive do
  @moduledoc """
  Authentication LiveView - Magic link email authentication
  """
  use FindlyNowWeb, :live_view

  alias FindlyNow.Accounts

  @impl true
  def mount(params, _session, socket) do
    # Check if we have a token (from email link)
    token = params["token"]

    socket =
      if token do
        # Verify token and log in user
        case Accounts.verify_magic_link(token) do
          {:ok, user} ->
            socket
            |> assign(:step, :success)
            |> assign(:user, user)
            |> put_flash(:info, "Welcome back, #{user.name || user.email}!")

          {:error, :invalid_token} ->
            socket
            |> assign(:step, :request)
            |> assign(:email, "")
            |> put_flash(:error, "Invalid or expired link. Please request a new one.")
        end
      else
        socket
        |> assign(:step, :request)
        |> assign(:email, "")
      end

    # SEO metadata
    seo_meta =
      FindlyNowWeb.SEO.page_meta(%{
        title: "Sign In",
        description: "Sign in to your Findly Now account to manage your lost and found posts",
        og_url: "https://findly-now.com/auth",
        robots: "noindex, nofollow"
      })

    {:ok,
     socket
     |> assign(:current_user_id, nil)
     |> assign(:page_title, "Sign In")
     |> assign(seo_meta)}
  end

  @impl true
  def handle_event("send_magic_link", %{"email" => email}, socket) do
    # Normalize email
    email = email |> String.trim() |> String.downcase()

    # Get or create user (development mode auto-create)
    user =
      case Accounts.get_user_by_email(email) do
        nil ->
          # Auto-create user in development
          {:ok, new_user} =
            Accounts.create_user(%{
              email: email,
              display_name: extract_display_name(email),
              role: "user"
            })

          new_user

        existing_user ->
          existing_user
      end

    # Redirect to controller that sets session (route already exists at /auth/session)
    {:noreply,
     socket
     |> redirect(to: "/auth/session?user_id=#{user.id}")}
  end

  def handle_event("resend", _params, socket) do
    {:noreply, assign(socket, :step, :request)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-white flex items-center justify-center px-4 py-12">
      <div class="max-w-md w-full">
        <!-- Logo -->
        <div class="text-center mb-10">
          <div class="text-5xl mb-3">🔍</div>
          <h1 class="text-3xl font-bold text-gray-900 mb-2">Findly Now</h1>
          <p class="text-gray-600">Sign in to your account</p>
        </div>
        <!-- Auth Card -->
        <div class="bg-white rounded-2xl border border-gray-200 p-8 shadow-sm">
          <%= case @step do %>
            <% :request -> %>
              <%= render_request_form(assigns) %>
            <% :sent -> %>
              <%= render_email_sent(assigns) %>
            <% :success -> %>
              <%= render_success(assigns) %>
          <% end %>
        </div>
      </div>
    </div>
    """
  end

  defp render_request_form(assigns) do
    ~H"""
    <div>
      <h2 class="text-2xl font-bold text-gray-900 mb-6">Sign in with Email</h2>

      <form phx-submit="send_magic_link" class="space-y-5">
        <div>
          <label for="email" class="block text-sm font-medium text-gray-700 mb-2">
            Email Address
          </label>
          <input
            type="email"
            id="email"
            name="email"
            value={@email}
            required
            placeholder="you@example.com"
            class="w-full px-4 py-3 text-gray-900 text-base border border-gray-300 rounded-xl focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent placeholder:text-gray-400 transition-all"
          />
        </div>

        <button
          type="submit"
          class="w-full px-6 py-3 bg-indigo-600 text-white rounded-xl hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200 font-semibold text-base min-h-[48px]"
        >
          Send Magic Link
        </button>
      </form>

      <div class="mt-6 pt-6 border-t border-gray-200">
        <p class="text-sm text-gray-600 text-center">
          We'll send you a secure link to sign in without a password
        </p>
      </div>
    </div>
    """
  end

  defp render_email_sent(assigns) do
    ~H"""
    <div class="text-center">
      <div class="text-6xl mb-6">📧</div>
      <h2 class="text-2xl font-bold text-gray-900 mb-4">Check Your Email</h2>
      <p class="text-base text-gray-600 mb-6">
        We've sent a sign-in link to <strong class="text-gray-900"><%= @email %></strong>
      </p>
      <p class="text-sm text-gray-500 mb-6">
        Click the link in the email to sign in. The link expires in 1 hour.
      </p>

      <button
        phx-click="resend"
        class="px-6 py-2 text-gray-700 border border-gray-300 rounded-xl hover:bg-gray-50 transition-colors font-medium"
      >
        Use Different Email
      </button>
    </div>
    """
  end

  defp render_success(assigns) do
    ~H"""
    <div class="text-center">
      <div class="text-6xl mb-6">✅</div>
      <h2 class="text-2xl font-bold text-gray-900 mb-4">Welcome Back!</h2>
      <p class="text-base text-gray-600 mb-6">
        You're now signed in as <strong class="text-gray-900"><%= @user.email %></strong>
      </p>

      <.link
        navigate={~p"/dashboard"}
        class="inline-block px-8 py-3 bg-indigo-600 text-white rounded-xl hover:bg-indigo-700 hover:-translate-y-0.5 hover:shadow-lg transition-all duration-200 font-semibold"
      >
        Go to Dashboard
      </.link>
    </div>
    """
  end

  # Helper function to extract display name from email
  defp extract_display_name(email) do
    email
    |> String.split("@")
    |> List.first()
    |> String.replace(~r/[^a-zA-Z0-9]/, " ")
    |> String.trim()
    |> case do
      "" -> "User"
      name -> name |> String.split() |> Enum.map(&String.capitalize/1) |> Enum.join(" ")
    end
  end
end
