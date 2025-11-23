import Config

config :findly_now,
  ecto_repos: [FindlyNow.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true]

config :findly_now, FindlyNowWeb.Endpoint,
  render_errors: [
    formats: [html: FindlyNowWeb.ErrorHTML, json: FindlyNowWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: FindlyNow.PubSub,
  live_view: [signing_salt: "wG2RZo5amNSEwHtKmtPGkJVL41jaU0i4"]

# Guardian JWT Configuration
config :findly_now, FindlyNow.Infrastructure.Auth.Guardian,
  issuer: "findly_now",
  secret_key: System.get_env("GUARDIAN_SECRET_KEY"),
  ttl: {1, :hour}

# Supabase Configuration
config :findly_now,
  supabase_url: System.get_env("SUPABASE_URL"),
  supabase_anon_key: System.get_env("SUPABASE_ANON_KEY"),
  storage_adapter: FindlyNow.Infrastructure.Storage.SupabaseStorage

# OpenAI Configuration
config :findly_now,
  ai_adapter: FindlyNow.Infrastructure.AI.OpenAIClient

# Swoosh Email Configuration
config :findly_now, FindlyNow.Mailer, adapter: Swoosh.Adapters.Local

# In development, use the local adapter for testing emails
# In production, configure SMTP adapter in runtime.exs

config :esbuild,
  version: "0.17.11",
  findly_now: [
    args:
      ~w(js/app.js --bundle --target=es2017 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

config :tailwind,
  version: "3.3.2",
  findly_now: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/app.css
    ),
    cd: Path.expand("../assets", __DIR__)
  ]

config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
