import Config

config :findly_now, FindlyNow.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "findly_now_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2,
  prepare: :unnamed

config :findly_now, FindlyNowWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "test_secret_key_base_at_least_64_bytes_long_for_security_purposes",
  server: false

# Guardian JWT secret for testing
config :findly_now, FindlyNow.Infrastructure.Auth.Guardian,
  issuer: "findly_now",
  secret_key: "test_guardian_secret_key_at_least_32_bytes_long_for_jwt_signing",
  ttl: {1, :hour}

# Oban configuration for test environment
config :findly_now, Oban,
  repo: FindlyNow.Repo,
  testing: :inline,
  plugins: [],
  queues: false

# Use test adapter for emails (doesn't actually send)
config :findly_now, FindlyNow.Mailer, adapter: Swoosh.Adapters.Test
config :swoosh, :api_client, false

config :logger, level: :warning
config :phoenix, :plug_init_mode, :runtime
