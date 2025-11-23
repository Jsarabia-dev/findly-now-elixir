# Findly Now — ARCHITECTURE.md

> **Version:** 1.5 (MVP - Phase 1 & 2 Complete)
> **Last updated:** 2025-09-30
> **Audience:** Engineering, DevOps

---

## Table of Contents

1. [System Overview](#system-overview)
2. [Technology Stack](#technology-stack)
3. [DDD Contexts & Boundaries](#ddd-contexts--boundaries)
4. [Database Design](#database-design)
5. [Background Jobs](#background-jobs)
6. [API Design Philosophy](#api-design-philosophy)
7. [Security & Privacy](#security--privacy)
8. [Performance Targets](#performance-targets)
9. [Testing Strategy](#testing-strategy)
10. [Decision Log](#decision-log)

---

## System Overview

Findly Now is a **Phoenix (Elixir) monolith** with LiveView UI and JSON API endpoints. It follows **Domain-Driven Design (DDD)** principles to maintain clear boundaries between contexts, enabling future extraction into microservices if needed.

### Architecture Diagram (Logical)

```
┌─────────────────────────────────────────────────────────┐
│                     Client Layer                        │
│  ┌──────────────┐              ┌───────────────────┐    │
│  │ Phoenix      │              │  JSON API         │    │
│  │ LiveView UI  │              │  (Mobile/3rd-party)│   │
│  └──────────────┘              └───────────────────┘    │
└─────────────────────────────────────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────────────┐
│              Phoenix Application (Elixir/OTP)           │
│                                                         │
│  ┌───────────┐  ┌──────────┐  ┌──────┐  ┌──────────┐    │
│  │ Accounts  │  │   Posts  │  │Media │  │ Matching │    │
│  │  Context  │  │  Context │  │Context│  │ Context │    │
│  └───────────┘  └──────────┘  └──────┘  └──────────┘    │
│                                                         │
│  ┌───────────┐  ┌──────────┐                            │
│  │   Orgs    │  │ Mailers  │                            │
│  │  Context  │  │  Context │                            │
│  └───────────┘  └──────────┘                            │
└─────────────────────────────────────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────────────┐
│                  Data & Services Layer                   │
│                                                          │
│  ┌──────────────┐  ┌───────────┐  ┌─────────────────┐ │
│  │  Supabase    │  │   Oban    │  │  External APIs  │ │
│  │  (Postgres/  │  │(Background│  │  (OpenAI, SMTP) │ │
│  │   PostGIS,   │  │   Jobs)   │  │                 │ │
│  │   Storage,   │  │           │  │                 │ │
│  │   Auth)      │  │           │  │                 │ │
│  └──────────────┘  └───────────┘  └─────────────────┘ │
└─────────────────────────────────────────────────────────┘
```

**Key characteristics:**

- **Monolith first**: simpler deployment, co-located transactions, easier debugging
- **DDD boundaries**: strict context separation to enable future service extraction
- **Async-first**: long-running operations (media processing, email) run as Oban jobs
- **Stateless**: horizontally scalable web/worker processes

---

## Technology Stack

### Core Application

- **Elixir 1.16+** / **OTP 26+**: Concurrency, fault tolerance, hot code reloading
- **Phoenix 1.7+**: Web framework with LiveView and JSON API support
- **Ecto 3.11+**: Database library with PostGIS support
- **Phoenix LiveView**: Real-time, server-rendered UI components

### Data & Storage

- **Supabase Postgres 15+**: Primary database with PostGIS extension enabled
- **PostGIS 3.4+**: Geospatial queries (distance, radius searches)
- **Supabase Storage**: Object storage for media assets (photos, videos)
- **Supabase Auth**: Magic link authentication

### Background Processing

- **Oban 2.17+**: Job queue for async tasks (media processing, email)

### Media Processing

- **ffmpeg**: Video transcoding, thumbnail generation
- **ExifTool**: EXIF metadata stripping (privacy)
- **ImageMagick / libvips**: Image resizing, format conversion

### External Services

- **SMTP Provider** (SendGrid, Postmark, or Mailgun): Transactional email delivery

### Deployment

- **Gigalixir**: PaaS for Elixir applications (uses Buildpacks)

---

## DDD Contexts & Boundaries

### Context Definitions

Each context is a **boundary** with:

- Its own schemas, changesets, and business logic
- Public API functions (used by other contexts)
- No direct access to other contexts' schemas

#### 1. **Accounts Context**

**Purpose**: User authentication, identity, and profile management

**Responsibilities:**

- User registration via magic link
- Email verification and session management
- User profile updates (display name, email)
- Role-based access control (user, org_admin, staff)

**Public API:**

- `Accounts.get_user(id)`
- `Accounts.create_magic_link(email)`
- `Accounts.verify_magic_link(token)`
- `Accounts.update_user(user, attrs)`

**Schemas:**

- `User`: id, email, display_name, role, org_id (nullable), inserted_at, updated_at

---

#### 2. **Organizations Context**

**Purpose**: Manage organizations (B2B venues) and staff invitations

**Responsibilities:**

- Organization CRUD
- Invite staff via email (magic link)
- Manage org-level settings (name, slug, logo, plan)
- Track invite status (pending, accepted, expired)

**Public API:**

- `Organizations.create_org(attrs)`
- `Organizations.get_org(id)`
- `Organizations.invite_staff(org_id, email, role)`
- `Organizations.accept_invite(token)`
- `Organizations.list_org_staff(org_id)`

**Schemas:**

- `Organization`: id, name, slug, logo_url, plan (free, pro), inserted_at, updated_at
- `OrgInvite`: id, org_id, email, role, status (pending, accepted, expired), token, expires_at

---

#### 3. **Posts Context**

**Purpose**: Core domain - managing LOST and FOUND posts

**Responsibilities:**

- Post creation (LOST, FOUND)
- Location validation (FOUND must have location, LOST optional)
- Post status lifecycle (active → resolved)
- Search and filtering (text, type, radius, org_id)
- Contact owner functionality

**Public API:**

- `Posts.create_post(user_id, attrs)`
- `Posts.get_post(id)`
- `Posts.update_post(post, attrs)`
- `Posts.search_posts(filters)` (type, q, near, radius, since, org_id)
- `Posts.contact_owner(post_id, sender_id, message)`
- `Posts.mark_resolved(post_id)`

**Schemas:**

- `Post`: id, type (LOST|FOUND), status (active|resolved), caption, tags (array), location (PostGIS Point), user_id, org_id (nullable), inserted_at, updated_at, metadata (JSONB)

---

#### 4. **Media Context**

**Purpose**: Media asset management and processing

**Responsibilities:**

- Generate presigned upload URLs
- Store media metadata (storage path, thumbnails)
- Process media (thumbnails, video transcoding, EXIF stripping)
- Enforce media limits (≤7 photos, ≤3 videos per post)

**Public API:**

- `Media.generate_presigned_urls(file_specs)`
- `Media.create_media_asset(post_id, attrs)`
- `Media.process_asset(asset_id)` (triggers Oban job)
- `Media.get_post_media(post_id)`

**Schemas:**

- `MediaAsset`: id, post_id, kind (photo|video), storage_path, public_url, thumbnail_512_url, thumbnail_128_url, poster_url (for videos), order_index, metadata (JSONB), inserted_at, updated_at

---

#### 5. **Matching Context**

**Purpose**: Generate and manage match candidates between LOST and FOUND posts

**Responsibilities:**

- Generate match candidates (text similarity + geo proximity)
- Store match score and reasoning
- Handle confirm/reject actions
- Track mutual confirmation (both sides confirmed)

**Public API:**

- `Matching.generate_candidates(post_id)` (triggers Oban job)
- `Matching.get_matches_for_post(post_id)`
- `Matching.confirm_match(match_id, user_id)`
- `Matching.reject_match(match_id, user_id)`

**Schemas:**

- `Match`: id, post_id, candidate_post_id, score (0-100), status (pending|confirmed|rejected|mutual), reasons (array), confirmed_by_user_id, both_confirmed_at, inserted_at, updated_at

---

#### 6. **Mailers Context**

**Purpose**: Email composition, delivery, and tracking

**Responsibilities:**

- Send match confirmation emails (to FOUND owner)
- Send contact owner emails
- Track outbound email status (queued, sent, failed)
- Set Reply-To headers correctly

**Public API:**

- `Mailers.send_match_confirmed(match_id, confirmer_id)` (triggers Oban job)
- `Mailers.send_contact_owner(post_id, sender_id, message)` (triggers Oban job)
- `Mailers.track_email(attrs)`

**Schemas:**

- `OutboundEmail`: id, to, reply_to, template (match_confirmed, contact_owner), status (queued, sent, failed), sent_at, metadata (JSONB), inserted_at, updated_at

---

### Cross-Context Communication Rules

1. **Never access another context's schemas directly**

   - ❌ `Repo.get(Media.MediaAsset, id)` from Posts context
   - ✅ `Media.get_post_media(post_id)` public API
2. **Use public API functions only**

   - Each context exposes a documented public API
   - Internal functions are private (defp)
3. **Pass IDs, not structs**

   - ❌ `Mailers.send_email(post: %Post{...})`
   - ✅ `Mailers.send_contact_owner(post_id, sender_id, message)`
4. **Avoid circular dependencies**

   - If Context A needs Context B and vice versa, consider introducing an event/message layer (future: Oban triggers or PubSub)
5. **Transaction boundaries**

   - Multi-context operations should use `Ecto.Multi` or explicit transaction management
   - Example: Creating a post with media assets

---

## Database Design

### Schema Naming Conventions

- Singular table names (e.g., `user`, `post`, `media_asset`)
- Snake_case for column names
- Primary keys: `id` (UUID or BigInt)
- Foreign keys: `<context>_id` (e.g., `user_id`, `post_id`)
- Timestamps: `inserted_at`, `updated_at` (auto-managed by Ecto)

### PostGIS Setup

- Enable PostGIS extension: `CREATE EXTENSION IF NOT EXISTS postgis;`
- Location column: `location GEOMETRY(Point, 4326)` (WGS 84 coordinate system)
- GIST index on location for fast radius queries: `CREATE INDEX posts_location_idx ON posts USING GIST (location);`

### Indexes (Critical for Performance)

- `users`: email (unique), org_id
- `posts`: user_id, org_id, type, status, inserted_at, location (GIST)
- `media_assets`: post_id, kind, order_index
- `matches`: post_id, candidate_post_id, status
- `org_invites`: org_id, email, token (unique), status

### Migrations Strategy

- Use Ecto migrations for schema changes
- Run migrations on deploy: `mix ecto.migrate`
- Rollback plan: keep migrations reversible when possible

---

## Background Jobs

### Oban Queues


| Queue Name | Concurrency | Priority | Purpose                                    |
| ---------- | ----------- | -------- | ------------------------------------------ |
| `media`    | 10          | 1        | Media processing (thumbnails, transcoding) |
| `mailers`  | 20          | 1        | Email sending                              |
| `matching` | 3           | 3        | Match candidate generation                 |

### Job Idempotency

All jobs must be **idempotent** (safe to retry):

- Check state before processing (e.g., check if media already processed)
- Use database locks or `FOR UPDATE` if needed
- Return `:ok` early if already processed

### Error Handling

- Jobs retry with exponential backoff (Oban default: 20 attempts)
- Log failures to `outbound_email` table or similar tracking
- For MVP: no dedicated Dead Letter Queue (DLQ); use file logs

### Key Jobs

#### `Media.ProcessAsset`

- **Input:** `asset_id`
- **Actions:**
  1. Download from Supabase Storage
  2. Strip EXIF metadata
  3. Generate thumbnails (512px, 128px)
  4. For videos: transcode to 720p MP4
  5. Upload processed assets back to Storage
  6. Update `MediaAsset` record with new URLs

#### `Mailers.SendMatchToFound`

- **Input:** `match_id`, `confirmer_id`
- **Actions:**
  1. Fetch match, FOUND post, confirmer details
  2. Compose email with Reply-To = confirmer email
  3. Send via SMTP provider
  4. Record in `OutboundEmail` table

#### `Mailers.ContactOwner`

- **Input:** `post_id`, `sender_id`, `message`
- **Actions:**
  1. Fetch post owner, sender details
  2. Compose email with Reply-To = sender email
  3. Apply rate limit check (3 emails/day/recipient/sender)
  4. Send via SMTP provider
  5. Record in `OutboundEmail` table

---

## API Design Philosophy

### Principles

1. **RESTful conventions**: Use standard HTTP methods (GET, POST, PATCH, DELETE)
2. **JSON responses**: Consistent format with `data` and `errors` keys
3. **Version endpoints**: Start with `/api/v1/...` for future-proofing
4. **Pagination**: Use limit/offset or cursor-based for large lists
5. **Filtering**: Support query params for common filters (type, status, org_id)

### Authentication

- **Magic link only** (MVP): Supabase Auth generates tokens
- Pass JWT in `Authorization: Bearer <token>` header
- Validate token on each request using Supabase Auth library

### Error Responses

```json
{
  "errors": [
    {
      "code": "validation_error",
      "message": "Location is required for FOUND posts",
      "field": "location"
    }
  ]
}
```

### Rate Limiting

- Implemented at application level (not Supabase)
- Track limits in Redis or Postgres (MVP: Postgres with row-level locks)
- Return `429 Too Many Requests` with `Retry-After` header

---

## Security & Privacy

### Data Protection

1. **EXIF Stripping**: Remove all EXIF metadata from photos on ingest (Media.ProcessAsset job)
2. **Location Privacy**: Location is user-provided, not extracted from EXIF
3. **Email Privacy**: Emails never exposed in UI; only used in Reply-To headers
4. **PII Minimization**: Collect only display_name and email; no phone numbers in MVP

### Authentication & Authorization

- **Magic link**: Single-use tokens with 15-minute expiration
- **Role-based access**: user, org_admin, staff
  - `user`: can create posts, contact owners
  - `staff`: can view org feed, manage org posts
  - `org_admin`: can invite staff, manage org settings

### Abuse Prevention

1. **Rate limits**: See /docs/LIMITS.md
2. **Content moderation**: Basic bad-word filter on post creation
3. **CAPTCHA**: Optional on anomalies (spike detection)
4. **Email verification**: Magic link ensures valid email addresses

### Data Retention

- **Active posts**: No expiration (MVP)
- **Resolved posts**: Kept indefinitely (future: 90-day archive)
- **Drafts**: Auto-delete after 7 days of inactivity
- **Outbound emails**: Log retained for 30 days

---

## Performance Targets

### Response Times (P95)

- **Web pages**: < 2s on 4G
- **API endpoints**: < 500ms
- **Background jobs**:
  - Media processing: < 30s
  - Email sending: < 3s

### Throughput

- **Concurrent requests**: 100+ (vertical scaling via Gigalixir dynos)
- **Background job processing**: 50 jobs/sec (multi-queue)

### Database Queries

- **Search with geo filter**: < 200ms (GIST index critical)
- **Post detail fetch**: < 50ms (indexed lookups)

### Media Upload

- **Presigned URLs**: Generated in < 100ms
- **Client-side upload**: Parallel, 10 files max
- **Total upload time**: Target < 30s for 10 files (depends on client connection)

---

## Testing Strategy

Findly Now employs a comprehensive testing strategy covering all layers of the application, from business logic to API endpoints. The test suite ensures code quality, catches regressions early, and provides confidence for refactoring.

### Test Coverage Overview

**Total Tests: 275**

- **Unit Tests**: 146 tests (Business logic layer - DDD contexts)
- **Integration Tests**: 129 tests (API layer - Controllers)

### Testing Philosophy

1. **Test Pyramid**: Follow the test pyramid with more unit tests than integration tests
2. **Fast Feedback**: All tests use `async: true` for parallel execution where safe
3. **DDD Compliance**: Tests only use public context APIs, never direct database access
4. **Factory-Based**: Use ExMachina for clean, maintainable test data
5. **Comprehensive Coverage**: Test happy paths, error cases, edge cases, and authorization

### Test Infrastructure

#### Test Configuration

- **File**: `test/test_helper.exs`
- **Purpose**: ExUnit configuration with Ecto SQL Sandbox for database isolation
- **Database**: Uses `findly_now_test` database with automatic rollback after each test

#### Test Cases

- **DataCase** (`test/support/data_case.ex`): For testing contexts and business logic

  - Sets up Ecto sandbox for database isolation
  - Provides `errors_on/1` helper for changeset validation testing
  - Imports factory functions for test data generation
- **ConnCase** (`test/support/conn_case.ex`): For testing controllers and API endpoints

  - Sets up test connections and routing
  - Provides `register_and_log_in_user/1` for authenticated tests
  - Provides `authenticate_as/2` for custom user authentication
  - Includes Phoenix.ConnTest helpers

#### Test Factories

- **File**: `test/support/factory.ex`
- **Purpose**: ExMachina factories for all domain entities
- **Entities Covered**:
  - Users (regular, staff, org_admin)
  - Organizations
  - Posts (LOST, FOUND, active, resolved)
  - Media Assets (photos, videos)
  - Matches (pending, confirmed, mutual)
  - Outbound Emails
- **Helper Functions**:
  - `post_with_media/1`: Creates posts with associated media
  - `user_with_org/1`: Creates users belonging to organizations

### Unit Tests (Contexts)

Unit tests verify business logic, validation rules, and data integrity at the context level.

#### Accounts Context (27 tests)

- **File**: `test/findly_now/accounts_test.exs`
- **Coverage**:
  - User CRUD operations
  - Email validation and uniqueness
  - Role management (user, staff, org_admin)
  - Organization assignment
  - Display name length validation

#### Organizations Context (34 tests)

- **File**: `test/findly_now/organizations_test.exs`
- **Coverage**:
  - Organization CRUD
  - Slug format validation and uniqueness
  - Staff invitation flow
  - Authorization checks (is_org_admin?, is_org_member?)
  - Org staff listing

#### Posts Context (34 tests)

- **File**: `test/findly_now/posts_test.exs`
- **Coverage**:
  - Post creation (LOST/FOUND)
  - Location requirement for FOUND posts
  - Search and filtering
  - Status lifecycle (active → resolved)
  - Caption length validation

#### Media Context (22 tests)

- **File**: `test/findly_now/media_test.exs`
- **Coverage**:
  - Media asset CRUD
  - File validation (type, size, count)
  - Presigned URL generation validation
  - Background job enqueueing (process_asset)

#### Matching Context (18 tests)

- **File**: `test/findly_now/matching_test.exs`
- **Coverage**:
  - Match creation
  - Score validation (0-100 range)
  - Match confirmation and rejection
  - Status transitions (pending → confirmed/rejected → mutual)

#### Mailers Context (11 tests)

- **File**: `test/findly_now/mailers_test.exs`
- **Coverage**:
  - Email tracking
  - Job enqueueing (send_match_confirmed, send_contact_owner)
  - Metadata storage

### Integration Tests (Controllers)

Integration tests verify API endpoints, request/response formats, authentication, and authorization.

#### Auth Controller (19 tests)

- **File**: `test/findly_now_web/controllers/api/auth_controller_test.exs`
- **Endpoints**:
  - `POST /api/v1/auth/magic-link`: Magic link generation
  - `POST /api/v1/auth/verify`: Token verification
  - `GET /api/v1/auth/me`: Current user endpoint
- **Coverage**: Rate limiting, validation errors, authentication flow, error responses

#### Post Controller (45 tests)

- **File**: `test/findly_now_web/controllers/api/post_controller_test.exs`
- **Endpoints**:
  - `POST /api/v1/posts`: Create post
  - `GET /api/v1/posts/:id`: Show post
  - `GET /api/v1/posts`: Search posts
  - `PATCH /api/v1/posts/:id`: Update post
  - `DELETE /api/v1/posts/:id`: Delete post
  - `POST /api/v1/posts/:id/contact`: Contact owner
  - `GET /api/v1/posts/:id/status`: Check status
- **Coverage**: CRUD operations, search, authorization, validation, contact flow

Note: Tests for background job processing may be limited in scope for MVP.

#### Media Controller (16 tests)

- **File**: `test/findly_now_web/controllers/api/media_controller_test.exs`
- **Endpoints**:
  - `POST /api/v1/media/presigned-urls`: Generate presigned upload URLs
- **Coverage**: File validation (type, size, count), error handling, authentication

#### Organization Controller (27 tests)

- **File**: `test/findly_now_web/controllers/api/organization_controller_test.exs`
- **Endpoints**:
  - `POST /api/v1/organizations`: Create organization
  - `GET /api/v1/organizations/:id`: Show organization
  - `PATCH /api/v1/organizations/:id`: Update organization
  - `DELETE /api/v1/organizations/:id`: Delete organization
  - `POST /api/v1/organizations/:id/invites`: Create staff invitation
  - `POST /api/v1/organizations/invites/accept`: Accept invitation
  - `GET /api/v1/organizations/:id/posts`: List org posts
- **Coverage**: Org management, authorization, invitation flow, org post feed

#### Match Controller (22 tests)

- **File**: `test/findly_now_web/controllers/api/match_controller_test.exs`
- **Endpoints**:
  - `GET /api/v1/posts/:id/matches`: List matches for post
  - `POST /api/v1/matches/:id/confirm`: Confirm match
  - `POST /api/v1/matches/:id/reject`: Reject match
- **Coverage**: Match listing, confirmation, rejection, org staff authorization

### Running Tests

```bash
# Start PostgreSQL database (if not using Supabase)
brew services start postgresql@15

# Run all tests
mix test

# Run specific test file
mix test test/findly_now/posts_test.exs
mix test test/findly_now_web/controllers/api/post_controller_test.exs

# Run tests with coverage report
mix test --cover

# Run specific test by line number
mix test test/findly_now/posts_test.exs:42

# Run tests matching pattern
mix test --only integration
```

### Test Database Setup

Tests use a separate test database with automatic setup and teardown:

```elixir
# config/test.exs
config :findly_now, FindlyNow.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "findly_now_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2
```

The `Ecto.Adapters.SQL.Sandbox` ensures each test runs in a transaction that's rolled back after completion, providing isolation without database cleanup overhead.

### Continuous Integration

Tests should be run in CI pipelines before deployment:

```bash
# Example CI script
mix deps.get
mix compile --warnings-as-errors
mix format --check-formatted
mix credo --strict
mix test --cover --warnings-as-errors
```

### Coverage Goals

- **Target**: 80%+ code coverage across all contexts
- **Current**: Comprehensive coverage of business logic and API layer
- **Gaps**: Background workers, infrastructure adapters (Supabase, OpenAI) require mocking for full coverage

### Future Testing Improvements

1. **Property-Based Testing**: Add StreamData for testing invariants (e.g., location coordinates always valid)
2. **Performance Testing**: Add load tests for search endpoints and presigned URL generation
3. **E2E Tests**: Add Wallaby tests for critical user flows (post creation, match confirmation)
4. **Contract Testing**: Add Pact tests for external API integrations (Supabase, OpenAI)
5. **Mutation Testing**: Add Muzak for testing test quality

---

## Decision Log

Use this section to record all significant architectural decisions. Each entry should follow the template below.

### Template

```markdown
## [YYYY-MM-DD] [Brief Decision Title]

**Context**: What situation led to this decision? What problem are we solving?

**Decision**: What did we decide to do?

**Alternatives Considered**:
- Alternative 1: Brief description and why it was rejected
- Alternative 2: Brief description and why it was rejected

**Consequences**:
- Positive: Benefits and advantages
- Negative: Trade-offs and limitations
- Neutral: Other impacts to be aware of
```

---

### [2025-09-29] Adopt Phoenix Monolith with DDD Contexts

**Context**: We needed to choose an application architecture that balances initial simplicity with future scalability. The team has Elixir expertise, and we want to ship an MVP quickly while maintaining clean boundaries for eventual service extraction.

**Decision**: Build a Phoenix monolith using Domain-Driven Design (DDD) contexts. Each context (Accounts, Organizations, Posts, Media, Matching, Mailers) will have strict boundaries and public APIs.

**Alternatives Considered**:

- **Microservices from day one**: Rejected due to added operational complexity (multiple deployments, distributed transactions, service mesh) and slower initial velocity.
- **Rails monolith**: Rejected because team has more Elixir experience, and Elixir's concurrency model is better suited for background jobs and real-time features.
- **Serverless functions (AWS Lambda)**: Rejected due to cold start issues for media processing and lack of persistent connections for PostGIS queries.

**Consequences**:

- **Positive**: Faster MVP development, simpler deployment, co-located transactions, easier debugging, strong team expertise in Elixir.
- **Negative**: Must enforce DDD boundaries manually (no physical service boundaries), risk of context leakage if discipline is lacking.
- **Neutral**: Future refactor to microservices will require careful extraction along context lines, but DDD boundaries make this feasible.

---

### [2025-09-29] Use Supabase for Postgres, Storage, and Auth

**Context**: We need a managed Postgres database with PostGIS support, object storage for media, and magic-link authentication. We want to minimize operational overhead and avoid managing multiple services.

**Decision**: Use Supabase as the backend platform for Postgres (with PostGIS), Storage (S3-compatible), and Auth (magic links).

**Alternatives Considered**:

- **AWS RDS + S3 + Cognito**: Rejected due to higher operational complexity (separate services, IAM policies) and steeper learning curve for the team.
- **Heroku Postgres + Cloudinary + Auth0**: Rejected due to higher cost at scale and less integrated experience.
- **Self-hosted Postgres + MinIO + custom auth**: Rejected due to significant DevOps burden and lack of SLA guarantees.

**Consequences**:

- **Positive**: Single vendor, integrated experience, generous free tier, Postgres with PostGIS out-of-the-box, presigned uploads for Storage.
- **Negative**: Vendor lock-in (mitigated by standard Postgres and S3-compatible APIs), some features may require custom implementation if Supabase lacks support.
- **Neutral**: Supabase is early-stage (less mature than AWS), but community and docs are strong; acceptable risk for MVP.

---

### [2025-09-29] Email-Only Communication (MVP)

**Context**: We need a way for users to contact post owners and for match confirmations to trigger owner notifications. Options include in-app chat, SMS, push notifications, or email.

**Decision**: MVP will use **email-only** communication with Reply-To headers. When a user confirms a match, the system emails the FOUND owner with Reply-To set to the confirmer's email. For "Contact owner," we send an email to the owner with Reply-To set to the sender's email.

**Alternatives Considered**:

- **In-app chat**: Rejected for MVP due to complexity (real-time infrastructure, message storage, moderation) and slower time-to-market.
- **SMS/WhatsApp**: Rejected due to cost ($0.01-0.05/message), phone number collection (privacy concerns), and regulatory complexity (TCPA in US).
- **Push notifications**: Rejected because we don't have mobile apps in MVP; web push is less reliable.

**Consequences**:

- **Positive**: Simple to implement, leverages existing SMTP infrastructure, no additional data collection (email already required for auth), low cost.
- **Negative**: Less immediate than SMS/chat, relies on users checking email, no read receipts or typing indicators.
- **Neutral**: Can add in-app chat or SMS in future versions based on user feedback.

---

### [2025-09-30] Adopt Guardian for JWT Authentication

**Context**: We need a robust JWT token management system for stateless authentication across API requests. While Supabase Auth handles magic link generation and token verification, we need server-side JWT generation and validation for our own API endpoints after users authenticate.

**Decision**: Use Guardian (v2.3+) as our JWT library. Guardian integrates with Supabase Auth: after verifying a magic link token via Supabase, we generate our own Guardian JWT with 1-hour expiry for subsequent API requests. Guardian tokens contain user ID in claims and are validated via `FindlyNowWeb.Plugs.Authenticate`.

**Alternatives Considered**:

- **Supabase JWT only**: Rejected because Supabase JWTs are designed for client-side use and have longer expiry (default 1 hour, max 1 week). We want tighter control over token lifecycle.
- **Custom JWT implementation with Joken**: Rejected because Guardian provides better integration with Phoenix, built-in token refresh patterns, and active maintenance.
- **Session-based auth with Phoenix.Token**: Rejected because we need stateless authentication for mobile apps and third-party API consumers.

**Consequences**:

- **Positive**: Industry-standard JWT library with excellent Elixir/Phoenix integration, clear separation between Supabase Auth (magic link verification) and app-level JWTs (API authentication), supports token refresh patterns.
- **Negative**: Adds dependency, requires secret key management (`GUARDIAN_SECRET_KEY`), slightly more complex auth flow (two-token system).
- **Neutral**: Guardian tokens are stateless (can't revoke except via expiry), but 1-hour TTL mitigates risk; can add token blacklist later if needed.

---

### [2025-09-30] Implement Storage Adapter Pattern with Behaviour

**Context**: We need clean abstraction for file storage operations (upload, download, presigned URLs) to avoid vendor lock-in and enable testing. Direct Supabase Storage API calls throughout the codebase would violate DDD principles and make swapping providers difficult.

**Decision**: Create `FindlyNow.Infrastructure.Storage.StorageBehaviour` defining the interface, and `FindlyNow.Infrastructure.Storage.SupabaseStorage` implementing it. Media context uses `Application.get_env(:findly_now, :storage_adapter)` for dependency injection, enabling mock adapters in tests and easy migration to S3/GCS if needed.

**Alternatives Considered**:

- **Direct Supabase API calls**: Rejected due to vendor lock-in, difficulty testing, and violation of DDD infrastructure layer principles.
- **ExAws with S3 adapter only**: Rejected because we're using Supabase Storage (S3-compatible but with different API), and we want first-class Supabase support.
- **Waffle or Arc (file upload libraries)**: Rejected because they're designed for local/S3 storage patterns and don't cleanly support presigned URLs (core to our upload flow).

**Consequences**:

- **Positive**: Clean abstraction enables testing with mock adapter, easy migration to different storage backends, follows DDD infrastructure layer patterns, presigned URL support is first-class.
- **Negative**: Adds layer of indirection, requires maintaining behaviour contract as storage needs evolve.
- **Neutral**: Behaviour pattern is standard in Elixir for adapters; team is familiar with this approach from Ecto adapters.

---

### [2025-09-30] Use Swoosh for Email Delivery with SMTP Backend

**Context**: We need transactional email delivery for magic links, match notifications, and contact owner messages. Emails must be reliable, trackable, and work with standard SMTP providers (SendGrid, Postmark, Mailgun). Supabase Auth handles magic link emails, but we need our own mailer for app-generated emails.

**Decision**: Use Swoosh (Elixir email library) with SMTP adapter for production and Local adapter for development. Configure via `config/runtime.exs` with SMTP credentials from environment variables. All emails use `FindlyNow.Mailer.deliver/1` with proper error handling and tracking in `outbound_emails` table.

**Alternatives Considered**:

- **Supabase Auth emails only**: Rejected because Supabase Auth only sends auth-related emails (magic links, password resets); we need custom emails for matches and contact messages.
- **Bamboo (alternative Elixir mailer)**: Rejected because Swoosh is better maintained, has more adapters, and is the default in Phoenix 1.7+.
- **Direct SMTP with gen_smtp**: Rejected due to lower-level API, more manual connection handling, and lack of adapter ecosystem (testing, logging).
- **Third-party transactional email API (Postmark, SendGrid) directly**: Rejected because we want abstraction layer; Swoosh supports these providers via adapters.

**Consequences**:

- **Positive**: Standard Phoenix 1.7+ mailer library, supports multiple adapters (SMTP, SendGrid API, Postmark API), built-in testing with Local adapter, integrates with Oban for background sending.
- **Negative**: Requires SMTP provider account and credentials management, email delivery failures need retry logic (handled by Oban max_attempts).
- **Neutral**: SMTP is legacy but universal; can switch to provider-specific API adapters (SendGrid, Postmark) later for better deliverability features.

---

### [2025-09-30] Split Production Config into Compile-Time and Runtime Files

**Context**: Original config/prod.exs mixed compile-time configuration (Oban plugins, security settings) with runtime secrets (DATABASE_URL, SECRET_KEY_BASE), requiring rebuild for any config change. This violates 12-factor app principles (config via environment) and complicates deployment (can't change pool size without rebuild).

**Decision**: Split production configuration:

- **config/prod.exs**: Compile-time settings (Oban plugins, Guardian algorithms, security headers, telemetry config) — baked into release at build time
- **config/runtime.exs**: Runtime environment variables (DATABASE_URL, OBAN_QUEUES, feature flags, SMTP credentials) — loaded at application startup

Implement dynamic `OBAN_QUEUES` parsing: `"media:5,matching:3,mailers:10,default:2"` format allows adjusting queue concurrency without code changes or rebuilds. Add comprehensive validation in runtime.exs to fail fast on startup if required variables missing.

**Alternatives Considered**:

- **Single config/prod.exs with System.get_env**: Rejected because mix release compiles config/prod.exs at build time; environment variables aren't available.
- **All config in runtime.exs**: Rejected because compile-time optimizations (Guardian algorithm selection, Oban plugin configuration) benefit from compile-time evaluation.
- **Environment-specific builds (prod-web, prod-worker)**: Rejected due to deployment complexity; better to use same release with different OBAN_QUEUES env var.

**Consequences**:

- **Positive**: True 12-factor app compliance, single release for web+worker (differentiated by OBAN_QUEUES), can adjust pool size/queue concurrency without rebuild, helpful validation errors on startup ("Missing: DATABASE_URL, SECRET_KEY_BASE").
- **Negative**: Slightly more complex configuration flow (two config files instead of one), developers must understand compile-time vs runtime distinction.
- **Neutral**: runtime.exs pattern is standard in Phoenix 1.7+ and Elixir 1.11+ (replaces releases.exs); team familiar with pattern.

---

### [2025-09-30] Separate Web and Worker Processes via Dynamic Oban Queues

**Context**: Web dynos need to respond quickly to HTTP requests but shouldn't run long-running background jobs (media processing, matching). Worker dynos should process background jobs but don't need HTTP server. Sharing all queues across all dynos wastes resources and degrades web response times under high job load.

**Decision**: Use dynamic OBAN_QUEUES environment variable to configure different queue sets per dyno type:

- **Web dynos**: `OBAN_QUEUES="web:10"` — only fast, user-facing operations
- **Worker dynos**: `OBAN_QUEUES="media:5,matching:3,mailers:10,default:2"` — all background job queues

Same release, same codebase, same database — only environment variable differs. On Gigalixir: deploy as two separate apps sharing DATABASE_URL, each with different OBAN_QUEUES configuration.

**Alternatives Considered**:

- **All queues on all dynos**: Rejected because background jobs starve web request threads under high load, degrading P95 response times.
- **Separate codebases (web app, worker app)**: Rejected due to deployment complexity, code duplication, and versioning challenges (must deploy both on every change).
- **DYNO_TYPE=web/worker env var approach**: Rejected in favor of OBAN_QUEUES because it's more flexible (can create specialized worker pools like "media-only workers").

**Consequences**:

- **Positive**: Independent horizontal scaling (add more workers without adding web servers), cost optimization (workers can use cheaper, high-memory instances), clear separation of concerns, same codebase simplifies deployments.
- **Negative**: Requires careful configuration management (web and worker env vars must stay in sync except OBAN_QUEUES), slightly more complex deployment documentation.
- **Neutral**: Pattern is standard in Rails/Sidekiq and other background job ecosystems; Elixir community less familiar but well-documented in Gigalixir/Heroku guides.

---

### [2025-10-02] Phoenix LiveView Message Passing for Async Operations

**Context**: Post creation was blocking the UI during file uploads and database operations, preventing loading states from appearing. Users saw no feedback during 5-30 second submission process when uploading multiple files or processing large media.

**Decision**: Implement message passing pattern where `handle_event` sets loading state and sends message to self via `send(self(), :do_submit_post)`, then `handle_info` processes actual work. This ensures LiveView re-renders with loading state visible before heavy operations begin.

**Alternatives Considered**:

- **Synchronous processing**: Rejected because loading state never appears (set and unset in same callback cycle)
- **Task.async**: Rejected because LiveView callbacks are process-isolated; Task doesn't have socket access
- **JavaScript polling**: Rejected because adds complexity and doesn't leverage LiveView's strengths

**Consequences**:

- **Positive**: Loading states appear immediately, better UX, matches Phoenix LiveView best practices
- **Negative**: Slightly more complex code (two handlers instead of one)
- **Neutral**: Standard pattern in LiveView community for long-running operations

---

### [2025-10-02] Google Maps Integration for Location Picker

**Context**: FOUND posts require a location for reuniting items with their owners. Users need an intuitive way to select precise locations, including searching for places (e.g., "McDonald's downtown") and using current geolocation. The existing approach (manual lat/lng entry or temporary buttons) was not production-ready and provided poor UX.

**Decision**: Integrate Google Maps JavaScript API with Places API and Geocoding API via a custom LiveView hook (`MapPicker`). The location picker supports: (1) Place autocomplete search, (2) Click-to-select on map, (3) Draggable marker, (4) Current location via browser geolocation, and (5) Reverse geocoding for address display.

**Alternatives Considered**:

- **OpenStreetMap (Leaflet)**: Rejected due to inferior place search quality compared to Google Places API, and team lacks experience with Nominatim/Photon geocoding services.
- **Mapbox**: Rejected due to additional API key management and less familiar API; Google Maps already widely used in mobile apps and has better place database for US markets.
- **Manual lat/lng input**: Rejected because non-technical users cannot determine coordinates, violating "< 15s to post" principle.

**Consequences**:

- **Positive**: Familiar UX (most users know Google Maps), high-quality place search, accurate geocoding, supports mobile geolocation, integrates seamlessly with LiveView via hooks.
- **Negative**: Google Maps API has usage limits (28,000 map loads/month free, then $7/1000 loads); costs ~$200/month at 50k MAU. Vendor lock-in for map tiles and place data.
- **Neutral**: API key must be added to .env and deployed securely; free tier sufficient for MVP and early growth.

---

### [2025-10-09] Adopt Dotenvy for Development Environment Variables

**Context**: Phoenix applications don't automatically load `.env` files. The application was configured with Supabase credentials in `.env`, but `System.get_env("DATABASE_URL")` returned `nil` in development, causing the app to fall back to `config/dev.exs` localhost configuration. This resulted in connection refused errors (`localhost:5432`) since no local PostgreSQL was running. Developers had to manually export environment variables via shell commands (`export $(cat .env | xargs)`), creating friction and inconsistent local development environments.

**Decision**: Integrate Dotenvy (v1.1+) in `config/runtime.exs` to automatically load `.env` files in development and test environments. Dotenvy's `source!/1` function reads `.env` at runtime (before application start) and loads variables into the process environment. Production continues using system-provided environment variables (12-factor app compliance). Database configuration moved entirely to `config/runtime.exs` with conditional logic: if `DATABASE_URL` is set (via .env in dev/test, or system in prod), use it; otherwise fall back to local PostgreSQL defaults.

**Alternatives Considered**:

- **Manual export commands** (`export $(cat .env | xargs)` before `mix phx.server`): Rejected because it's error-prone, easy to forget, and creates inconsistent developer experience across team.
- **dotenv_elixir (legacy package)**: Rejected because it has serious limitations (not available at compile time, incompatible with Mix releases), and the community has moved to Dotenvy as the modern replacement.
- **Shell aliases or wrapper scripts**: Rejected due to additional tooling complexity and platform-specific setup (different for bash, zsh, fish).
- **config/dev.exs conditional only**: Rejected because it violates Phoenix 1.7+ best practices (runtime config should live in `config/runtime.exs`, not environment-specific config files).

**Consequences**:

- **Positive**: Seamless developer experience (`mix phx.server` just works), follows Phoenix 1.7+ and Elixir 1.11+ runtime configuration patterns, compatible with Mix releases, zero-dependency package, supports type-casting for environment variables, 12-factor app compliant (prod uses system env, dev/test uses .env).
- **Negative**: Adds one dependency to project, developers must understand that .env is loaded at runtime (not compile time), .env file must exist or app falls back to localhost config.
- **Neutral**: Dotenvy is the de-facto standard in modern Elixir projects (Jan 2025 community recommendation), team must keep .env.example updated as new variables are added.

---

## Next Steps

1. Implement migrations for all schemas following this architecture
2. Create context modules with public APIs as defined above
3. Build Phoenix controllers and LiveViews aligned with DDD boundaries
4. Configure Oban queues and implement background jobs
5. Set up PostGIS indexes and test geospatial queries
6. Write integration tests covering main user flows
7. Document API contracts in /docs/CONTRACTS.md
8. Document limits and constraints in /docs/LIMITS.md

---

> **Maintained by:** Engineering Team
> **Review cadence:** After each significant architecture change or every 2 sprints
