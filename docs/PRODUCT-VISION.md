# Findly Now — PRODUCT‑VISION.md

> **Version:** 0.9 (MVP scope)
> **Audience:** Product, Engineering, Design, GTM
> **Model:** One‑repo Phoenix (Elixir) monolith + Supabase
> **Last updated:** 2025-09-29

---

## 1) Purpose & One‑liner

**Findly Now** helps people and organizations reunite **lost** items with their owners in **minutes**, using a **photo‑first** flow and **email‑only** contact for MVP.

---

## 2) Problem Statement

- Individuals lose items daily (phones, backpacks, IDs) and lack a fast, private, structured way to report and recover them.
- Businesses (cafés, gyms, libraries, venues) accumulate found items without an efficient public listing, triage, or privacy‑safe communication channel.
- Existing solutions are fragmented (social posts, paper logs, front‑desk binders) and hard to search; they leak PII or depend on manual moderation.

---

## 3) Vision & Principles

**Vision:** Become the default, privacy‑first lost‑and‑found network for people and SMBs—globally.

**Product principles**

1. **Photo‑first**: images/videos drive creation and discovery.
2. **Respect time**: report within **< 15s**.
3. **Privacy by design**: no public emails/phones; location separate from EXIF; minimal data.
4. **B2C + B2B from day one**: work great for individuals; unlock org feeds for venues.
5. **DDD to scale later**: clear domain boundaries now, microservices later if needed.

---

## 4) Target Users & Personas

- **People (B2C)**: anyone who lost/found an item and wants a fast, low‑friction flow.
- **Staff (B2B)**: front‑desk/ops staff managing found items; need an org‑branded feed and simple email contact.
- **Org Admin (B2B)**: configures org presence, invites staff, oversees volume.

**Primary JTBD**

- *When I lose/find an item, I want to quickly post with a photo and (if found) a location so that I can recover/return it without sharing my personal contact publicly.*

---

## 5) MVP Scope (what ships)

- **Auth**: magic‑link via email (Supabase). No passwords/social.
- **Posts**: `LOST` or `FOUND` with **media (up to 10: max 7 photos + 3 videos)**; **FOUND requires location**, **LOST optional**.
- **Search & Map**: query by text, filter by `type` (required), near/radius (default **20km**), time.
- **Matching (MVP)**: simple text + geo candidates; user can confirm/reject.
- **Email‑only communication**:
  - Match confirm → **email only the FOUND owner** with **Reply‑To = confirmer**.
  - **Contact owner** button on any post you don't own → simple pre‑filled message → email to owner (Reply‑To sender).
- **Organizations (B2B)**: create org, invite by email (magic link), view org feed.

**Non‑goals (MVP)**

- No phone/SMS/WhatsApp, no in‑app chat.
- No public user profiles; no marketplace; no payments.
- No Kafka/event bus; no advanced visual embeddings.

---

## 6) Success Metrics (MVP)

**Activation & speed**

- TTFP (time‑to‑first‑post) median **< 2 min** from homepage.
- Post creation (media upload → submit) median **< 30s**.
- **Engagement**
- ≥ **60%** of posts created with location (LOST optional, FOUND 100%).
- ≥ **30%** of posts receive at least one contact or match candidate within 24h.

**Conversion**

- ≥ **10%** of posts reach mutual contact or resolution in first 7 days.

**B2B adoption**

- 10 pilot orgs with ≥ 5 posts each in 30 days; NPS ≥ 40 for staff.

---

## 7) User Journeys (happy paths)

1) **Create LOST**
   Upload 1–10 media → optional GPS or manual pin → submit → post is immediately active → user shares QR PDF.
2) **Create FOUND**
   Upload media → **required location** → submit → listed in org feed + public search.
3) **Discover & contact**
   Search with `type=FOUND|LOST` + radius → open detail → **Contact owner** → prefilled message → email sent (Reply‑To sender).
4) **Match confirm**
   User confirms candidate → system emails **FOUND owner** (Reply‑To confirmer) → they coordinate via email.

---

## 8) Product Requirements (functional)

- **Media**: 1–10 assets per post; **minimum 1 photo required, max 7 photos + 3 videos**. Photos: JPEG/PNG (HEIC auto‑convert); Videos: MP4 (transcode if needed).
  Thumbnails: 512/128; video poster 512.
