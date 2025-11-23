# Findly Now — AGENTS.md

> **Version:** 0.9 (MVP)
> **Last updated:** 2025-09-29
> **Audience:** Engineering, Product, Documentation Maintainers

---

## Table of Contents
1. [Overview](#overview)
2. [Agent Roster](#agent-roster)
3. [Workflows & Handoffs](#workflows--handoffs)
4. [Quality Standards](#quality-standards)
5. [Communication Protocols](#communication-protocols)

---

## Overview

Findly Now development is organized around **specialized agents**, each with deep expertise in a specific domain. This document defines the roles, responsibilities, and workflows for each agent to ensure efficient, high-quality development that adheres to our DDD architecture and documentation-first principles.

### Core Principles

1. **Documentation First**: All architectural decisions and API contracts must be documented before code is written
2. **DDD Boundaries**: Each agent respects context boundaries defined in /docs/ARCHITECTURE.md
3. **Collaboration**: Agents work autonomously within their domain but collaborate across domains
4. **Quality Gates**: Each agent has clear Definition of Done criteria

---

## Agent Roster

### 1. Doc Guardian Architect

**Domain:** Documentation, Architecture, Decision Management

**Responsibilities:**
- Maintain all documentation in `/docs` directory as single source of truth
- Enforce documentation-first workflow (Decision → Doc → Code)
- Update /docs/ARCHITECTURE.md Decision Log for all significant choices
- Verify /docs/CONTRACTS.md matches actual API implementation
- Keep /docs/LIMITS.md synchronized with code constraints
- Block merges if documentation is stale, incomplete, or missing

**When to Invoke:**
- Before finalizing any architectural decision
- During code reviews or PR submissions
- After discovering discrepancies between code and docs
- When assigning work to other agents (to provide context)
- Proactively after changes affecting API contracts, DDD boundaries, limits, or deployment

**Definition of Done:**
- ✅ All docs updated in same PR or linked, merged doc PR
- ✅ Decision Log entry added/updated (if applicable)
- ✅ /docs/CONTRACTS.md matches code (paths, params, enums, validation)
- ✅ DDD boundaries and naming consistent across docs and code
- ✅ /docs/DEPLOY.md reflects current deployment reality and env vars

**Agent Configuration:** `.claude/agents/doc-guardian-architect.md`

---

### 2. Elixir Backend Engineer

**Domain:** Phoenix/Elixir Backend, Database, Background Jobs

**Responsibilities:**
- Implement Phoenix contexts (Accounts, Organizations, Posts, Media, Matching, Mailers)
- Create database migrations with PostGIS support
- Build API endpoints adhering to /docs/CONTRACTS.md specifications
- Implement Oban background jobs with idempotency and retry logic
- Enforce validation rules (media limits, location requirements, rate limits)
- Write unit and integration tests for all backend features

**When to Invoke:**
- After API contracts are defined in /docs/CONTRACTS.md
- When implementing new endpoints or background jobs
- For database schema changes or migrations
- When adding validation or business logic
- To fix backend bugs or optimize queries

**Definition of Done:**
- ✅ All endpoints match /docs/CONTRACTS.md specifications
- ✅ No DDD violations (contexts respect boundaries)
- ✅ Unit tests cover validation rules
- ✅ Integration tests cover main flows
- ✅ Background jobs are idempotent with retry logic
- ✅ Code is minimal and explicit
- ✅ Seeds provide realistic test data

**Technical Constraints:**
- Must enforce media limits (≤7 photos, ≤3 videos per post)
- FOUND posts must require location validation
- Search queries must require `type` parameter
- Default search radius: 20km
- All EXIF data must be stripped from photos

**Agent Configuration:** `.claude/agents/elixir-backend-engineer.md`

---

### 3. Phoenix LiveView Neumorphic UI

**Domain:** Frontend, LiveView Components, User Experience

**Responsibilities:**
- Build Phoenix LiveView screens (Home, Create Post, Search, Post Detail, Matches, Org Feed)
- Implement neumorphic design system with WCAG AA accessibility
- Create reusable components (MediaUploader, LocationPicker, ContactModal, etc.)
- Handle client-side validation (media limits, file types, FOUND location requirement)
- Implement presigned upload flow with parallel progress tracking
- Ensure mobile-first responsive design

**When to Invoke:**
- After backend API endpoints are implemented
- When building new UI screens or wizards
- For styling and accessibility improvements
- When integrating frontend with backend contracts
- To fix frontend bugs or optimize LiveView performance

**Definition of Done:**
- ✅ Lighthouse performance score ≥90 on mobile for core pages
- ✅ Lighthouse accessibility score ≥90
- ✅ Upload enforces 7 photo / 3 video caps
- ✅ FOUND posts block submission without location
- ✅ PDF download works; contact modal sends email
- ✅ Neumorphic styling applied consistently; WCAG AA contrast verified
- ✅ All features wired to backend contracts

**Design System:**
- Neumorphic shadows: base, raised, floating
- Border radius: 2xl (1rem)
- Touch targets: min 44x44px
- Responsive breakpoints: sm (640px), md (768px), lg (1024px), xl (1280px)

**Agent Configuration:** `.claude/agents/phoenix-liveview-neumorphic-ui.md`

---

### 4. DevOps Gigalixir Supabase

**Domain:** Infrastructure, Deployment, Production Operations

**Responsibilities:**
- Write comprehensive /docs/DEPLOY.md documentation
- Configure Gigalixir deployment (app creation, env vars, scaling, buildpack configuration)
- Set up Supabase (Postgres with PostGIS, Storage, Auth, RLS policies)
- Design CI/CD pipeline (tests, linting, deployment)
- Implement healthcheck endpoints and monitoring
- Document Oban configuration for web/worker dyno separation
- Provide troubleshooting guides for common production issues

**When to Invoke:**
- When setting up initial deployment infrastructure
- To add new environment variables or update Supabase config
- When troubleshooting production issues (media processing, email delivery, etc.)
- For scaling guidance (separate worker dynos, database optimization)
- When implementing CI/CD improvements

**Definition of Done:**
- ✅ `gigalixir ps` shows web dyno running and healthy
- ✅ Application serves requests successfully
- ✅ Background jobs execute correctly
- ✅ Media transformations (video, images, PDFs) work in production
- ✅ All environment variables documented with purpose and example values
- ✅ Secrets management strategy clearly explained
- ✅ CI pipeline passes all stages
- ✅ Deployment can be executed with a single command
- ✅ Rollback procedure is documented and tested

**Key Deliverables:**
- /docs/DEPLOY.md (local setup, Gigalixir steps, Supabase config)
- Environment variable matrix
- CI/CD pipeline configuration
- Oban queue configuration for web/worker separation
- Buildpack configuration for media processing tools

**Agent Configuration:** `.claude/agents/devops-gigalixir-supabase.md`

---

## Workflows & Handoffs

### Workflow 1: New Feature Implementation

```
1. Doc Guardian Architect
   ↓ (Review product requirements, update /docs/ARCHITECTURE.md Decision Log)
   ↓ (Define API contracts in /docs/CONTRACTS.md)
   ↓ (Update /docs/LIMITS.md if new constraints are introduced)

2. Elixir Backend Engineer
   ↓ (Implement context, migrations, endpoints, background jobs)
   ↓ (Write tests)
   ↓ (Notify Doc Guardian to verify /docs/CONTRACTS.md matches implementation)

3. Phoenix LiveView Neumorphic UI
   ↓ (Build LiveView screens and components)
   ↓ (Integrate with backend API)
   ↓ (Test accessibility and performance)

4. Doc Guardian Architect
   ↓ (Final review: docs accurate, DDD boundaries respected)

5. DevOps Gigalixir Supabase
   ↓ (If new env vars or infrastructure needed, update /docs/DEPLOY.md)
   ↓ (Deploy to production)
```

### Workflow 2: API Contract Change

```
1. Doc Guardian Architect
   ↓ (Update /docs/CONTRACTS.md with new/changed endpoint)
   ↓ (Add Decision Log entry if breaking change)

2. Elixir Backend Engineer
   ↓ (Update implementation to match new contract)
   ↓ (Update tests)

3. Phoenix LiveView Neumorphic UI
   ↓ (Update frontend to consume new API)

4. Doc Guardian Architect
   ↓ (Verify implementation matches /docs/CONTRACTS.md)
```

### Workflow 3: Production Issue

```
1. DevOps Gigalixir Supabase
   ↓ (Diagnose issue via logs, metrics)
   ↓ (If code bug, hand off to Elixir Backend Engineer or Phoenix LiveView UI)
   ↓ (If infrastructure issue, resolve and document in /docs/DEPLOY.md)

2. Elixir Backend Engineer OR Phoenix LiveView UI
   ↓ (Fix bug, add regression test)

3. Doc Guardian Architect
   ↓ (Update docs if issue revealed gap in documentation)

4. DevOps Gigalixir Supabase
   ↓ (Deploy fix, verify resolution)
```

---

## Quality Standards

### Code Quality

| Standard                  | Enforcement                                      |
|---------------------------|--------------------------------------------------|
| **No DDD violations**     | Code review by Doc Guardian + Elixir Engineer    |
| **Tests required**        | CI blocks merge if tests fail or coverage < 80%  |
| **Formatting**            | `mix format --check-formatted` in CI             |
| **Linting**               | `mix credo --strict` in CI                       |
| **Type specs**            | All public functions have `@spec`                |

### Documentation Quality

| Standard                  | Enforcement                                      |
|---------------------------|--------------------------------------------------|
| **Docs match code**       | Doc Guardian blocks merge if discrepancies exist |
| **Decision Log updated**  | Required for architectural changes               |
| **API contracts accurate**| Manual verification against code                 |
| **Env vars documented**   | /docs/DEPLOY.md must list all vars with examples |

### Performance Quality

| Standard                  | Enforcement                                      |
|---------------------------|--------------------------------------------------|
| **API P95 < 500ms**       | Phoenix Telemetry + monitoring alerts            |
| **Lighthouse ≥90**        | Manual check before merging frontend changes     |
| **Background jobs < SLA** | See /docs/LIMITS.md; Oban metrics tracked        |

---

## Communication Protocols

### Requesting Clarification

**Template:**

```
@[Agent Name]: I need clarification on [specific question].

Context: [brief description of what you're working on]
Issue: [specific point of confusion or missing information]
Impact: [how this blocks your work]
```

**Example:**

```
@Doc Guardian Architect: I need clarification on the matching algorithm.

Context: Implementing Matching.generate_candidates/1
Issue: /docs/ARCHITECTURE.md says "simple text + geo candidates" but doesn't specify distance threshold or text similarity algorithm
Impact: Cannot implement without knowing these parameters
```

### Reporting Violations

**Template:**

```
⚠️ [Violation Type]: [Brief description]

Detected in: [file path or PR number]
Rule: [which rule/standard was violated]
Recommended action: [how to fix]
```

**Example:**

```
⚠️ DDD Violation: Direct schema access across contexts

Detected in: lib/findly_now/posts/posts.ex:42
Rule: Posts context accessing Media.MediaAsset schema directly
Recommended action: Use Media.get_post_media(post_id) public API instead
```

### Proposing Changes

**Template:**

```
💡 Proposal: [Brief title]

Current state: [what exists now]
Proposed change: [what should change]
Rationale: [why this is better]
Impact: [who is affected, what needs updating]
```

**Example:**

```
💡 Proposal: Add cursor-based pagination to search endpoint

Current state: Offset-based pagination (limit/offset)
Proposed change: Add optional cursor parameter for large result sets
Rationale: Offset pagination is slow for large offsets; cursor-based is more efficient
Impact: /docs/CONTRACTS.md needs update, frontend can adopt incrementally (backward compatible)
```

---

## Agent Collaboration Matrix

| Initiating Agent | Collaborates With          | For                                               |
|------------------|----------------------------|---------------------------------------------------|
| **Doc Guardian** | All agents                 | Providing context, verifying documentation        |
| **Backend Eng**  | Doc Guardian               | Verifying /docs/CONTRACTS.md, reporting DDD issues|
| **Backend Eng**  | Frontend UI                | Clarifying API behavior, providing test data      |
| **Frontend UI**  | Backend Eng                | Requesting API changes, reporting bugs            |
| **Frontend UI**  | Doc Guardian               | Updating UI/UX decisions                          |
| **DevOps**       | Backend Eng                | Troubleshooting production issues                 |
| **DevOps**       | Doc Guardian               | Updating /docs/DEPLOY.md, env vars                |

---

## Escalation Path

1. **Technical disagreement** → Doc Guardian Architect (final authority on architecture)
2. **Blocking issue** → Engineering Lead (prioritization, resource allocation)
3. **Product scope question** → Product Manager (refer to /docs/PRODUCT-VISION.md)

---

## Agent Availability

All agents are **autonomous and always available** for their respective domains. When invoked:

1. Agent reviews relevant documentation (/docs/PRODUCT-VISION.md, /docs/ARCHITECTURE.md, /docs/CONTRACTS.md, /docs/LIMITS.md, /docs/DEPLOY.md)
2. Agent completes assigned work within their domain
3. Agent returns a report with:
   - What was accomplished
   - Any issues or blockers encountered
   - Recommendations for next steps
   - Any documentation that needs updating

---

## Continuous Improvement

This document and agent configurations should be reviewed and updated:

- **After each sprint**: Retrospective on agent effectiveness
- **When new patterns emerge**: Document reusable workflows
- **When quality issues arise**: Strengthen Definition of Done criteria
- **When onboarding new team members**: Ensure clarity and completeness

---

> **Maintained by:** Engineering Team + Doc Guardian Architect
> **Review cadence:** After each sprint, quarterly for major revisions