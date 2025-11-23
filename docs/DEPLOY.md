# Findly Now — DEPLOY.md

> **Version:** 1.5 (MVP - Phase 1, 2, 3 Complete)
> **Last updated:** 2025-09-30
> **Audience:** DevOps, Engineering

---

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Local Development Setup](#local-development-setup)
3. [Environment Variables](#environment-variables)
4. [Supabase Configuration](#supabase-configuration)
5. [Gigalixir Deployment](#gigalixir-deployment)
6. [Production Configuration Files](#production-configuration-files)
7. [Oban Configuration](#oban-configuration)
8. [CI/CD Pipeline](#cicd-pipeline)
9. [Monitoring and Observability](#monitoring-and-observability)
10. [Production Operations](#production-operations)
11. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Required Tools

| Tool           | Version | Purpose                          | Installation                        |
|----------------|---------|----------------------------------|-------------------------------------|
| **Elixir**     | 1.16+   | Application runtime              | `asdf install elixir 1.16.0`        |
| **Erlang/OTP** | 26+     | BEAM VM                          | `asdf install erlang 26.0`          |
| **Node.js**    | 20+     | Asset compilation                | `asdf install nodejs 20.0.0`        |
| **PostgreSQL** | 15+     | Local database (optional)        | `brew install postgresql@15`        |
| **Gigalixir CLI** | Latest | Deployment                    | `pip install gigalixir`             |

### External Services

- **Supabase account**: [supabase.com](https://supabase.com) (free tier sufficient for MVP)
- **SMTP provider**: SendGrid, Postmark, or Mailgun (for transactional emails)

---

## Local Development Setup

### 1. Clone Repository

```bash
git clone https://github.com/yourusername/findly-now-elixir.git
cd findly-now-elixir
```

### 2. Install Dependencies

```bash
# Install Elixir dependencies
mix deps.get

# Install Node.js dependencies for assets
cd assets && npm install && cd ..

# Compile assets
mix assets.deploy
```

### 3. Set Up Environment Variables

Copy the example environment file:

```bash
cp .env.example .env
```

Edit `.env` with your local configuration (see [Environment Variables](#environment-variables) section).

### 4. Set Up Database

**Option A: Use Supabase (recommended)**

```bash
# No local Postgres needed; configure DATABASE_URL in .env
mix ecto.create
mix ecto.migrate
```

**Option B: Local Postgres**

```bash
# Start Postgres
brew services start postgresql@15

# Create database
mix ecto.create
mix ecto.migrate

# Enable PostGIS extension
psql findly_now_dev -c "CREATE EXTENSION IF NOT EXISTS postgis;"
```

### 5. Seed Database (Optional)

```bash
mix run priv/repo/seeds.exs
```

### 6. Start Phoenix Server

```bash
mix phx.server
```

Visit [http://localhost:4000](http://localhost:4000)

### 7. Run Tests

```bash
mix test
```

---

## Environment Variables

### Required Variables (All Environments)

| Variable              | Description                                  | Example                                      |
|-----------------------|----------------------------------------------|----------------------------------------------|
| `DATABASE_URL`        | Postgres connection string                   | `postgres://user:pass@host:5432/dbname`      |
| `SECRET_KEY_BASE`     | Phoenix secret key (64-byte hex)             | Generate: `mix phx.gen.secret`               |
| `GUARDIAN_SECRET_KEY` | Guardian JWT signing key (64-byte hex)       | Generate: `mix phx.gen.secret`               |
| `PHX_HOST`            | Public hostname                              | `localhost` (dev), `yourapp.gigalixirapp.com` (prod) |

### Supabase Variables

| Variable                  | Description                              | Example                                      |
|---------------------------|------------------------------------------|----------------------------------------------|
| `SUPABASE_URL`            | Supabase project URL                     | `https://abcdefg.supabase.co`                |
| `SUPABASE_ANON_KEY`       | Supabase anonymous (public) key          | `eyJhbGc...`                                 |
| `SUPABASE_SERVICE_KEY`    | Supabase service role key (server-side)  | `eyJhbGc...`                                 |
| `SUPABASE_STORAGE_BUCKET` | Storage bucket name for media            | `findly-media`                               |

### External API Keys

| Variable              | Description                              | Example                                      |
|-----------------------|------------------------------------------|----------------------------------------------|
| `GOOGLE_MAPS_API_KEY` | Google Maps API key for location picker | `AIzaSy...`                                  |

### SMTP Configuration

| Variable              | Description                              | Example                                      |
|-----------------------|------------------------------------------|----------------------------------------------|
| `SMTP_HOST`           | SMTP server hostname                     | `smtp.sendgrid.net`                          |
| `SMTP_PORT`           | SMTP port                                | `587`                                        |
| `SMTP_USERNAME`       | SMTP username                            | `apikey` (SendGrid)                          |
| `SMTP_PASSWORD`       | SMTP password or API key                 | `SG.abc123...`                               |
| `SMTP_FROM_EMAIL`     | Default sender email                     | `noreply@findlynow.com`                      |

### Optional Variables

| Variable                    | Description                              | Default                                      |
|-----------------------------|------------------------------------------|----------------------------------------------|
| `PORT`                      | HTTP port                                | `4000` (dev), `8080` (prod)                  |
| `POOL_SIZE`                 | Database connection pool size            | `10`                                         |
| `ECTO_IPV6`                 | Enable IPv6 for database connections     | `false`                                      |
| `OBAN_QUEUES`               | Oban queue configuration (format below)  | `media:5,matching:3,mailers:10,default:2`    |
| `ENABLE_VIDEO_TRANSCODE`    | Enable video transcoding                 | `true`                                       |
| `ENABLE_OBAN_DASHBOARD`     | Enable Oban dashboard UI                 | `false` (dev), `false` (prod for security)   |
| `ENABLE_LIVE_DASHBOARD`     | Enable Phoenix LiveDashboard             | `false` (dev), `false` (prod for security)   |
| `LOG_LEVEL`                 | Logging verbosity                        | `debug` (dev), `info` (prod)                 |

### OBAN_QUEUES Format

Dynamic queue configuration: `"queue1:concurrency1,queue2:concurrency2"`

**Example:**
```bash
OBAN_QUEUES="media:5,matching:3,mailers:10,default:2"
```

**Default queues:**
- `web: 10` - Fast user-facing operations (web servers only)
- `media: 5` - Media processing (thumbnails, video transcoding)
- `matching: 3` - AI-powered match generation
- `mailers: 10` - Email delivery
- `default: 2` - General background tasks

---

## Supabase Configuration

### 1. Create Supabase Project

1. Go to [supabase.com](https://supabase.com) and create a new project
2. Wait for project provisioning (~2 minutes)
3. Copy the following from Project Settings > API:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
   - `SUPABASE_SERVICE_KEY`

### 2. Enable PostGIS Extension

In Supabase SQL Editor:

```sql
CREATE EXTENSION IF NOT EXISTS postgis;
```

### 3. Create Storage Bucket

In Supabase Dashboard > Storage:

1. Create a new bucket named `findly-media`
2. Set to **Public** (we use presigned URLs for uploads, but public read for simplicity in MVP)

### 4. Set Up Storage Policies (RLS)

In Supabase SQL Editor, apply Row Level Security policies:

```sql
-- Allow authenticated users to upload to their own paths
CREATE POLICY "Authenticated users can upload"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'findly-media' AND auth.uid()::text = (storage.foldername(name))[1]);

-- Allow public read access to all media
CREATE POLICY "Public read access"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'findly-media');

-- Allow users to delete their own uploads
CREATE POLICY "Users can delete own uploads"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'findly-media' AND auth.uid()::text = (storage.foldername(name))[1]);
```

### 5. Configure Auth Providers

In Supabase Dashboard > Authentication > Providers:

1. Enable **Email** provider
2. Disable **Confirm email** (we use magic links, which verify email implicitly)
3. Set **Magic Link** expiry to 15 minutes

### 6. Set Up Email Templates

In Supabase Dashboard > Authentication > Email Templates:

Customize the **Magic Link** template:

```html
<h2>Sign in to Findly Now</h2>
<p>Click the link below to sign in:</p>
<p><a href="{{ .ConfirmationURL }}">Sign In</a></p>
<p>This link expires in 15 minutes.</p>
<p>If you didn't request this, you can safely ignore this email.</p>
```

---

## Gigalixir Deployment

### 1. Install Gigalixir CLI

```bash
pip install gigalixir
```

### 2. Log In

```bash
gigalixir login
```

### 3. Create App

```bash
gigalixir create -n findly-now-prod
```

**Note:** Replace `findly-now-prod` with your desired app name.

### 4. Add PostgreSQL Database

```bash
gigalixir pg:create --free
```

This creates a free-tier Postgres database and sets `DATABASE_URL` automatically.

**For production (paid tier):**

```bash
gigalixir pg:create --size=0.6
```

### 5. Enable PostGIS Extension

```bash
gigalixir pg:psql -a findly-now-prod
```

In the Postgres console:

```sql
CREATE EXTENSION IF NOT EXISTS postgis;
\q
```

### 6. Set Environment Variables

```bash
# Generate secret key base
SECRET_KEY_BASE=$(mix phx.gen.secret)

gigalixir config:set SECRET_KEY_BASE="$SECRET_KEY_BASE"
gigalixir config:set PHX_HOST="findly-now-prod.gigalixirapp.com"
gigalixir config:set SUPABASE_URL="https://your-project.supabase.co"
gigalixir config:set SUPABASE_ANON_KEY="your-anon-key"
gigalixir config:set SUPABASE_SERVICE_KEY="your-service-key"
gigalixir config:set SUPABASE_STORAGE_BUCKET="findly-media"
gigalixir config:set SMTP_HOST="smtp.sendgrid.net"
gigalixir config:set SMTP_PORT="587"
gigalixir config:set SMTP_USERNAME="apikey"
gigalixir config:set SMTP_PASSWORD="SG.abc123..."
gigalixir config:set SMTP_FROM_EMAIL="noreply@findlynow.com"
```

### 7. Deploy

```bash
git push gigalixir main
```

Gigalixir automatically:
- Builds the release
- Runs migrations (`mix ecto.migrate`)
- Restarts the app

### 8. Verify Deployment

```bash
gigalixir ps
```

Expected output:

```
replicas: 1
size: 0.5
...
status: Healthy
```

Visit: `https://findly-now-prod.gigalixirapp.com`

### 9. Scale App

**Add more web dynos:**

```bash
gigalixir ps:scale --replicas=2
```

**Add worker dynos for background jobs:**

```bash
gigalixir ps:scale --replicas=1 --name=worker
```

**Set worker Procfile:**

Create a `Procfile`:

```
web: mix phx.server
worker: mix run --no-halt
```

Configure worker to run only Oban queues (see [Oban Configuration](#oban-configuration)).

---

## Production Configuration Files

### config/prod.exs (Compile-Time Configuration)

This file contains **compile-time configuration** that doesn't change between deployments. It's loaded during the `mix release` build step.

**Key configurations:**
- Logger format and metadata (JSON format for log aggregation)
- Swoosh SMTP adapter
- Oban plugins (Pruner, Staler, Lifeline)
- Oban default queue configuration
- Security settings (force SSL, security headers, CORS)
- Guardian JWT production settings (HS512 algorithm, verify issuer)
- Performance optimizations (connection pooling, prepared statements)
- Telemetry and monitoring configuration
- Feature flags (default values, overridden by runtime.exs)

**Example (from config/prod.exs):**

```elixir
# Force SSL in production
config :findly_now_web, FindlyNowWeb.Endpoint,
  force_ssl: [rewrite_on: [:x_forwarded_proto]],
  http: [
    protocol_options: [
      max_header_name_length: 64,
      max_header_value_length: 8192,
      max_headers: 100
    ]
  ]

# Guardian JWT for production (strong security)
config :findly_now, FindlyNow.Infrastructure.Auth.Guardian,
  issuer: "findly_now",
  ttl: {1, :hour},
  verify_issuer: true,
  allowed_algos: ["HS512"],
  token_ttl: %{
    "access" => {1, :hour},
    "refresh" => {7, :day}
  }

# Oban configuration with plugins
config :findly_now, Oban,
  repo: FindlyNow.Repo,
  plugins: [
    {Oban.Plugins.Pruner, max_age: 60 * 60 * 24 * 7, max_len: 10_000},
    {Oban.Plugins.Staler, interval: :timer.minutes(5)},
    {Oban.Plugins.Lifeline, rescue_after: :timer.minutes(30)}
  ],
  queues: [web: 10, media: 5, matching: 3, mailers: 5, default: 2],
  shutdown_grace_period: :timer.minutes(5)
```

### config/runtime.exs (Runtime Configuration)

This file contains **runtime configuration** loaded from environment variables. It's executed when the application starts (both in development and production).

**Key features:**
- ✅ **12-factor app compliance**: All secrets and configuration from environment variables
- ✅ **Validation**: Checks for required environment variables with helpful error messages
- ✅ **Dynamic Oban queues**: Parse `OBAN_QUEUES` environment variable
- ✅ **Supabase configuration**: URL, keys, bucket name
- ✅ **Database SSL**: Automatic SSL configuration for Supabase and managed databases
- ✅ **SMTP configuration**: Conditional SMTP setup with TLS options
- ✅ **Feature flags**: Runtime toggles for video transcoding, PDF generation, dashboards
- ✅ **ChromicPDF configuration**: Chrome executable path and arguments

**Example (from config/runtime.exs):**

```elixir
if config_env() == :prod do
  # Database configuration with SSL
  database_url = System.get_env("DATABASE_URL") || raise "DATABASE_URL is missing"

  config :findly_now, FindlyNow.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    ssl: true,
    ssl_opts: [verify: :verify_none],
    queue_target: 5000,
    queue_interval: 10000

  # Dynamic Oban queue configuration
  oban_queues =
    case System.get_env("OBAN_QUEUES") do
      nil -> [media: 5, matching: 3, mailers: 10, default: 2]
      queues_string ->
        queues_string
        |> String.split(",", trim: true)
        |> Enum.map(fn queue_def ->
          [queue, concurrency] = String.split(queue_def, ":", trim: true)
          {String.to_atom(queue), String.to_integer(concurrency)}
        end)
    end

  config :findly_now, Oban, queues: oban_queues

  # Supabase configuration with validation
  config :findly_now,
    supabase_url: System.get_env("SUPABASE_URL") || raise("SUPABASE_URL is missing"),
    supabase_anon_key: System.get_env("SUPABASE_ANON_KEY") || raise("SUPABASE_ANON_KEY is missing"),
    supabase_service_key: System.get_env("SUPABASE_SERVICE_KEY"),
    supabase_storage_bucket: System.get_env("SUPABASE_STORAGE_BUCKET") || "findly-media"

  # Feature flags
  config :findly_now,
    enable_video_transcode: System.get_env("ENABLE_VIDEO_TRANSCODE", "true") == "true",
    enable_oban_dashboard: System.get_env("ENABLE_OBAN_DASHBOARD", "false") == "true",
    enable_live_dashboard: System.get_env("ENABLE_LIVE_DASHBOARD", "false") == "true"
end
```

### Configuration Validation

At startup, `config/runtime.exs` validates that all required environment variables are present:

**Required variables:**
- `DATABASE_URL`
- `SECRET_KEY_BASE`
- `GUARDIAN_SECRET_KEY`
- `PHX_HOST`
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

If any are missing, the application will **fail to start** with a helpful error message listing the missing variables.

**Example error:**

```
Critical environment variables are missing!

Missing: DATABASE_URL, SECRET_KEY_BASE, GUARDIAN_SECRET_KEY

Please ensure all required environment variables are set before starting the application.
See docs/DEPLOY.md for the complete list of required variables.
```

### Development vs Production Configuration

| Configuration File    | When Loaded              | Purpose                              | Secrets? |
|-----------------------|--------------------------|--------------------------------------|----------|
| `config/dev.exs`      | Development              | Development-specific settings        | ❌ No     |
| `config/test.exs`     | Test                     | Test-specific settings               | ❌ No     |
| `config/prod.exs`     | Compile-time (release)   | Production defaults, security        | ❌ No     |
| `config/runtime.exs`  | Runtime (all envs)       | Environment variables, secrets       | ✅ Yes    |

**Best practices:**
- ✅ Never hardcode secrets in config files (use environment variables)
- ✅ Use `config/prod.exs` for compile-time optimizations
- ✅ Use `config/runtime.exs` for all runtime configuration
- ✅ Validate required environment variables on startup
- ✅ Provide sensible defaults for optional variables

---

## Oban Configuration

### Dynamic Queue Configuration

Oban queues are configured dynamically via the `OBAN_QUEUES` environment variable, allowing flexible deployment without code changes.

**Format:** `"queue1:concurrency1,queue2:concurrency2"`

**Example:**
```bash
OBAN_QUEUES="media:5,matching:3,mailers:10,default:2"
```

### Queue Definitions

| Queue      | Purpose                                    | Concurrency (Recommended) | Workers              |
|------------|--------------------------------------------|--------------------------|-----------------------|
| `web`      | Fast user-facing operations                | 10                       | Web servers only      |
| `media`    | Thumbnail generation, video transcoding, EXIF stripping | 5 | Worker dynos          |
| `matching` | AI-powered match candidate generation       | 3                        | Worker dynos          |
| `mailers`  | Email delivery                              | 10                       | Worker dynos          |
| `default`  | General background tasks                    | 2                        | Worker dynos          |

### Oban Plugins (Configured in config/prod.exs and config/runtime.exs)

**Pruner Plugin:**
- Keeps completed jobs for **7 days**, failed jobs for **30 days**
- Runs every **1 hour**
- Limits job history to **10,000 jobs** per queue

**Staler Plugin:**
- Rescues orphaned jobs every **5 minutes**
- Handles jobs stuck in `executing` state due to worker crashes

**Lifeline Plugin:**
- Rescues crashed jobs after **30 minutes**
- Automatically retries jobs that failed due to infrastructure issues

### Notifier Configuration for Supabase

**Important**: When using Supabase (or any connection pooler like PgBouncer), you **must** configure Oban to use `Oban.Notifiers.PG` instead of the default Postgres notifier.

**Why?**
- Oban's default notifier (Oban.Notifiers.Postgres) uses PostgreSQL LISTEN/NOTIFY
- LISTEN/NOTIFY requires persistent database connections
- Supabase's connection pooler (Supavisor) doesn't support LISTEN/NOTIFY in either transaction or session mode
- This causes SSL handshake timeouts during Oban startup

**Configuration:**

All environments are pre-configured with the PG notifier:

```elixir
# config/dev.exs and config/runtime.exs
config :findly_now, Oban,
  repo: FindlyNow.Repo,
  notifier: Oban.Notifiers.PG,  # Uses Erlang process groups
  plugins: [...],
  queues: [...]
```

**PG Notifier Characteristics:**
- ✅ No database connection required for notifications
- ✅ Compatible with all connection poolers
- ✅ Better performance for single-node applications
- ⚠️ Requires Distributed Erlang cluster for multi-node deployments
- ⚠️ Slightly weaker transactional guarantees vs Postgres notifier

For MVP and single-instance deployments, PG notifier is the recommended choice.

### Separate Web and Worker Processes

**Recommended architecture:**
- **Web servers**: Process only `web` queue for fast user-facing operations
- **Worker dynos**: Process `media`, `matching`, `mailers`, `default` queues

**Web server configuration:**

```bash
OBAN_QUEUES="web:10"
```

**Worker configuration:**

```bash
OBAN_QUEUES="media:5,matching:3,mailers:10,default:2"
```

### Gigalixir Deployment with Separate Workers

**1. Set up web app:**

```bash
gigalixir config:set OBAN_QUEUES="web:10" --app=findly-now-prod
```

**2. Set up worker app (separate Gigalixir app):**

```bash
# Create worker app
gigalixir create -n findly-now-prod-worker

# Set database URL to point to same DB as web app
gigalixir config:set DATABASE_URL="postgres://..." --app=findly-now-prod-worker

# Configure worker queues
gigalixir config:set OBAN_QUEUES="media:5,matching:3,mailers:10,default:2" --app=findly-now-prod-worker

# Set other environment variables (same as web app)
gigalixir config:set SECRET_KEY_BASE="..." --app=findly-now-prod-worker
gigalixir config:set GUARDIAN_SECRET_KEY="..." --app=findly-now-prod-worker
# ... (copy all env vars from web app)
```

**3. Deploy both apps:**

```bash
# Deploy web
git push gigalixir main

# Deploy worker
git remote add gigalixir-worker https://git.gigalixir.com/findly-now-prod-worker.git
git push gigalixir-worker main
```

### Monitoring Oban

**Check queue stats:**

```bash
gigalixir run mix run -e "Oban.check_queue(:media)"
```

**View failed jobs:**

```bash
gigalixir run mix run -e "Oban.Job |> Oban.Job.where(state: :failed) |> FindlyNow.Repo.all()"
```

**Manual job retry:**

```bash
gigalixir run mix run -e "FindlyNow.Repo.get!(Oban.Job, job_id) |> Oban.retry_job()"
```

---

## CI/CD Pipeline

### GitHub Actions Example

`.github/workflows/ci.yml`:

```yaml
name: CI/CD

on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main]

jobs:
  test:
    runs-on: ubuntu-latest
    services:
      postgres:
        image: postgis/postgis:15-3.4
        env:
          POSTGRES_PASSWORD: postgres
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
        ports:
          - 5432:5432

    steps:
      - uses: actions/checkout@v3
      - uses: erlef/setup-beam@v1
        with:
          otp-version: 26.0
          elixir-version: 1.16.0
      - uses: actions/setup-node@v3
        with:
          node-version: 20

      - name: Install dependencies
        run: mix deps.get

      - name: Compile
        run: mix compile --warnings-as-errors

      - name: Run tests
        run: mix test
        env:
          DATABASE_URL: postgres://postgres:postgres@localhost:5432/findly_now_test

      - name: Check formatting
        run: mix format --check-formatted

      - name: Run Credo
        run: mix credo --strict

  deploy:
    needs: test
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main'
    steps:
      - uses: actions/checkout@v3
        with:
          fetch-depth: 0

      - name: Deploy to Gigalixir
        env:
          GIGALIXIR_EMAIL: ${{ secrets.GIGALIXIR_EMAIL }}
          GIGALIXIR_PASSWORD: ${{ secrets.GIGALIXIR_PASSWORD }}
          GIGALIXIR_APP: findly-now-prod
        run: |
          pip install gigalixir
          gigalixir login -e "$GIGALIXIR_EMAIL" -p "$GIGALIXIR_PASSWORD"
          git remote add gigalixir https://git.gigalixir.com/$GIGALIXIR_APP.git
          git push gigalixir main -f
```

---

## Monitoring and Observability

### Telemetry Metrics

Findly Now uses **Telemetry** for metrics collection and observability. Metrics are automatically collected for:

- **Phoenix Endpoint**: HTTP request duration, status codes, route metrics
- **Ecto Repository**: Query duration, queue time, connection pool usage
- **Oban Background Jobs**: Job execution time, success/failure rates, queue depth
- **BEAM VM**: Memory usage, process count, scheduler utilization

**Telemetry module**: `FindlyNowWeb.Telemetry` (`lib/findly_now_web/telemetry.ex`)

### Health Check Endpoints

Three health check endpoints are available for monitoring and deployment automation:

| Endpoint           | Purpose                                    | Use Case                              |
|--------------------|--------------------------------------------|---------------------------------------|
| `GET /health`      | Basic liveness check (app is running)     | Load balancers, uptime monitoring     |
| `GET /health/ready`| Readiness check (DB connectivity verified)| Deployment readiness checks           |
| `GET /health/live` | Liveness with VM metrics                  | Health monitoring, alerting           |

**Example responses:**

```bash
# Basic health check
curl http://localhost:4000/health
# {"status":"healthy","timestamp":"2025-09-30T10:00:00Z","version":"0.1.0"}

# Readiness check (verifies DB)
curl http://localhost:4000/health/ready
# {"status":"ready","checks":{"database":"ok","repo":"connected"},"timestamp":"..."}

# Liveness check (includes VM metrics)
curl http://localhost:4000/health/live
# {"status":"alive","vm":{"memory_mb":150,"process_count":250,"schedulers":8},"timestamp":"..."}
```

### Metrics Reporters (Optional)

To export metrics to external monitoring systems, add a telemetry reporter to `FindlyNowWeb.Telemetry`:

**For Prometheus:**

Add to `mix.exs`:
```elixir
{:telemetry_metrics_prometheus, "~> 1.1"}
```

Add to `lib/findly_now_web/telemetry.ex` children:
```elixir
{TelemetryMetricsPrometheus, metrics: metrics(), port: 9568}
```

Prometheus will scrape metrics from `http://localhost:9568/metrics`.

**For StatsD/DataDog:**

Add to `mix.exs`:
```elixir
{:telemetry_metrics_statsd, "~> 0.6"}
```

Add to `lib/findly_now_web/telemetry.ex` children:
```elixir
{TelemetryMetricsStatsd, metrics: metrics(), host: "statsd.host", port: 8125}
```

**For Console (development):**

Add to `lib/findly_now_web/telemetry.ex` children:
```elixir
{Telemetry.Metrics.ConsoleReporter, metrics: metrics()}
```

### Logging Configuration

Production logs are configured in `config/prod.exs`:

**Format**: Structured format with request_id, user_id, metadata
**Level**: `info` (configurable via `LOG_LEVEL` env var)
**Metadata**: `[:request_id, :user_id, :post_id, :match_id, :org_id]`

**Adjust log level:**

```bash
# Production environment variable
gigalixir config:set LOG_LEVEL="debug"  # debug, info, warning, error
```

**Log aggregation recommendations:**
- **Datadog**: Use Datadog Agent for log collection
- **CloudWatch**: Use AWS CloudWatch Logs agent
- **ELK Stack**: Use Filebeat to ship logs to Elasticsearch
- **Papertrail/Loggly**: Use syslog forwarding

### Application Performance Monitoring (APM)

For detailed APM and distributed tracing, consider:

**AppSignal (Elixir-native APM):**

Add to `mix.exs`:
```elixir
{:appsignal, "~> 2.0"}
{:appsignal_phoenix, "~> 2.0"}
```

Configure in `config/prod.exs`:
```elixir
config :appsignal, :config,
  name: "Findly Now",
  push_api_key: System.get_env("APPSIGNAL_PUSH_API_KEY"),
  env: Mix.env()
```

**New Relic:**

Add to `mix.exs`:
```elixir
{:new_relic_agent, "~> 1.0"}
```

Configure via environment variables:
```bash
gigalixir config:set NEW_RELIC_LICENSE_KEY="your-key"
gigalixir config:set NEW_RELIC_APP_NAME="Findly Now Production"
```

### Monitoring Dashboard

**Option 1: Phoenix LiveDashboard (Built-in)**

Enable in production by setting:
```bash
gigalixir config:set ENABLE_LIVE_DASHBOARD="true"
```

Access at: `https://your-app.com/dashboard` (requires authentication)

Shows:
- Real-time metrics (requests/sec, memory, processes)
- Oban job queues
- Ecto queries
- Request logger

**Option 2: External Monitoring (Recommended for production)**

Use external monitoring services:
- **Datadog**: Full-stack observability, APM, logs
- **New Relic**: APM, infrastructure monitoring
- **AppSignal**: Elixir-native APM
- **Prometheus + Grafana**: Open-source metrics and dashboards

### Key Metrics to Monitor

| Metric                          | Alert Threshold      | Action                          |
|---------------------------------|----------------------|---------------------------------|
| **HTTP P95 response time**      | > 500ms              | Investigate slow queries/jobs   |
| **Error rate (5xx)**            | > 1%                 | Check logs, rollback if needed  |
| **Database connection pool**    | > 80% utilization    | Increase `POOL_SIZE`            |
| **Oban queue depth**            | > 100 pending jobs   | Scale workers                   |
| **VM memory**                   | > 80% of limit       | Scale vertically or investigate leaks |
| **Process count**               | > 100k processes     | Investigate process leaks       |

### Alerting Setup

**Example Datadog monitors:**

1. **High error rate**:
   - Condition: `5xx errors > 1% over 5 minutes`
   - Action: Page on-call engineer

2. **Slow responses**:
   - Condition: `P95 response time > 1s over 10 minutes`
   - Action: Slack notification

3. **Queue depth**:
   - Condition: `Oban media queue > 100 jobs for 15 minutes`
   - Action: Auto-scale workers (if configured)

**Example Prometheus alerts (AlertManager):**

```yaml
groups:
  - name: findly_now_alerts
    rules:
      - alert: HighErrorRate
        expr: rate(phoenix_endpoint_stop_count{status="5xx"}[5m]) > 0.01
        labels:
          severity: critical
        annotations:
          summary: "High 5xx error rate detected"

      - alert: SlowQueries
        expr: histogram_quantile(0.95, findly_now_repo_query_total_time) > 1000
        labels:
          severity: warning
        annotations:
          summary: "Database queries are slow (P95 > 1s)"
```

---

## Production Operations

### Run Migrations

```bash
gigalixir run mix ecto.migrate
```

### Access Remote Console

```bash
gigalixir ps:remote_console
```

### View Logs

```bash
gigalixir logs
```

**Tail logs in real-time:**

```bash
gigalixir logs -f
```

### Restart App

```bash
gigalixir ps:restart
```

### Rollback Deployment

```bash
gigalixir releases:rollback
```

---

## Troubleshooting

### Issue: Database Connection Errors

**Symptom:** `connection refused` or `timeout`

**Solution:**

1. Verify `DATABASE_URL` is set correctly
2. Check Postgres service status: `gigalixir pg`
3. Ensure PostGIS extension is enabled

### Issue: Media Processing Jobs Failing

**Symptom:** `MediaAsset` records stuck in processing

**Solution:**

1. Check that `ffmpeg` and `exiftool` are installed on the server
2. Verify Supabase Storage bucket exists and RLS policies are correct
3. Check Oban logs: `gigalixir logs -f | grep Oban`

### Issue: Emails Not Sending

**Symptom:** `OutboundEmail` records stuck in `queued` status

**Solution:**

1. Verify SMTP credentials are correct
2. Test SMTP connection:
   ```bash
   gigalixir run mix run -e "Swoosh.Adapters.SMTP.deliver(...)"
   ```
3. Check SMTP provider dashboard for bounce/reject logs

### Issue: Deployment Fails

**Symptom:** `git push gigalixir main` fails with build errors

**Solution:**

1. Check Elixir/OTP versions match locally and in production
2. Run `mix deps.unlock --all && mix deps.get` to refresh deps
3. Verify all environment variables are set: `gigalixir config`
4. Review build logs: `gigalixir logs -f`

---

## Security Checklist

- [ ] `SECRET_KEY_BASE` is a secure 64-byte hex string
- [ ] Supabase service role key is kept secret (never exposed to client)
- [ ] SMTP credentials are stored securely (not in git)
- [ ] Database uses SSL connections in production
- [ ] All sensitive env vars are set via `gigalixir config:set`, not hardcoded
- [ ] EXIF stripping is enabled and tested
- [ ] Rate limits are enforced (see /docs/LIMITS.md)
- [ ] CORS is configured to allow only trusted domains

---

> **Maintained by:** DevOps Team
> **Review cadence:** After each deployment, quarterly security audit