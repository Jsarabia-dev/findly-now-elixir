import Config

# Database configuration for development
# Runtime environment variables (loaded from .env via Dotenvy in config/runtime.exs)
# will be used if DATABASE_URL is set, otherwise falls back to default local config.
#
# Note: With Dotenvy configured in runtime.exs, DATABASE_URL from .env will be
# automatically available, making this the fallback for cases where .env is missing.
config :findly_now, FindlyNow.Repo,
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 30

config :findly_now, FindlyNowWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "QZcdbisGjfx0zh1kR4QfUjy4Krw2gnbe3kIfKBPRYBB9mj+NTSDOjKA6wdsg4ex6",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:findly_now, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:findly_now, ~w(--watch)]}
  ],
  live_reload: [
    patterns: [
      ~r"priv/static/.*(js|css|png|jpeg|jpg|gif|svg)$",
      ~r"priv/gettext/.*(po)$",
      ~r"lib/findly_now_web/(controllers|live|components)/.*(ex|heex)$"
    ]
  ]

config :logger, :console, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime

# Use local adapter for email in development (view emails at localhost:4000/dev/mailbox)
config :findly_now, FindlyNow.Mailer, adapter: Swoosh.Adapters.Local
config :swoosh, :api_client, false

# Oban configuration for development (background jobs)
# Note: Using PG notifier instead of default Postgres notifier for Supabase compatibility
# Supabase's connection pooler doesn't support LISTEN/NOTIFY required by Postgres notifier
config :findly_now, Oban,
  repo: FindlyNow.Repo,
  notifier: Oban.Notifiers.PG,
  plugins: [Oban.Plugins.Pruner, Oban.Plugins.Lifeline],
  queues: [media: 5, matching: 3, mailers: 10, pdf: 2, default: 2]

# OpenAI Configuration
config :findly_now, :openai,
  api_key: System.get_env("OPENAI_API_KEY"),
  model: "gpt-4o-mini"

# Supabase Configuration
config :findly_now, :supabase,
  url: System.get_env("SUPABASE_URL"),
  anon_key: System.get_env("SUPABASE_ANON_KEY"),
  service_key: System.get_env("SUPABASE_SERVICE_KEY"),
  storage_bucket: "findly-media"
