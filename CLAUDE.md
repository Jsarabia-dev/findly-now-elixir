# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Core Principles

- **Domain-Driven Design (DDD)**: Always respect context boundaries. Never access another context's schemas directly.
- **Documentation First**: Before any architectural change, read the `.md` docs in `/docs`. After updates, ensure docs are synchronized.
- **Minimal & Explicit**: Prefer editing existing files over creating new ones. Never proactively create documentation files unless explicitly requested.

## Essential Commands

### Development

```bash
# Install dependencies and setup database
mix setup

# Start Phoenix server (default: http://localhost:4000)
mix phx.server

# Interactive shell with app loaded
iex -S mix phx.server
```

### Database

```bash
# Create database
mix ecto.create

# Run migrations
mix ecto.migrate

# Rollback last migration
mix ecto.rollback

# Reset database (drop, create, migrate, seed)
mix ecto.reset

# Generate new migration
mix ecto.gen.migration migration_name
```

### Testing

```bash
# Run all tests
mix test

# Run specific test file
mix test test/path/to/test_file.exs

# Run specific test by line number
mix test test/path/to/test_file.exs:42

# Run with coverage report
mix test --cover

# Reset test database (useful when migrations change)
MIX_ENV=test mix ecto.reset
```

### Code Quality

```bash
# Format code (auto-fix)
mix format

# Check formatting without fixing
mix format --check-formatted

# Run linter with strict mode
mix credo --strict

# Combined quality check
mix format && mix credo --strict
```

### Assets

```bash
# Setup assets (install Tailwind and esbuild if missing)
mix assets.setup

# Install node dependencies
cd assets && npm install && cd ..

# Build assets for development
mix assets.build

# Build and minify assets for production
mix assets.deploy
```

## Architecture Overview

Findly Now is a **Phoenix monolith** using **Domain-Driven Design** with six bounded contexts:

### DDD Contexts

1. **Accounts**: User authentication (magic links), profile management, role-based access
2. **Organizations**: B2B venue management, staff invitations, org-level settings
3. **Posts**: Core domain - LOST/FOUND posts with location, status lifecycle, search
4. **Media**: Asset management, thumbnail generation, EXIF stripping, media processing
5. **Matching**: AI-powered match candidates between LOST and FOUND posts
6. **Mailers**: Email composition, delivery tracking, rate limiting

**Cross-Context Communication Rule**: Contexts MUST use public API functions only. Never query another context's Ecto schemas directly.

```elixir
# ❌ WRONG - Direct schema access
Repo.get(Media.MediaAsset, id)

# ✅ CORRECT - Public API
Media.get_post_media(post_id)
```

### Key Technologies

- **Elixir 1.16+ / OTP 26+**: Concurrency, fault tolerance
- **Phoenix 1.7+**: Web framework with LiveView for real-time UI
- **Ecto 3.11+**: Database library with PostGIS support
- **Oban 2.17+**: Background job queue (Postgres-backed)
- **Supabase**: Managed Postgres with PostGIS, object storage, magic-link auth
- **Guardian 2.3+**: JWT-based authentication
- **Swoosh**: Email delivery with adapter support
- **ffmpeg / ExifTool / ImageMagick**: Media processing
- **Dotenvy**: Environment variable loading from `.env` files

### Background Jobs (Oban)

All async operations are implemented as idempotent Oban jobs:

- `Media.ProcessAsset`: Thumbnail generation, video transcoding, EXIF stripping
- `Mailers.SendMatchToFound`: Email FOUND owner when match confirmed
- `Mailers.ContactOwner`: Email post owner with rate limiting
- `Matching.GenerateCandidates`: AI-powered match suggestions

**Idempotency Rule**: All jobs must check state before processing to safely handle retries.

## Project Structure

```
lib/
├── findly_now/                # Business logic (DDD contexts)
│   ├── accounts.ex            # Accounts context (public API)
│   ├── accounts/              # Accounts schemas and logic
│   ├── organizations.ex       # Organizations context
│   ├── organizations/         # Org schemas
│   ├── posts.ex               # Posts context
│   ├── posts/                 # Post schemas
│   ├── media.ex               # Media context
│   ├── media/                 # Media schemas
│   ├── matching.ex            # Matching context
│   ├── matching/              # Match schemas
│   ├── mailers.ex             # Mailers context
│   ├── mailers/               # Email schemas
│   ├── workers/               # Oban background jobs
│   ├── repo.ex                # Ecto repo
│   └── application.ex         # OTP application
├── findly_now_web/            # Web layer
│   ├── controllers/           # JSON API and page controllers
│   ├── live/                  # LiveView modules
│   ├── components/            # Reusable UI components
│   ├── endpoint.ex            # Phoenix endpoint
│   ├── router.ex              # Route definitions
│   └── gettext.ex             # Internationalization
priv/
├── repo/
│   ├── migrations/            # Database migrations
│   └── seeds.exs              # Seed data
└── static/                    # Compiled assets
```

## Database & PostGIS

