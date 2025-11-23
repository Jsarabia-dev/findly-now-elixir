defmodule FindlyNowWeb.SignupLive do
  @moduledoc """
  Signup LiveView - Create new user account
  """
  use FindlyNowWeb, :live_view

  alias FindlyNow.Accounts

  @impl true
  def mount(_params, _session, socket) do
    # SEO metadata
    seo_meta =
      FindlyNowWeb.SEO.page_meta(%{
        title: "Sign Up - Create Account",
        description:
          "Create a free Findly Now account to post lost or found items and connect with our AI-powered matching system",
        og_url: "https://findly-now.com/signup"
      })

    {:ok,
     socket
     |> assign(:email, "")
     |> assign(:name, "")
     |> assign(:current_user_id, nil)
     |> assign(:page_title, "Sign Up")
     |> assign(seo_meta)}
  end

  @impl true
  def handle_event("signup", %{"email" => email, "name" => name}, socket) do
    attrs = %{
      email: String.downcase(email),
      name: name,
      role: "user"
    }

    case Accounts.create_user(attrs) do
      {:ok, _user} ->
        {:noreply,
         socket
         |> put_flash(:info, "Account created! You can now sign in with #{email}")
         |> push_navigate(to: ~p"/auth")}

      {:error, changeset} ->
        errors =
          Ecto.Changeset.traverse_errors(changeset, fn {msg, _opts} -> msg end)
          |> Enum.map(fn {field, msgs} -> "#{field}: #{Enum.join(msgs, ", ")}" end)
          |> Enum.join("; ")

        {:noreply,
         socket
         |> put_flash(:error, "Failed to create account: #{errors}")
         |> assign(:email, email)
         |> assign(:name, name)}
    end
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
          <p class="text-gray-600">Create your account</p>
        </div>
        <!-- Signup Card -->
        <div class="bg-white rounded-2xl border border-gray-200 p-8 shadow-sm">
          <h2 class="text-2xl font-bold text-gray-900 mb-6">Sign Up</h2>

          <form phx-submit="signup" class="space-y-5">
            <div>
              <label for="name" class="block text-sm font-medium text-gray-700 mb-2">
                Full Name
              </label>
              <input
                type="text"
                id="name"
                name="name"
                value={@name}
                required
                placeholder="John Doe"
                class="w-full px-4 py-3 text-gray-900 text-base border border-gray-300 rounded-xl focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent placeholder:text-gray-400 transition-all"
              />
            </div>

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
              Create Account
            </button>
          </form>

          <div class="mt-6 pt-6 border-t border-gray-200">
            <p class="text-sm text-gray-600 text-center">
              Already have an account?
              <.link
                navigate={~p"/auth"}
                class="text-indigo-600 hover:text-indigo-700 hover:underline font-semibold transition-colors"
              >
                Sign in
              </.link>
            </p>
          </div>
        </div>
      </div>
    </div>
    """
  end
end
