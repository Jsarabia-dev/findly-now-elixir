# Findly Now — LIMITS.md

> **Version:** 1.5 (MVP - Phase 1, 2, 3 Complete)
> **Last updated:** 2025-09-30
> **Audience:** Engineering, Product, DevOps

---

## Table of Contents
1. [Media Limits](#media-limits)
2. [Rate Limits](#rate-limits)
3. [Performance SLAs](#performance-slas)
4. [Database Constraints](#database-constraints)
5. [Search & Geo Limits](#search--geo-limits)
6. [Background Job Limits](#background-job-limits)
7. [Database Connection Pool](#database-connection-pool)
8. [Storage & Retention](#storage--retention)

---

## Media Limits

### Per-Post Media Constraints

| Constraint                | Limit            | Rationale                                        |
|---------------------------|------------------|--------------------------------------------------|
| **Total media per post**  | 10 files         | Balance UX (comprehensive documentation) vs storage costs |
| **Photos per post**       | 7 max            | Primary use case is photo-first                  |
| **Videos per post**       | 3 max            | Videos are storage/processing-intensive          |
| **Minimum photos**        | 1 photo          | Posts must have at least one photo for visual identification |
| **Minimum media**         | 1 file           | Posts must have visual content                   |

### File Size Limits

| Media Type     | Max Size    | Rationale                                           |
|----------------|-------------|-----------------------------------------------------|
| **Photos**     | 10 MB       | High-quality mobile photos; prevent abuse           |
| **Videos**     | 100 MB      | ~30-60s at 1080p; transcoded to 720p server-side    |

### Supported MIME Types

**Photos:**
- `image/jpeg`
- `image/png`
- `image/heic` (auto-converted to JPEG server-side)

**Videos:**
- `video/mp4`
- `video/quicktime` (transcoded to MP4 server-side)

### Thumbnail Sizes

| Thumbnail Type    | Dimensions | Use Case                          |
|-------------------|------------|-----------------------------------|
| **Large thumb**   | 512x512    | Post detail view, gallery         |
| **Small thumb**   | 128x128    | Search results, list views        |
| **Video poster**  | 512x512    | Video placeholder before playback |

**Notes:**
- Thumbnails are generated server-side (Oban job)
- Aspect ratio preserved; images are scaled to fit within bounds
- EXIF metadata stripped from all photos

---

## Rate Limits

### Authentication Limits

| Action                  | Limit                      | Window  | Scope       |
|-------------------------|----------------------------|---------|-------------|
| **Magic link requests** | 5 requests                 | 1 hour  | Per email   |
| **Magic link requests** | 20 requests                | 1 hour  | Per IP      |
| **Token verification**  | 10 attempts                | 1 hour  | Per token   |

**Enforcement:** Return `429 Too Many Requests` with `Retry-After` header

---

### Post Creation Limits

| Action             | Limit       | Window  | Scope       | Rationale                          |
|--------------------|-------------|---------|-------------|------------------------------------|
| **Create post**    | 10 posts    | 24 hours| Per user    | Prevent spam; reasonable for users |
| **Create post**    | 100 posts   | 24 hours| Per org     | Allow high-volume venues           |

**Enforcement:** Return `429 Too Many Requests`

---

### Contact Owner Limits

| Action                | Limit       | Window  | Scope                      | Rationale                     |
|-----------------------|-------------|---------|----------------------------|-------------------------------|
| **Contact owner**     | 3 emails    | 24 hours| Per sender per recipient   | Prevent harassment            |
| **Contact owner**     | 10 emails   | 24 hours| Per sender (total)         | Prevent mass spam             |

**Enforcement:** Return `429 Too Many Requests`

---

### Search & API Limits

| Action             | Limit       | Window  | Scope       | Rationale                          |
|--------------------|-------------|---------|-------------|------------------------------------|
| **Search queries** | 60 requests | 1 minute| Per user    | Allow rapid browsing; prevent abuse|
| **API requests**   | 1000 req    | 1 hour  | Per user    | General API usage cap              |

**Enforcement:** Return `429 Too Many Requests` with `Retry-After` header

---

## Performance SLAs

### API Response Times (P95)

| Endpoint Type          | Target      | Notes                                      |
|------------------------|-------------|--------------------------------------------|
| **GET single resource**| < 100 ms    | e.g., GET /posts/:id                       |
| **POST/PATCH**         | < 300 ms    | Sync operations (excluding async jobs)     |
| **Search (no geo)**    | < 200 ms    | Text search only                           |
| **Search (with geo)**  | < 500 ms    | PostGIS radius query with GIST index       |

### Background Job Processing (P95)

| Job Type               | Target      | Notes                                      |
|------------------------|-------------|--------------------------------------------|
| **Media.ProcessAsset** | < 30 sec    | Per asset (thumb generation, transcoding)  |
| **Mailers.SendEmail**  | < 3 sec     | SMTP delivery (queued)                     |

### Page Load Times (P95)

| Page Type              | Target      | Network     | Notes                             |
|------------------------|-------------|-------------|-----------------------------------|
| **Home page**          | < 2 sec     | 4G mobile   | First contentful paint            |
| **Post detail**        | < 2 sec     | 4G mobile   | Including hero image              |
| **Search results**     | < 2.5 sec   | 4G mobile   | With map rendering                |

**Monitoring:** Use Phoenix Telemetry + external uptime monitoring (Pingdom, UptimeRobot)

---

## Database Constraints

### Field Length Limits

| Field                  | Type       | Max Length | Validation                          |
|------------------------|------------|------------|-------------------------------------|
| **User.email**         | string     | 255 chars  | Valid email format, unique          |
| **User.display_name**  | string     | 100 chars  | Optional; defaults to email prefix  |
| **Post.title**         | string     | 50 chars   | Required; quick item identifier     |
| **Post.caption**       | string     | 150 chars  | Optional; additional details        |
| **Post.tags**          | array      | 10 tags    | Each tag ≤30 chars, lowercase, hyphenated |
| **Org.name**           | string     | 100 chars  | Required                            |
| **Org.slug**           | string     | 50 chars   | Lowercase, alphanumeric + hyphens, unique |
| **Contact message**    | string     | 1000 chars | User-provided contact message       |

### Enum Values

| Field             | Allowed Values                                  |
|-------------------|-------------------------------------------------|
| **Post.type**     | `LOST`, `FOUND`                                 |
| **Post.status**   | `active`, `resolved`      |
| **User.role**     | `user`, `staff`, `org_admin`                    |
| **OrgInvite.status** | `pending`, `accepted`, `expired`             |
| **Match.status**  | `pending`, `confirmed`, `rejected`, `mutual`    |
| **OutboundEmail.status** | `queued`, `sent`, `failed`               |

---

## Search & Geo Limits

### Search Parameters

| Parameter       | Default     | Max        | Notes                                   |
|-----------------|-------------|------------|-----------------------------------------|
| **limit**       | 20          | 100        | Results per page                        |
| **offset**      | 0           | 10,000     | Pagination offset (use cursor for >10k) |
| **radius**      | 20 km       | 100 km     | Geo search radius                       |

**Note:** Searches beyond 100km not supported in MVP; suggest narrowing location or removing geo filter

### Geo Coordinate Validation

| Field       | Type   | Range            | SRID   |
|-------------|--------|------------------|--------|
| **lat**     | float  | -90.0 to 90.0    | 4326   |
| **lng**     | float  | -180.0 to 180.0  | 4326   |

**Note:** PostGIS uses SRID 4326 (WGS 84 coordinate system)

---

## Background Job Limits

### Queue Concurrency

Default queue concurrency (configurable via `OBAN_QUEUES` environment variable):

| Queue Name      | Concurrency (Default) | Max Retries | Retry Backoff         | Workers      |
|-----------------|----------------------|-------------|-----------------------|--------------|
| `web`           | 10                   | 5           | Exponential (1, 2, 4, 8, 16 min) | Web servers only |
| `media`         | 5                    | 5           | Exponential (1, 2, 4, 8, 16 min) | Worker dynos |
| `matching`      | 3                    | 3           | Exponential (5, 10, 20 min) | Worker dynos |
| `mailers`       | 10                   | 10          | Exponential (1, 2, 4, ..., 512 min) | Worker dynos |
| `default`       | 2                    | 3           | Exponential (1, 2, 4 min) | Worker dynos |

**Note:** Queue concurrency can be adjusted at runtime via the `OBAN_QUEUES` environment variable without code changes. See [docs/DEPLOY.md - Oban Configuration](DEPLOY.md#oban-configuration) for details.

### Job Priority

| Priority | Description                                    |
|----------|------------------------------------------------|
| 0        | Highest (critical emails, match notifications) |
| 1        | High (media processing, contact emails)        |
| 3        | Low (matching, batch operations)               |

### Job Timeouts

| Job Type                                | Queue     | Timeout     | Notes                                      |
|-----------------------------------------|-----------|-------------|--------------------------------------------|
| **ProcessMediaAsset**                   | `media`   | 120 sec     | Video transcoding can be slow              |
| **SendMatchNotification**               | `mailers` | 15 sec      | Email via SMTP                             |
| **SendContactOwnerEmail**               | `mailers` | 15 sec      | Email via SMTP                             |
| **GenerateMatchCandidates**             | `matching`| 60 sec      | AI-powered matching algorithm              |

**Note:** Jobs that exceed timeout are retried according to queue retry policy. Oban uses a default timeout of 60 seconds if not specified per job.

---

## Database Connection Pool

### Connection Pool Sizing

The database connection pool must be sized to accommodate all concurrent consumers:

| Environment    | Pool Size | Calculation                          | Notes                                    |
|----------------|-----------|--------------------------------------|------------------------------------------|
| **Development**| 30        | 22 (Oban workers) + 5 (web) + buffer | Prevents connection exhaustion           |
| **Production** | 30+       | Depends on dyno count and workers    | Scale with infrastructure                |

**Formula**: `pool_size >= (oban_concurrency + web_processes + buffer)`

### Current Configuration

**Oban Total Concurrency**: 22 workers (default)
- media: 5
- matching: 3
- mailers: 10
- pdf: 2
- default: 2

**Pool Size**: 30 connections (configurable via `POOL_SIZE` environment variable)

### Connection Pool Exhaustion

**Symptoms**:
- `Postgrex.Protocol timed out because it was handshaking for longer than 15000ms`
- `ssl recv (idle): closed`
- Timeouts during post creation with multiple media uploads

**Common Causes**:
1. Pool size < Oban concurrency
2. Slow queries holding connections
3. Connection leaks (not properly released)

**Resolution**:
- Increase `POOL_SIZE` environment variable
- Optimize slow queries
- Monitor connection usage: `SELECT count(*) FROM pg_stat_activity`

### Query Optimization

Media validation queries are optimized to use a single query instead of 3 separate queries:
- **Before**: 3 COUNT queries per media asset (photo count, video count, total count)
- **After**: 1 aggregated query using SQL FILTER clause
- **Impact**: 3x reduction in database round-trips during media upload

### Supabase Connection Pooler Compatibility

**Issue**: Supabase uses a connection pooler (Supavisor) that is incompatible with Oban's default Postgres notifier.

**Symptoms**:
- Oban processes fail to start during application initialization
- `Postgrex.Protocol timed out because it was handshaking for longer than 15000ms`
- `ssl recv (idle): closed` errors
- All Oban queues stuck with "time out" messages

**Root Cause**:
- Oban's default notifier (Oban.Notifiers.Postgres) uses PostgreSQL LISTEN/NOTIFY
- LISTEN/NOTIFY requires persistent database connections
- Supabase pooler (both Transaction and Session modes) doesn't support LISTEN/NOTIFY
- This causes all Oban processes to timeout during connection establishment

**Solution**:
Configure Oban to use `Oban.Notifiers.PG` instead of the default Postgres notifier:

```elixir
# config/dev.exs and config/runtime.exs
config :findly_now, Oban,
  repo: FindlyNow.Repo,
  notifier: Oban.Notifiers.PG,
  # ... other config
```

**How PG Notifier Works**:
- Uses Erlang's distributed process groups for inter-process communication
- No database connection required for notifications
- Perfect for single-node applications
- Compatible with all connection poolers (PgBouncer, Supavisor, etc.)

**Trade-offs**:
- Slightly weaker transactional guarantees vs Postgres notifier
- Requires Distributed Erlang cluster for multi-node deployments
- For MVP (single-node), this is the recommended configuration

**Connection Timeouts**:
Additionally, increased connection timeouts are configured for Supabase SSL handshake:
- `connect_timeout: 30_000` (30 seconds)
- `handshake_timeout: 30_000` (30 seconds)

### Supabase Pooler Mode: Session vs Transaction

**IMPORTANT**: When using Supabase pooler, you **must** use **Transaction mode** (port 6543), not Session mode (port 5432).

#### Database URL Configuration

**Correct (Transaction mode - port 6543):**
```bash
DATABASE_URL=postgres://user:pass@aws-1-region.pooler.supabase.com:6543/postgres
```

**Incorrect (Session mode - port 5432):**
```bash
DATABASE_URL=postgres://user:pass@aws-1-region.pooler.supabase.com:5432/postgres
```

#### Why Transaction Mode is Required

| Mode | Port | Backend Connections | Client Connections | Use Case |
|------|------|--------------------|--------------------|----------|
| **Session** | 5432 | 1:1 (each client = 1 backend) | Limited to pooler backend limit (~15-30) | Long-lived sessions, admin tools |
| **Transaction** | 6543 | Shared (many clients share pool) | 200+ concurrent clients | Web apps, background workers, APIs |

**Session Mode Problem**:
```
App pool_size: 30
Supabase Session mode limit: ~15-30 backend connections
Error: "MaxClientsInSessionMode: max clients reached"
```

Each application connection requires a dedicated backend connection. With 22 Oban workers + web traffic, you exceed the pooler's backend connection limit.

**Transaction Mode Solution**:
```
App pool_size: 30
Supabase Transaction mode: Shares backend connections
Result: 200+ concurrent clients supported
```

Connections are shared efficiently. Your 30 connections share a smaller backend pool, allowing much higher concurrency.

#### Symptoms of Using Wrong Mode

If you see this error, you're using Session mode (port 5432):
```
[error] Postgrex.Protocol failed to connect:
  ** (Postgrex.Error) FATAL XX000 (internal_error)
  MaxClientsInSessionMode: max clients reached -
  in Session mode max clients are limited to pool_size
```

**Fix**: Change port from 5432 → 6543 in your DATABASE_URL.

#### Supabase Free Tier Limits

| Resource | Limit | Notes |
|----------|-------|-------|
| Direct connections (non-pooler) | 60 | Requires IPv6 or IPv4 add-on |
| Transaction mode clients | 200+ | Recommended for applications |
| Session mode backend connections | Varies | Limited by pooler configuration |

---

## Storage & Retention

### Data Retention Policies

| Data Type              | Retention          | Notes                                      |
|------------------------|--------------------|-------------------------------------------|
| **Active posts**       | Indefinite         | User can delete manually                  |
| **Resolved posts**     | Indefinite (MVP)   | Future: 90-day archive policy             |
| **Draft posts**        | 7 days             | Auto-deleted if not completed             |
| **Media assets**       | Indefinite         | Deleted when post is deleted              |
| **OutboundEmail logs** | 30 days            | For audit/debugging                       |
| **Expired invites**    | 7 days             | Deleted after expires_at + 7 days         |

### Storage Quotas (MVP)

| Resource               | Quota (per org)    | Notes                                      |
|------------------------|--------------------|-------------------------------------------|
| **Total storage**      | 10 GB (free plan)  | Shared across all org posts               |
| **Total storage**      | 100 GB (pro plan)  | Higher limit for venues                   |
| **Posts per org**      | Unlimited          | Subject to storage quota                  |

**Enforcement:** Return `403 Forbidden` if quota exceeded; prompt to upgrade or delete old posts

---

## API Availability

### Service Level Objectives (SLOs)

| Metric                 | Target      | Measurement Window |
|------------------------|-------------|--------------------|
| **API availability**   | ≥ 99.9%     | 30 days            |
| **Uptime**             | ≥ 99.5%     | 30 days            |
| **Error rate**         | < 0.5%      | 1 hour             |

**Exclusions:** Planned maintenance (announced 48h in advance)

---

## Emergency Throttling

In case of abuse or system overload, the following emergency limits can be activated:

| Action                     | Emergency Limit         | Notes                          |
|----------------------------|-------------------------|--------------------------------|
| **Post creation**          | 1 post per 5 minutes    | Per user                       |
| **Search queries**         | 10 requests per minute  | Per user                       |
| **Enable CAPTCHA**         | All post creations      | reCAPTCHA v3                   |
| **Disable video uploads**  | Photos only             | Reduce processing load         |

**Enforcement:** Communicated via status page and in-app banners

---

## Scaling Triggers

When to scale infrastructure:

| Metric                     | Threshold              | Action                         |
|----------------------------|------------------------|--------------------------------|
| **Web dyno CPU**           | > 70% for 5 min        | Add web dyno                   |
| **Worker queue depth**     | > 100 jobs pending     | Add worker dyno                |
| **Database connections**   | > 80% pool utilization | Increase pool size or add read replicas |
| **Storage usage**          | > 80% quota            | Notify org admin; offer upgrade|

---

## MVP Simplifications

The following limits are intentionally simple for MVP and may be enhanced post-launch:

1. **No tiered rate limits**: All users have same limits (future: higher limits for Pro orgs)
2. **No burst allowance**: Rate limits are hard caps (future: token bucket algorithm)
3. **No geographic sharding**: Single-region deployment (future: multi-region for latency)
4. **No video streaming**: Videos served via direct download (future: HLS streaming)

---

> **Maintained by:** Engineering + DevOps
> **Review cadence:** After incidents, quarterly capacity planning, or when limits are frequently hit