- **Primary DB**: Supabase Postgres 15+ with PostGIS extension
- **Location Column**: `location GEOMETRY(Point, 4326)` (WGS 84)
- **GIST Index**: Always index location columns with `USING GIST` for fast radius queries

### Running Migrations

```bash
# Generate migration
mix ecto.gen.migration add_location_to_posts

# Edit priv/repo/migrations/TIMESTAMP_add_location_to_posts.exs
# Run migration
mix ecto.migrate
```

## Validation Rules (Business Logic)

- **Media Limits**: Max 7 photos + 3 videos per post
- **FOUND Posts**: Must have a `location` (lat/lng)
- **LOST Posts**: Location is optional
- **Search**: `type` parameter is always required (LOST or FOUND)
- **Rate Limits**: See `/docs/LIMITS.md`
- **EXIF Stripping**: All photos must have EXIF metadata removed before storage

## Documentation Files

**ALWAYS read these before making architectural changes:**

- `/docs/ARCHITECTURE.md`: System design, DDD contexts, tech stack, decision log
- `/docs/CONTRACTS.md`: Complete API specifications (endpoints, validation, errors)
- `/docs/LIMITS.md`: Rate limits, media constraints, performance targets
- `/docs/DEPLOY.md`: Production deployment guide (Gigalixir + Supabase)
- `/docs/AGENTS.md`: Agent roles and workflows for development team
- `/docs/PRODUCT-VISION.md`: Product requirements and user stories

**Decision Log**: When making significant architectural changes, add an entry to `ARCHITECTURE.md` Decision Log following the template.

## Common Patterns

### Creating a New Context Function

```elixir
# In lib/findly_now/posts.ex (public API)
defmodule FindlyNow.Posts do
  alias FindlyNow.Posts.Post
  alias FindlyNow.Repo

  @doc """
  Creates a new post.
  """
  def create_post(user_id, attrs) do
    %Post{user_id: user_id}
    |> Post.changeset(attrs)
    |> Repo.insert()
  end
end
```

### Creating an Oban Job

```elixir
# In lib/findly_now/workers/example_worker.ex
defmodule FindlyNow.Workers.ExampleWorker do
  use Oban.Worker, queue: :default, max_attempts: 20

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"resource_id" => id}}) do
    # Check idempotency
    resource = Repo.get!(Resource, id)
    if resource.processed, do: return(:ok)

    # Do work
    {:ok, _} = process(resource)
    {:ok, _} = Repo.update(Resource.changeset(resource, %{processed: true}))

    :ok
  end
end
```

### Testing

```elixir
# In test/findly_now/posts_test.exs
defmodule FindlyNow.PostsTest do
  use FindlyNow.DataCase, async: true

  alias FindlyNow.Posts

  describe "create_post/2" do
    test "creates a FOUND post with location" do
      user = insert(:user)
      attrs = %{type: "FOUND", location: %{lat: 37.7749, lng: -122.4194}}

      assert {:ok, post} = Posts.create_post(user.id, attrs)
      assert post.type == "FOUND"
      assert post.location != nil
    end
  end
end
```

## Deployment

- **Platform**: Gigalixir (Elixir PaaS)
- **Database**: Supabase Postgres with PostGIS
- **Storage**: Supabase Storage (S3-compatible)
- **Environment Variables**: See `/docs/DEPLOY.md` for complete list

```bash
# Deploy to Gigalixir
git push gigalixir main

# Run migrations on production
gigalixir run mix ecto.migrate

# Check application status
gigalixir ps
```

## Quality Gates

Before committing:

1. ✅ Run `mix format` (auto-formatting)
2. ✅ Run `mix credo --strict` (linting)
3. ✅ Run `mix test` (all tests passing)
4. ✅ Verify no DDD violations (contexts respect boundaries)
5. ✅ Update documentation if architecture/API changed

## Environment Variables

Create a `.env` file in the project root for local development. The `dotenvy` library automatically loads these variables.

Required variables:
- `SUPABASE_URL`: Your Supabase project URL
- `SUPABASE_ANON_KEY`: Supabase anonymous/public key
- `SUPABASE_SERVICE_KEY`: Supabase service role key (for admin operations)
- `DATABASE_URL`: Postgres connection string (from Supabase)
- `SECRET_KEY_BASE`: Phoenix secret key (run `mix phx.gen.secret`)

Optional for production:
- `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`: Email delivery
- `GUARDIAN_SECRET_KEY`: JWT signing key (defaults to SECRET_KEY_BASE)

See `.env.example` and `/docs/DEPLOY.md` for complete list.

## Agent Workflow Guidelines

When working on tasks:
- **Run tasks in parallel** when using specialized agents (e.g., backend + frontend agents)
- **Never start the server** unless explicitly requested by the user
- **Always consult `/docs`** before making architectural changes
- **Use the doc-guardian-architect agent** to verify documentation is updated alongside code changes

## Need Help?

1. Check `/docs` directory for detailed specifications
2. Review existing context implementations for patterns
3. Consult `/docs/ARCHITECTURE.md` Decision Log for past decisions
4. Refer to `/docs/CONTRACTS.md` for API specifications