import Config

# =============================================================================
# Runtime Configuration
# =============================================================================
# This file is executed for all environments at runtime, including during
# releases. It reads configuration from environment variables which is
# essential for containerized deployments (Docker, Kubernetes, etc.).
#
# Do not put secret information in config files - always use environment vars!
# =============================================================================

# =============================================================================
# Development & Test Configuration - Load .env files
# =============================================================================
# In development and test environments, automatically load environment variables
# from .env file. This provides a seamless developer experience without requiring
# manual environment variable export commands.
#
# In production, environment variables are provided by the hosting platform
# (Gigalixir, Heroku, etc.) and .env files are not used.
if config_env() in [:dev, :test] do
  import Dotenvy

  # Determine the project root directory
  # __DIR__ is the config/ directory, so parent is project root
  project_root = Path.dirname(__DIR__)
  dot_env_path = Path.join(project_root, ".env")

  # Load .env file and parse variables
  # IMPORTANT: Dotenvy's source!/1 only PARSES the file - it doesn't set env vars!
  # We need to manually set each variable with System.put_env
  env_vars = source!([dot_env_path])

  # Set each environment variable from the .env file
  Enum.each(env_vars, fn {key, value} ->
    # Only set if not already set by shell (shell env takes precedence)
    if is_nil(System.get_env(key)) do
      System.put_env(key, value)
    end
  end)

  # Configure database from environment variables (loaded from .env)
  # If DATABASE_URL is set, use it (typically for Supabase or other hosted databases)
  # Otherwise, fall back to local PostgreSQL default
  if database_url = System.get_env("DATABASE_URL") do
    config :findly_now, FindlyNow.Repo,
      url: database_url,
      pool_size: String.to_integer(System.get_env("POOL_SIZE") || "30"),
      ssl: [verify: :verify_none],
      # Increased timeouts for Supabase connection pooler SSL handshake
      connect_timeout: 30_000,
      handshake_timeout: 30_000
  else
    # Fallback to local PostgreSQL if no DATABASE_URL
    config :findly_now, FindlyNow.Repo,
      username: "postgres",
      password: "postgres",
      hostname: "localhost",
      database: "findly_now_#{config_env()}",
      pool_size: 30
  end
end

