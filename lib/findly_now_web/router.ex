defmodule FindlyNowWeb.Router do
  use FindlyNowWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {FindlyNowWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", FindlyNowWeb do
    pipe_through :browser

    # Homepage - LiveView
    live "/", HomeLive

    # Auth - Magic Link
    live "/auth", AuthLive
    live "/signup", SignupLive
    get "/auth/session", AuthController, :set_session
    get "/signout", AuthController, :signout

    # Posts - LiveView
    live "/posts", PostLive.Index
    live "/posts/new", PostLive.New
    live "/posts/:id", PostLive.Show
    live "/posts/:id/edit", PostLive.New

    # Dashboard
    live "/dashboard", DashboardLive

    # Matches
    live "/matches", MatchLive.Index
    live "/matches/:id", MatchLive.Index

    # SEO endpoints
    get "/sitemap.xml", SitemapController, :index

    # Health check endpoints (for container orchestration)
    get "/health", HealthController, :index
    get "/health/ready", HealthController, :ready
    get "/health/live", HealthController, :live
  end

  scope "/api/v1", FindlyNowWeb.API do
    pipe_through :api

    # Auth endpoints
    post "/auth/magic-link", AuthController, :magic_link
    post "/auth/verify", AuthController, :verify
    get "/auth/me", AuthController, :me

    # Posts endpoints
    resources "/posts", PostController, except: [:new, :edit] do
      post "/contact", PostController, :contact
      get "/status", PostController, :status
      get "/matches", MatchController, :index
    end

    # Media endpoints
    post "/media/presigned-urls", MediaController, :presigned_urls

    # Matches endpoints
    post "/matches/:id/confirm", MatchController, :confirm
    post "/matches/:id/reject", MatchController, :reject

    # Organizations endpoints
    resources "/organizations", OrganizationController, except: [:new, :edit] do
      post "/invites", OrganizationController, :create_invite
      get "/posts", OrganizationController, :posts
    end

    post "/organizations/invites/accept", OrganizationController, :accept_invite
  end
end
