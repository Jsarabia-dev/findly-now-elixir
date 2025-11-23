import Config

# =============================================================================
# Findly Now - Production Configuration
# =============================================================================
# This configuration is loaded during releases (mix release).
# It uses runtime.exs for runtime configuration (environment variables).
# =============================================================================

# Configure the endpoint
config :findly_now_web, FindlyNowWeb.Endpoint,
  # URL configuration will be set in runtime.exs
  cache_static_manifest: "priv/static/cache_manifest.json",
  server: true,
  # Enable server-side rendering for LiveView
  render_errors: [
    formats: [html: FindlyNowWeb.ErrorHTML, json: FindlyNowWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: FindlyNow.PubSub

# Configure production logger
config :logger,
  level: :info,
  backends: [:console],
  compile_time_purge_matching: [
    [level_lower_than: :info]
  ]

# Configure logger format for production (JSON for log aggregation)
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id, :user_id, :post_id, :match_id, :org_id]

# Configure Swoosh for production email delivery
# SMTP adapter will be configured in runtime.exs with environment variables
config :findly_now, FindlyNow.Mailer, adapter: Swoosh.Adapters.SMTP

# Configure Oban for production
config :findly_now, Oban,
  repo: FindlyNow.Repo,
  plugins: [
    # Pruning plugin to clean up old jobs (keep 7 days)
    {Oban.Plugins.Pruner, max_age: 60 * 60 * 24 * 7},
    # Staler plugin to rescue orphaned jobs
    {Oban.Plugins.Staler, interval: :timer.minutes(5)},
    # Lifeline plugin to rescue orphaned jobs that crashed
    {Oban.Plugins.Lifeline, rescue_after: :timer.minutes(30)}
  ],
  queues: [
    # Web queue for fast, user-facing operations (rare in our case)
    web: 10,
    # Media processing queue (thumbnails, EXIF, video transcoding)
    media: 5,
    # AI-powered matching queue
    matching: 3,
    # Email delivery queue
    mailers: 5,
    # PDF poster generation queue
    pdf: 2,
    # General background tasks
    default: 2
  ],
  # Increase timeout for media processing jobs
  shutdown_grace_period: :timer.minutes(5)

# Configure Phoenix to use compile-time optimizations
config :phoenix, :json_library, Jason

# Disable Swoosh API client as it is only required for sandbox mode
config :swoosh, :api_client, false

# =============================================================================
# Security Configurations
# =============================================================================

# Force SSL in production
config :findly_now_web, FindlyNowWeb.Endpoint,
  force_ssl: [rewrite_on: [:x_forwarded_proto]],
  # Security headers
  http: [
    protocol_options: [
      max_header_name_length: 64,
      max_header_value_length: 8192,
      max_headers: 100,
      max_request_line_length: 8192
    ]
  ]

# Configure CORS for production (restrict to known domains)
# This will be set in runtime.exs based on PHX_HOST

# Configure Guardian JWT for production
config :findly_now, FindlyNow.Infrastructure.Auth.Guardian,
  issuer: "findly_now",
  # Secret key will be loaded from runtime.exs
  ttl: {1, :hour},
  # Verify issuer in production
  verify_issuer: true,
  # Use HS512 for stronger JWT signing
  allowed_algos: ["HS512"],
  # Token exchange options
  token_ttl: %{
    "access" => {1, :hour},
    "refresh" => {7, :day}
  }

# =============================================================================
# Performance Optimizations
# =============================================================================

# Configure Ecto for production with connection pooling
config :findly_now, FindlyNow.Repo,
  # Pool size will be set in runtime.exs based on available resources
  pool_size: System.get_env("POOL_SIZE", "10") |> String.to_integer(),
  # Queue target and timeout for better connection pool management
  queue_target: 5000,
  queue_interval: 10000,
  # Enable SSL for database connections
  ssl: true,
  # PostGIS configuration
  types: FindlyNow.PostgresTypes,
  # Prepare statements for better performance
  prepare: :named,
  # Log slow queries (anything over 500ms)
  log: :info

# =============================================================================
# Asset Configuration
# =============================================================================

# Configure esbuild for production builds
config :esbuild,
  version: "0.17.11",
  findly_now: [
    args:
      ~w(js/app.js --bundle --target=es2017 --outdir=../priv/static/assets --external:/fonts/* --external:/images/* --minify),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

# Configure tailwind for production builds
config :tailwind,
  version: "3.3.2",
  findly_now: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/app.css
      --minify
    ),
    cd: Path.expand("../assets", __DIR__)
  ]

# =============================================================================
# Infrastructure Adapter Configuration
# =============================================================================

# Configure storage adapter (Supabase Storage)
config :findly_now,
  storage_adapter: FindlyNow.Infrastructure.Storage.SupabaseStorage

# Configure AI adapter (OpenAI)
config :findly_now,
  ai_adapter: FindlyNow.Infrastructure.AI.OpenAIClient

# =============================================================================
# Feature Flags for Production
# =============================================================================

# These can be overridden via environment variables in runtime.exs
config :findly_now,
  enable_video_transcode: true,
  enable_pdf_generation: true,
  # Enable Oban dashboard in production (protected by authentication)
  enable_oban_dashboard: true,
  # Enable LiveDashboard in production (protected by authentication)
  enable_live_dashboard: true

# =============================================================================
# Monitoring and Observability
# =============================================================================

# Configure telemetry for production monitoring
config :findly_now, FindlyNowWeb.Telemetry,
  # Enable Prometheus metrics export
  prometheus_enabled: true,
  # Enable detailed metrics
  detailed_metrics: true

# Configure telemetry metrics
config :findly_now,
  telemetry_prefix: [:findly_now],
  metrics: [
    # VM Metrics
    summary("vm.memory.total", unit: :byte),
    summary("vm.total_run_queue_lengths.total"),
    summary("vm.total_run_queue_lengths.cpu"),
    summary("vm.total_run_queue_lengths.io"),
    # Database Metrics
    summary("findly_now.repo.query.total_time", unit: {:native, :millisecond}),
    summary("findly_now.repo.query.idle_time", unit: {:native, :millisecond}),
    summary("findly_now.repo.query.queue_time", unit: {:native, :millisecond}),
    # Phoenix Metrics
    summary("phoenix.endpoint.stop.duration",
      tags: [:route],
      unit: {:native, :millisecond}
    ),
    counter("phoenix.endpoint.stop.status", tags: [:status]),
    # Oban Metrics
    summary("oban.job.stop.duration", tags: [:worker], unit: {:native, :millisecond}),
    counter("oban.job.stop.status", tags: [:worker, :status])
  ]

# =============================================================================
# Notes
# =============================================================================
# Runtime configuration (DATABASE_URL, SECRET_KEY_BASE, etc.) is loaded
# from config/runtime.exs which reads environment variables.
#
# This file contains only compile-time configuration that doesn't change
# between deployments.
#
# See config/runtime.exs for:
# - DATABASE_URL configuration
# - SECRET_KEY_BASE configuration
# - GUARDIAN_SECRET_KEY configuration
# - External service URLs and keys (Supabase, OpenAI, SMTP)
# - PHX_HOST and PORT configuration
# =============================================================================