# =============================================================================
# Production Configuration (Only loaded in production)
# =============================================================================
if config_env() == :prod do
  # ---------------------------------------------------------------------------
  # Database Configuration
  # ---------------------------------------------------------------------------
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      Environment variable DATABASE_URL is missing.
      Expected format: ecto://USER:PASS@HOST/DATABASE

      For example:
        ecto://postgres:pass@localhost:5432/findly_now_prod
        postgres://user:pass@localhost/findly_now_prod

      Supabase format:
        postgres://postgres.[PROJECT-REF]:[PASSWORD]@aws-0-[REGION].pooler.supabase.com:6543/postgres
      """

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  config :findly_now, FindlyNow.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "30"),
    socket_options: maybe_ipv6,
    # SSL configuration for Supabase and other managed databases
    # Set to :verify_peer with proper CA certs for strict SSL
    ssl: [verify: :verify_none],
    # Increased timeouts for Supabase connection pooler SSL handshake
    connect_timeout: 30_000,
    handshake_timeout: 30_000,
    # Queue configuration for better connection pool management
    queue_target: 5000,
    queue_interval: 10000

  # ---------------------------------------------------------------------------
  # Phoenix Endpoint Configuration
  # ---------------------------------------------------------------------------
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      Environment variable SECRET_KEY_BASE is missing.
      You can generate one by running: mix phx.gen.secret

      Must be at least 64 characters long.
      """

  host = System.get_env("PHX_HOST") || "example.com"
  port = String.to_integer(System.get_env("PORT") || "8080")

  config :findly_now_web, FindlyNowWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      # Enable IPv4 and IPv6 support
      ip: {0, 0, 0, 0, 0, 0, 0, 0},
      port: port,
      # Increase timeout for media uploads
      protocol_options: [
        idle_timeout: 60_000,
        request_timeout: 60_000
      ]
    ],
    secret_key_base: secret_key_base,
    # Enable live reloading in development, disabled in production
    live_reload: [
      enabled: false
    ],
    # Check origin header for WebSocket connections
    check_origin: [
      "https://#{host}",
      "https://www.#{host}"
    ]

  # ---------------------------------------------------------------------------
  # Guardian JWT Configuration
  # ---------------------------------------------------------------------------
  guardian_secret_key =
    System.get_env("GUARDIAN_SECRET_KEY") ||
      raise """
      Environment variable GUARDIAN_SECRET_KEY is missing.
      You can generate one by running: mix phx.gen.secret

      Must be at least 64 characters long.
      """

  config :findly_now, FindlyNow.Infrastructure.Auth.Guardian,
    issuer: "findly_now",
    secret_key: guardian_secret_key,
    ttl: {1, :hour},
    verify_issuer: true,
    allowed_algos: ["HS512"]

  # ---------------------------------------------------------------------------
  # Supabase Configuration
  # ---------------------------------------------------------------------------
  config :findly_now,
    supabase_url:
      System.get_env("SUPABASE_URL") ||
        raise("Environment variable SUPABASE_URL is missing"),
    supabase_anon_key:
      System.get_env("SUPABASE_ANON_KEY") ||
        raise("Environment variable SUPABASE_ANON_KEY is missing"),
    supabase_service_key:
      System.get_env("SUPABASE_SERVICE_KEY") ||
        IO.warn(
          "Environment variable SUPABASE_SERVICE_KEY is missing - some features may not work"
        ),
    supabase_storage_bucket: System.get_env("SUPABASE_STORAGE_BUCKET") || "findly-media",
    storage_adapter: FindlyNow.Infrastructure.Storage.SupabaseStorage

  # ---------------------------------------------------------------------------
  # SMTP Email Configuration
  # ---------------------------------------------------------------------------
  smtp_host = System.get_env("SMTP_HOST")
  smtp_port = String.to_integer(System.get_env("SMTP_PORT") || "587")
  smtp_username = System.get_env("SMTP_USERNAME")
  smtp_password = System.get_env("SMTP_PASSWORD")

  if smtp_host && smtp_username && smtp_password do
    config :findly_now, FindlyNow.Mailer,
      adapter: Swoosh.Adapters.SMTP,
      relay: smtp_host,
      port: smtp_port,
      username: smtp_username,
      password: smtp_password,
      auth: :always,
      tls: :always,
      retries: 3,
      # TLS options for better compatibility
      tls_options: [
        versions: [:"tlsv1.2", :"tlsv1.3"]
      ]

    config :swoosh, :api_client, Swoosh.ApiClient.Finch
  else
    IO.warn("""
    SMTP configuration is incomplete - email features will not work!
    Required: SMTP_HOST, SMTP_USERNAME, SMTP_PASSWORD
    """)
  end

  # ---------------------------------------------------------------------------
  # Oban Configuration (Background Jobs)
  # ---------------------------------------------------------------------------
  # Parse OBAN_QUEUES environment variable for dynamic queue configuration
  # Format: "queue1:concurrency1,queue2:concurrency2"
  # Example: "media:5,matching:3,mailers:10,default:2"
  oban_queues =
    case System.get_env("OBAN_QUEUES") do
      nil ->
        # Default queue configuration
        [media: 5, matching: 3, mailers: 10, pdf: 2, default: 2]

      queues_string ->
        queues_string
        |> String.split(",", trim: true)
        |> Enum.map(fn queue_def ->
          [queue, concurrency] = String.split(queue_def, ":", trim: true)
          {String.to_atom(queue), String.to_integer(concurrency)}
        end)
    end

  config :findly_now, Oban,
    repo: FindlyNow.Repo,
    # Using PG notifier for Supabase compatibility (pooler doesn't support LISTEN/NOTIFY)
    notifier: Oban.Notifiers.PG,
    plugins: [
      # Pruning: Keep completed jobs for 7 days, failed jobs for 30 days
      {Oban.Plugins.Pruner,
       max_age: 60 * 60 * 24 * 7, max_len: 10_000, interval: :timer.hours(1)},
      # Staler: Rescue orphaned jobs every 5 minutes
      {Oban.Plugins.Staler, interval: :timer.minutes(5)},
      # Lifeline: Rescue crashed jobs after 30 minutes
      {Oban.Plugins.Lifeline, rescue_after: :timer.minutes(30)}
    ],
    queues: oban_queues,
    # Increase shutdown grace period for long-running jobs
    shutdown_grace_period: :timer.minutes(5)

  # ---------------------------------------------------------------------------
  # Feature Flags (Phase 1.3 Complete - All Media Processing Available)
  # ---------------------------------------------------------------------------
  config :findly_now,
    enable_video_transcode: System.get_env("ENABLE_VIDEO_TRANSCODE", "true") == "true",
    enable_pdf_generation: System.get_env("ENABLE_PDF_GENERATION", "true") == "true",
    enable_oban_dashboard: System.get_env("ENABLE_OBAN_DASHBOARD", "false") == "true",
    enable_live_dashboard: System.get_env("ENABLE_LIVE_DASHBOARD", "false") == "true"

  # ---------------------------------------------------------------------------
  # Rate Limiting Configuration
  # ---------------------------------------------------------------------------
  config :findly_now, FindlyNow.RateLimiter,
    # Enable rate limiting cleanup job
    enable_cleanup: true,
    # Run cleanup every 6 hours
    cleanup_interval: :timer.hours(6)

  # ---------------------------------------------------------------------------
  # Logging Configuration
  # ---------------------------------------------------------------------------
  log_level =
    case System.get_env("LOG_LEVEL") do
      "debug" -> :debug
      "info" -> :info
      "warning" -> :warning
      "error" -> :error
      _ -> :info
    end

  config :logger, level: log_level

  # ---------------------------------------------------------------------------
  # ChromicPDF Configuration (for poster generation)
  # ---------------------------------------------------------------------------
  if System.get_env("ENABLE_PDF_GENERATION") == "true" do
    config :chromic_pdf,
      chrome_executable: System.get_env("CHROME_EXECUTABLE", "/usr/bin/chromium-browser"),
      chrome_args:
        System.get_env(
          "CHROMIC_PDF_CHROME_ARGS",
          "--no-sandbox --disable-dev-shm-usage --disable-gpu --headless"
        )
        |> String.split(" ", trim: true)
  end
end

# =============================================================================
# Development & Test Configuration
# =============================================================================
# Load development/test-specific runtime configuration if needed
# Currently using static config from dev.exs and test.exs

# =============================================================================
# Configuration Validation
# =============================================================================
# Validate critical configuration is present
if config_env() == :prod do
  required_env_vars = [
    "DATABASE_URL",
    "SECRET_KEY_BASE",
    "GUARDIAN_SECRET_KEY",
    "PHX_HOST",
    "SUPABASE_URL",
    "SUPABASE_ANON_KEY"
  ]

  missing_vars =
    required_env_vars
    |> Enum.filter(&(System.get_env(&1) == nil))

  unless Enum.empty?(missing_vars) do
    raise """
    Critical environment variables are missing!

    Missing: #{Enum.join(missing_vars, ", ")}

    Please ensure all required environment variables are set before starting the application.
    See docs/DEPLOY.md for the complete list of required variables.
    """
  end
end
