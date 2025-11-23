# Findly Now - Production Deployment Checklist

> **Version:** 1.5 (Production-Ready)
> **Last updated:** 2025-09-30
> **Status:** ✅ All development phases complete

---

## Pre-Deployment Checklist

### 1. External Services Setup

#### Supabase Configuration
- [ ] Create Supabase project at [supabase.com](https://supabase.com)
- [ ] Enable PostGIS extension: `CREATE EXTENSION IF NOT EXISTS postgis;`
- [ ] Create storage bucket: `findly-media` (public)
- [ ] Configure Row Level Security (RLS) policies (see docs/DEPLOY.md)
- [ ] Copy credentials:
  - `SUPABASE_URL`
  - `SUPABASE_ANON_KEY`
  - `SUPABASE_SERVICE_KEY`

#### OpenAI API
- [ ] Sign up at [platform.openai.com](https://platform.openai.com)
- [ ] Create API key with GPT-4 Vision access
- [ ] Copy `OPENAI_API_KEY`
- [ ] Set up billing limits to control costs (~$0.03/post)

#### SMTP Provider (Email Delivery)
- [ ] Choose provider: SendGrid, Postmark, or Mailgun
- [ ] Create account and verify domain
- [ ] Copy SMTP credentials:
  - `SMTP_HOST`
  - `SMTP_PORT` (usually 587)
  - `SMTP_USERNAME`
  - `SMTP_PASSWORD`
  - `SMTP_FROM_EMAIL`

### 2. Generate Secrets

```bash
# Generate SECRET_KEY_BASE (64-byte hex)
mix phx.gen.secret

# Generate GUARDIAN_SECRET_KEY (64-byte hex)
mix phx.gen.secret
```

- [ ] Copy both secrets to secure password manager
- [ ] **NEVER** commit secrets to git

### 3. Local Testing

```bash
# Start PostgreSQL with Docker
docker-compose up postgres

# OR use Supabase DATABASE_URL directly
export DATABASE_URL="postgres://postgres.[PROJECT-REF]:[PASSWORD]@aws-0-[REGION].pooler.supabase.com:6543/postgres"

# Set required environment variables
export SECRET_KEY_BASE="your-secret-key-base"
export GUARDIAN_SECRET_KEY="your-guardian-secret-key"
export SUPABASE_URL="https://your-project.supabase.co"
export SUPABASE_ANON_KEY="your-anon-key"
export SUPABASE_SERVICE_KEY="your-service-key"

# Run migrations
mix ecto.migrate

# Run tests
mix test

# Start server
mix phx.server
```

- [ ] All tests passing (275 tests)
- [ ] Application starts without errors
- [ ] Health check responds: `curl http://localhost:4000/health`

---

## Deployment Options

Choose your deployment platform:

### Option A: Gigalixir (Recommended for Elixir Apps)

#### Initial Setup
```bash
# Install Gigalixir CLI
pip install gigalixir

# Login
gigalixir login

# Create app
gigalixir create -n findly-now-prod

# Add PostgreSQL
gigalixir pg:create --free  # or --size=0.6 for production

# Enable PostGIS
gigalixir pg:psql -a findly-now-prod
# In psql: CREATE EXTENSION IF NOT EXISTS postgis;
```

#### Configure Environment Variables
```bash
# Required secrets
gigalixir config:set SECRET_KEY_BASE="your-secret-key-base"
gigalixir config:set GUARDIAN_SECRET_KEY="your-guardian-secret-key"

# Phoenix configuration
gigalixir config:set PHX_HOST="findly-now-prod.gigalixirapp.com"
gigalixir config:set PORT="8080"
gigalixir config:set POOL_SIZE="10"

# Supabase configuration
gigalixir config:set SUPABASE_URL="https://your-project.supabase.co"
gigalixir config:set SUPABASE_ANON_KEY="your-anon-key"
gigalixir config:set SUPABASE_SERVICE_KEY="your-service-key"
gigalixir config:set SUPABASE_STORAGE_BUCKET="findly-media"

# External APIs
gigalixir config:set OPENAI_API_KEY="sk-proj-your-key"

# SMTP configuration
gigalixir config:set SMTP_HOST="smtp.sendgrid.net"
gigalixir config:set SMTP_PORT="587"
gigalixir config:set SMTP_USERNAME="apikey"
gigalixir config:set SMTP_PASSWORD="SG.your-key"
gigalixir config:set SMTP_FROM_EMAIL="noreply@findlynow.com"

# Oban configuration (web server only processes web queue)
gigalixir config:set OBAN_QUEUES="web:10"

# Feature flags
gigalixir config:set ENABLE_VIDEO_TRANSCODE="false"  # Phase 1.3 deferred
gigalixir config:set ENABLE_PDF_GENERATION="false"   # Phase 1.3 deferred
gigalixir config:set ENABLE_LIVE_DASHBOARD="true"

# Logging
gigalixir config:set LOG_LEVEL="info"
```

#### Deploy
```bash
# Add Gigalixir remote
git remote add gigalixir https://git.gigalixir.com/findly-now-prod.git

# Deploy
git push gigalixir main

# Run migrations
gigalixir run mix ecto.migrate

# Check status
gigalixir ps

# View logs
gigalixir logs -f
```

#### Scale (Optional - Separate Workers)
```bash
# Create worker app
gigalixir create -n findly-now-prod-worker

# Set same DATABASE_URL as web app
gigalixir config:set DATABASE_URL="postgres://..." --app=findly-now-prod-worker

# Copy all config from web app, except:
gigalixir config:set OBAN_QUEUES="media:5,matching:3,mailers:10,default:2" --app=findly-now-prod-worker

# Deploy worker
git remote add gigalixir-worker https://git.gigalixir.com/findly-now-prod-worker.git
git push gigalixir-worker main
```

- [ ] Web app deployed successfully
- [ ] Worker app deployed (if using separate workers)
- [ ] Health check responds: `curl https://findly-now-prod.gigalixirapp.com/health`

---

### Option B: Docker + Kubernetes

#### Build and Push Docker Image
```bash
# Build image with BuildKit
DOCKER_BUILDKIT=1 docker build -t your-registry/findly-now:latest .

# Push to container registry (Docker Hub, GCR, ECR)
docker push your-registry/findly-now:latest
```

#### Create Kubernetes Secrets
```yaml
# secrets.yaml
apiVersion: v1
kind: Secret
metadata:
  name: findly-secrets
type: Opaque
stringData:
  database-url: "postgres://..."
  secret-key-base: "your-secret-key-base"
  guardian-secret-key: "your-guardian-secret-key"
  supabase-url: "https://your-project.supabase.co"
  supabase-anon-key: "your-anon-key"
  supabase-service-key: "your-service-key"
  openai-api-key: "sk-proj-your-key"
  smtp-host: "smtp.sendgrid.net"
  smtp-username: "apikey"
  smtp-password: "SG.your-key"
```

```bash
kubectl apply -f secrets.yaml
```

#### Deploy Application
Use the Kubernetes manifests from `docs/DEPLOY.md` (section "Kubernetes Deployment").

```bash
# Apply deployments (web + worker)
kubectl apply -f k8s/deployment-web.yaml
kubectl apply -f k8s/deployment-worker.yaml

# Apply service
kubectl apply -f k8s/service.yaml

# Apply ingress (optional)
kubectl apply -f k8s/ingress.yaml

# Check status
kubectl get pods
kubectl logs -f deployment/findly-now-web
```

- [ ] Web pods running
- [ ] Worker pods running
- [ ] Service accessible
- [ ] Health checks passing

---

### Option C: Docker Compose (Development/Staging)

```bash
# Create .env file with all environment variables
cp .env.example .env
# Edit .env with your credentials

# Start full stack
docker-compose --profile full up -d

# View logs
docker-compose logs -f phoenix
docker-compose logs -f worker

# Run migrations
docker-compose exec phoenix mix ecto.migrate

# Scale workers
docker-compose --profile full up -d --scale worker=3
```

- [ ] All services running (postgres, phoenix, worker, pgAdmin, mailhog)
- [ ] Migrations applied
- [ ] Health check responds: `curl http://localhost:4000/health`

---

## Post-Deployment Verification

### 1. Health Checks
```bash
# Basic health
curl https://your-app.com/health
# Expected: {"status":"healthy","timestamp":"...","version":"0.1.0"}

# Readiness (DB connectivity)
curl https://your-app.com/health/ready
# Expected: {"status":"ready","checks":{"database":"ok",...}}

# Liveness (VM metrics)
curl https://your-app.com/health/live
# Expected: {"status":"alive","vm":{"memory_mb":150,...}}
```

- [ ] All health endpoints responding correctly

### 2. API Functionality Test
```bash
# Test magic link request
curl -X POST https://your-app.com/api/v1/auth/magic-link \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com"}'

# Expected: 200 OK with "Magic link sent" message
```

- [ ] Magic link email received (check Mailhog or SMTP provider)

### 3. Database Verification
```bash
# Check tables exist
gigalixir ps:remote_console
# or: kubectl exec -it deployment/findly-now-web -- bin/findly_now remote

# In IEx console:
FindlyNow.Repo.query!("SELECT COUNT(*) FROM users")
FindlyNow.Repo.query!("SELECT PostGIS_Version()")
```

- [ ] All tables created
- [ ] PostGIS extension active

### 4. Background Jobs
```bash
# Check Oban queues
gigalixir run mix run -e "IO.inspect(Oban.check_queue(queue: :media))"

# Expected: %{available: X, executing: 0, scheduled: 0, ...}
```

- [ ] Oban queues configured correctly

---

## Monitoring Setup

### 1. Enable LiveDashboard (Optional)
```bash
gigalixir config:set ENABLE_LIVE_DASHBOARD="true"
```

Access at: `https://your-app.com/dashboard` (requires authentication)

- [ ] LiveDashboard accessible
- [ ] Metrics displaying correctly

### 2. External Monitoring (Recommended)

#### Option: Prometheus + Grafana
```bash
# Add dependency to mix.exs
{:telemetry_metrics_prometheus, "~> 1.1"}

# Add to lib/findly_now_web/telemetry.ex children
{TelemetryMetricsPrometheus, metrics: metrics(), port: 9568}
```

#### Option: Datadog
```bash
# Install Datadog agent on Kubernetes/servers
# Configure APM tracing
```

#### Option: AppSignal
```bash
# Add to mix.exs
{:appsignal, "~> 2.0"}
{:appsignal_phoenix, "~> 2.0"}

# Configure with APPSIGNAL_PUSH_API_KEY
```

- [ ] Monitoring service configured
- [ ] Metrics flowing to dashboard

### 3. Alerting
Set up alerts for:
- [ ] High error rate (>1% 5xx errors)
- [ ] Slow responses (P95 >500ms)
- [ ] High queue depth (>100 pending jobs)
- [ ] Database connection pool saturation (>80%)
- [ ] Memory usage (>80% of limit)

---

## Security Checklist

- [ ] `SECRET_KEY_BASE` is 64+ characters and securely stored
- [ ] `GUARDIAN_SECRET_KEY` is 64+ characters and securely stored
- [ ] Supabase service role key never exposed to client
- [ ] SMTP credentials stored securely (not in git)
- [ ] Database uses SSL connections (`ssl: true` in config)
- [ ] All environment variables set via platform config (not hardcoded)
- [ ] EXIF stripping enabled when Phase 1.3 implemented
- [ ] Rate limits enforced (see docs/LIMITS.md)
- [ ] CORS configured to allow only trusted domains
- [ ] Force SSL enabled in production (`force_ssl: true`)

---

## Performance Tuning

### Database Connection Pool
Monitor connection pool usage:
```bash
# If pool saturation >80%, increase:
gigalixir config:set POOL_SIZE="20"
```

### Oban Queue Tuning
Adjust concurrency based on load:
```bash
# Web servers
gigalixir config:set OBAN_QUEUES="web:20"

# Workers (increase media queue for heavy processing)
gigalixir config:set OBAN_QUEUES="media:10,matching:5,mailers:15,default:3"
```

### Horizontal Scaling
```bash
# Gigalixir
gigalixir ps:scale --replicas=3

# Kubernetes
kubectl scale deployment findly-now-web --replicas=5
kubectl scale deployment findly-now-worker --replicas=3
```

---

## Troubleshooting

### Issue: Application won't start
**Check:**
1. All required environment variables set
2. Database connection string correct
3. PostGIS extension enabled
4. Run `gigalixir logs -f` to see startup errors

### Issue: Tests failing locally
**Check:**
1. Docker daemon running
2. PostgreSQL accessible
3. Run `docker-compose up postgres`
4. Verify DATABASE_URL

### Issue: Background jobs not processing
**Check:**
1. Worker dyno running (if separate workers)
2. `OBAN_QUEUES` configured correctly
3. Database connectivity
4. Check Oban logs: `gigalixir logs -f | grep Oban`

### Issue: Emails not sending
**Check:**
1. SMTP credentials correct
2. SMTP provider dashboard for errors
3. Check outbound_emails table in database
4. Verify mailers queue processing

### Issue: Slow performance
**Check:**
1. Database queries (enable query logging)
2. Connection pool saturation
3. Oban queue depth
4. VM memory usage
5. Consider adding indexes

---

## Rollback Plan

### Gigalixir
```bash
# List releases
gigalixir releases

# Rollback to previous release
gigalixir releases:rollback
```

### Kubernetes
```bash
# Rollback deployment
kubectl rollout undo deployment/findly-now-web

# Check rollout status
kubectl rollout status deployment/findly-now-web
```

---

## Success Criteria

- [x] All 275 tests passing
- [x] Application compiles without errors
- [x] Documentation complete and up-to-date
- [ ] External services configured (Supabase, OpenAI, SMTP)
- [ ] Environment variables set on deployment platform
- [ ] Application deployed successfully
- [ ] Health checks passing
- [ ] Magic link authentication working
- [ ] Database migrations applied
- [ ] Background jobs processing
- [ ] Monitoring configured
- [ ] Alerts set up

---

## Next Steps After Deployment

1. **Phase 1.3 Implementation** (when ready):
   - Implement EXIF stripping with ExifTool
   - Add thumbnail generation with ImageMagick
   - Enable video transcoding with ffmpeg
   - Update feature flags: `ENABLE_VIDEO_TRANSCODE=true`, `ENABLE_PDF_GENERATION=true`

2. **User Acceptance Testing**:
   - Create test accounts
   - Post LOST/FOUND items
   - Test search functionality
   - Verify match generation
   - Test email notifications

3. **Performance Optimization**:
   - Monitor query performance
   - Add database indexes as needed
   - Tune Oban queue concurrency
   - Adjust connection pool sizes

4. **Feature Enhancements**:
   - Mobile app development
   - Advanced search filters
   - Payment integration (premium features)
   - Social media sharing

---

## Support and Resources

- **Documentation**: `/docs` directory
- **API Contracts**: `/docs/CONTRACTS.md`
- **Architecture**: `/docs/ARCHITECTURE.md`
- **Deployment Guide**: `/docs/DEPLOY.md`
- **Rate Limits**: `/docs/LIMITS.md`

**Maintained by:** Engineering Team
**Review cadence:** After each deployment, monthly performance review