- **Presigned uploads**: client uploads directly to Storage; backend stores `storage_path`.
- **Location**: Geo Point (SRID 4326); **FOUND required**, **LOST optional**; default search radius **20km**.
- **Search**: requires `type`; supports `q`, `near`, `radius`, `since`, `org_id`.
- **Contact**: `POST /posts/:id/contact` with message (1–1000 chars); email to owner; rate‑limited.
- **Rate limits**: 10 posts/day/user; 3 contact emails/day/recipient/sender; throttle magic‑links per IP/email.

---

## 9) Product Requirements (non‑functional)

- **Performance**: P95 page load < 2s on 4G for core screens; media upload parallelized.
- **Reliability**: P99 API availability ≥ 99.9%. Background jobs retry with backoff; DLQ log (file/logs only in MVP).
- **Privacy & Safety**: EXIF stripped; emails never shown in UI; abuse word‑filter; optional CAPTCHA on spikes.
- **Accessibility**: WCAG AA for forms, contrast, labels; keyboard navigable.

---

## 10) System Overview (MVP architecture)

- **App**: Phoenix (Elixir) monolith with LiveView UI + JSON API.
- **Storage & Auth**: Supabase (Postgres/PostGIS, Storage, Magic‑link Auth).
- **Queues**: Oban for media processing, matching, mail.
- **DDD Contexts**: `Accounts`, `Organizations`, `Posts`, `Media`, `Matching`, `Mailers` (Notifications later).

**Key async workers**

- `Media.ProcessAsset` (thumbs, transcode)
- `Mailers.SendMatchToFound`, `Mailers.ContactOwner`

---

## 11) Domain Model (high level)

- **User**: id, email, display_name, role, org_id?
- **Organization**: id, name, slug, logo?, plan
- **OrgInvite**: id, org_id, email, role, status, token, expires_at
- **Post**: id, type (LOST|FOUND), status (active|resolved), title (required, max 50 chars), caption?, tags[], location?, user_id, org_id?
- **MediaAsset**: id, post_id, kind (photo|video), storage_path, public_url, thumbs/poster, order_index, metadata
- **Match**: id, post_id, candidate_post_id, score, status, reasons[], confirmed_by?, both_confirmed_at?
- **OutboundEmail**: id, to, reply_to?, template, status, sent_at?, metadata

---

## 12) Roadmap

**MVP (0–6 weeks)**

- Magic‑link auth, posts CRUD, media upload (presign), search/map, contact owner, match confirm email to FOUND owner, org feed.

**v1.1 (6–10 weeks)**

- Bulk org invites, basic analytics for orgs, simple abuse dashboard, CSV export of posts.

**v1.2 (10–14 weeks)**

- Image similarity (pHash, optional pgvector text embeddings), masked email relay option, kiosk display mode.

**Later**

- SMS/WhatsApp channels, advanced visual embeddings, multi‑tenant microservices, Kafka/Events, mobile apps.

---

## 13) GTM & Pricing (draft)

- **B2C**: free.
- **B2B**: Free (basic org feed, 1 admin, 2 staff) → Pro $29/site/mo (branding, higher limits, export).
- Early pilots: libraries, cafés, co‑working spaces, gyms.

**Positioning**: “The fastest, privacy‑first lost & found for people and venues.”

---

## 14) Risks & Mitigations

- **Abuse/spam** → rate limits, bad‑word filter, CAPTCHA on anomalies.
- **Email deliverability** → verified domain, warm‑up, DKIM/SPF/DMARC; fallback SMTP.
- **Media costs** → size caps, forced transcode to 720p, automatic cleanup of drafts.
- **Privacy** → strict EXIF stripping, PII only via email, audit logs for outbound emails.

---

## 15) Acceptance Criteria (MVP done‑definition)

- A non‑technical user can create a **FOUND** post (with location) from zero to published in **< 60s** on mobile.
- A **LOST** post can be created without location and later edited to add a pin.
- From a post you don't own, **Contact owner** sends an email (Reply‑To sender).
- Confirming a match sends email to the **FOUND** owner (Reply‑To confirmer).
- All data/entities conform to the domain model; contexts compile cleanly with contracts documented.

---

## 16) Glossary

- **Reply‑To**: email header so recipients can reply directly to sender without exposing emails in the app.

---

> **Sign‑off:** Product • Engineering • Design • Founder
