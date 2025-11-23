# Findly Now — CONTRACTS.md

> **Version:** 1.5 (MVP - Phase 1, 2, 3 Complete)
> **Last updated:** 2025-09-30
> **Audience:** Engineering, Frontend, Mobile

---

## Table of Contents
1. [Authentication](#authentication)
2. [Posts](#posts)
3. [Media](#media)
4. [Matching](#matching)
5. [Organizations](#organizations)
6. [Common Response Formats](#common-response-formats)
7. [Error Codes](#error-codes)

---

## Authentication

### Magic Link Request

**Endpoint:** `POST /api/v1/auth/magic-link`

**Request:**
```json
{
  "email": "user@example.com"
}
```

**Response:** `200 OK`
```json
{
  "data": {
    "message": "Magic link sent to user@example.com",
    "expires_in": 900
  }
}
```

**Validation:**
- `email`: required, valid email format

**Rate Limit:** 5 requests per email per hour, 20 requests per IP per hour

---

### Verify Magic Link

**Endpoint:** `POST /api/v1/auth/verify`

**Request:**
```json
{
  "token": "abc123..."
}
```

**Response:** `200 OK`
```json
{
  "data": {
    "access_token": "eyJhbGc...",
    "token_type": "Bearer",
    "expires_in": 3600,
    "user": {
      "id": "uuid",
      "email": "user@example.com",
      "display_name": "John Doe",
      "role": "user",
      "org_id": null
    }
  }
}
```

**Errors:**
- `401 Unauthorized`: Invalid or expired token

---

### Get Current User

**Endpoint:** `GET /api/v1/auth/me`

**Headers:** `Authorization: Bearer <token>`

**Response:** `200 OK`
```json
{
  "data": {
    "id": "uuid",
    "email": "user@example.com",
    "display_name": "John Doe",
    "role": "user",
    "org_id": null,
    "inserted_at": "2025-09-29T10:00:00Z"
  }
}
```

---

## Posts

### Create Post

**Endpoint:** `POST /api/v1/posts`

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "type": "FOUND",
  "title": "Black backpack with laptop",
  "location": {
    "lat": 37.7749,
    "lng": -122.4194
  },
  "media_keys": [
    "uploads/abc123.jpg",
    "uploads/def456.mp4"
  ]
}
```

**Response:** `201 Created`
```json
{
  "data": {
    "id": "uuid",
    "type": "FOUND",
    "status": "active",
    "title": "Black backpack with laptop",
    "caption": null,
    "tags": [],
    "location": {
      "lat": 37.7749,
      "lng": -122.4194
    },
    "user_id": "uuid",
    "org_id": null,
    "media": [
      {
        "id": "uuid",
        "kind": "photo",
        "public_url": "https://...",
        "thumbnail_512_url": "https://...",
        "thumbnail_128_url": "https://...",
        "order_index": 0
      },
      {
        "id": "uuid",
        "kind": "video",
        "public_url": "https://...",
        "poster_url": "https://...",
        "thumbnail_512_url": "https://...",
        "thumbnail_128_url": "https://...",
        "order_index": 1
      }
    ],
    "inserted_at": "2025-09-29T10:00:00Z",
    "updated_at": "2025-09-29T10:00:00Z"
  }
}
```

**Validation:**
- `type`: required, enum ["LOST", "FOUND"]
- `title`: required, string, 1-50 characters
- `location`: required if type = "FOUND", optional if type = "LOST"
  - `lat`: float, -90 to 90
  - `lng`: float, -180 to 180
- `media_keys`: required, array of strings, 1-10 items, minimum 1 photo, max 7 photos + 3 videos

**Errors:**
- `400 Bad Request`: Validation failure
- `429 Too Many Requests`: Rate limit exceeded (10 posts/day/user)

---

### Get Post

**Endpoint:** `GET /api/v1/posts/:id`

**Response:** `200 OK`
```json
{
  "data": {
    "id": "uuid",
    "type": "FOUND",
    "status": "active",
    "title": "Black backpack with laptop",
    "caption": "North Face brand with blue water bottle pocket",
    "tags": ["backpack", "black", "laptop", "north-face"],
    "location": {
      "lat": 37.7749,
      "lng": -122.4194
    },
    "user_id": "uuid",
    "org_id": null,
    "media": [...],
    "inserted_at": "2025-09-29T10:00:00Z",
    "updated_at": "2025-09-29T10:00:05Z"
  }
}
```

**Errors:**
- `404 Not Found`: Post does not exist

---

### Update Post

**Endpoint:** `PATCH /api/v1/posts/:id`

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "location": {
    "lat": 37.7750,
    "lng": -122.4195
  },
  "status": "resolved"
}
```

**Response:** `200 OK`
```json
{
  "data": {
    "id": "uuid",
    "type": "FOUND",
    "status": "resolved",
    "title": "Black backpack with laptop",
    "caption": "North Face brand with blue water bottle pocket",
    "tags": ["backpack", "black", "laptop", "north-face"],
    "location": {
      "lat": 37.7750,
      "lng": -122.4195
    },
    "user_id": "uuid",
    "org_id": null,
    "media": [...],
    "inserted_at": "2025-09-29T10:00:00Z",
    "updated_at": "2025-09-29T10:30:00Z"
  }
}
```

**Authorization:** User must own the post or be org staff/admin

**Errors:**
- `403 Forbidden`: User cannot update this post
- `404 Not Found`: Post does not exist

---

### Search Posts

**Endpoint:** `GET /api/v1/posts`

**Query Parameters:**
- `type` (required): "LOST" or "FOUND"
- `q` (optional): text search query
- `lat` (optional): latitude for geo search
- `lng` (optional): longitude for geo search
- `radius` (optional): radius in km (default: 20, max: 100)
- `since` (optional): ISO 8601 timestamp (return posts created after this time)
- `org_id` (optional): filter by organization
- `limit` (optional): items per page (default: 20, max: 100)
- `offset` (optional): pagination offset (default: 0)

**Response:** `200 OK`
```json
{
  "data": [
    {
      "id": "uuid",
      "type": "FOUND",
      "status": "active",
      "title": "Black backpack with laptop",
      "caption": "North Face brand with blue water bottle pocket",
      "tags": ["backpack", "black", "laptop", "north-face"],
      "location": {
        "lat": 37.7749,
        "lng": -122.4194
      },
      "distance_km": 2.5,
      "user_id": "uuid",
      "org_id": null,
      "media": [
        {
          "id": "uuid",
          "kind": "photo",
          "thumbnail_512_url": "https://...",
          "order_index": 0
        }
      ],
      "inserted_at": "2025-09-29T10:00:00Z"
    }
  ],
  "meta": {
    "total": 42,
    "limit": 20,
    "offset": 0
  }
}
```

**Validation:**
- `type`: required
- `lat` and `lng`: must be provided together if geo search is desired
- `radius`: max 100 km

**Errors:**
- `400 Bad Request`: Missing required `type` parameter or invalid parameters

---

### Contact Post Owner

**Endpoint:** `POST /api/v1/posts/:id/contact`

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "message": "Hi, I think this might be my backpack. Can you confirm if it has a blue water bottle pocket?"
}
```

**Response:** `200 OK`
```json
{
  "data": {
    "message": "Your message has been sent to the post owner"
  }
}
```

**Validation:**
- `message`: required, string, 1-1000 characters
- User cannot contact their own posts

**Rate Limit:** 3 emails per day per recipient per sender

**Errors:**
- `400 Bad Request`: Cannot contact own post or validation failure
- `403 Forbidden`: Not authenticated
- `429 Too Many Requests`: Rate limit exceeded

---

## Media

### Request Presigned Upload URLs

**Endpoint:** `POST /api/v1/media/presigned-urls`

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "files": [
    {
      "filename": "photo1.jpg",
      "content_type": "image/jpeg",
      "size_bytes": 2048576
    },
    {
      "filename": "video1.mp4",
      "content_type": "video/mp4",
      "size_bytes": 15728640
    }
  ]
}
```

**Response:** `200 OK`
```json
{
  "data": [
    {
      "key": "uploads/abc123.jpg",
      "upload_url": "https://supabase.co/storage/v1/object/...",
      "expires_at": "2025-09-29T10:15:00Z"
    },
    {
      "key": "uploads/def456.mp4",
      "upload_url": "https://supabase.co/storage/v1/object/...",
      "expires_at": "2025-09-29T10:15:00Z"
    }
  ]
}
```

**Validation:**
- `files`: required, array, 1-10 items
  - Max 7 photos (MIME types: image/jpeg, image/png, image/heic)
  - Max 3 videos (MIME types: video/mp4, video/quicktime)
- `filename`: required, string
- `content_type`: required, string, must be allowed MIME type
- `size_bytes`: required, integer, must be within limits (see /docs/LIMITS.md)

**Errors:**
- `400 Bad Request`: Validation failure (too many files, invalid MIME type, file too large)

---

## Matching

### Get Matches for Post

**Endpoint:** `GET /api/v1/posts/:id/matches`

**Headers:** `Authorization: Bearer <token>`

**Response:** `200 OK`
```json
{
  "data": [
    {
      "id": "uuid",
      "post_id": "uuid",
      "candidate_post_id": "uuid",
      "score": 85,
      "status": "pending",
      "reasons": [
        "Similar description: 'black backpack'",
        "Within 3km radius",
        "Posted within 24 hours"
      ],
      "candidate_post": {
        "id": "uuid",
        "type": "LOST",
        "title": "Black backpack lost",
        "caption": "Near BART station",
        "media": [
          {
            "thumbnail_512_url": "https://..."
          }
        ],
        "inserted_at": "2025-09-29T09:00:00Z"
      },
      "inserted_at": "2025-09-29T10:05:00Z"
    }
  ]
}
```

**Authorization:** User must own the post

---

### Confirm Match

**Endpoint:** `POST /api/v1/matches/:id/confirm`

**Headers:** `Authorization: Bearer <token>`

**Response:** `200 OK`
```json
{
  "data": {
    "id": "uuid",
    "status": "confirmed",
    "confirmed_by_user_id": "uuid",
    "message": "The FOUND post owner has been notified via email"
  }
}
```

**Side Effect:** Triggers `Mailers.SendMatchToFound` job to email FOUND owner with Reply-To = confirmer email

**Authorization:** User must be involved in the match (either post owner or candidate post owner)

---

### Reject Match

**Endpoint:** `POST /api/v1/matches/:id/reject`

**Headers:** `Authorization: Bearer <token>`

**Response:** `200 OK`
```json
{
  "data": {
    "id": "uuid",
    "status": "rejected"
  }
}
```

**Authorization:** User must be involved in the match

---

## Organizations

### Create Organization

**Endpoint:** `POST /api/v1/organizations`

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "name": "Central Library",
  "slug": "central-library"
}
```

**Response:** `201 Created`
```json
{
  "data": {
    "id": "uuid",
    "name": "Central Library",
    "slug": "central-library",
    "logo_url": null,
    "plan": "free",
    "inserted_at": "2025-09-29T10:00:00Z"
  }
}
```

**Validation:**
- `name`: required, string, 3-100 characters
- `slug`: required, string, 3-50 characters, lowercase, alphanumeric + hyphens, unique

**Side Effect:** User who creates org becomes org_admin and is assigned to org

---

### Get Organization

**Endpoint:** `GET /api/v1/organizations/:id`

**Response:** `200 OK`
```json
{
  "data": {
    "id": "uuid",
    "name": "Central Library",
    "slug": "central-library",
    "logo_url": "https://...",
    "plan": "free",
    "inserted_at": "2025-09-29T10:00:00Z"
  }
}
```

---

### Invite Staff

**Endpoint:** `POST /api/v1/organizations/:id/invites`

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "email": "staff@example.com",
  "role": "staff"
}
```

**Response:** `201 Created`
```json
{
  "data": {
    "id": "uuid",
    "org_id": "uuid",
    "email": "staff@example.com",
    "role": "staff",
    "status": "pending",
    "expires_at": "2025-10-06T10:00:00Z"
  }
}
```

**Validation:**
- `email`: required, valid email format
- `role`: required, enum ["staff", "org_admin"]

**Authorization:** User must be org_admin of this organization

**Side Effect:** Sends magic link email to invited user

---

### Accept Invite

**Endpoint:** `POST /api/v1/organizations/invites/accept`

**Request:**
```json
{
  "token": "invite_token_abc123"
}
```

**Response:** `200 OK`
```json
{
  "data": {
    "message": "Invite accepted",
    "organization": {
      "id": "uuid",
      "name": "Central Library",
      "slug": "central-library"
    }
  }
}
```

**Side Effect:** User's `org_id` and `role` are updated; invite status set to "accepted"

---

### Get Organization Feed

**Endpoint:** `GET /api/v1/organizations/:id/posts`

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**
- `status` (optional): filter by status (active, resolved)
- `type` (optional): filter by type (LOST, FOUND)
- `limit` (optional): items per page (default: 20, max: 100)
- `offset` (optional): pagination offset

**Response:** `200 OK`
```json
{
  "data": [
    {
      "id": "uuid",
      "type": "FOUND",
      "status": "active",
      "title": "Black backpack with laptop",
      "caption": "North Face brand",
      "media": [...],
      "inserted_at": "2025-09-29T10:00:00Z"
    }
  ],
  "meta": {
    "total": 15,
    "limit": 20,
    "offset": 0
  }
}
```

**Authorization:** User must be staff or org_admin of this organization

---

## Common Response Formats

### Success Response

```json
{
  "data": { /* resource or message */ }
}
```

or

```json
{
  "data": [ /* array of resources */ ],
  "meta": {
    "total": 100,
    "limit": 20,
    "offset": 0
  }
}
```

### Error Response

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

---

## Error Codes

| HTTP Status | Error Code              | Description                                      |
|-------------|-------------------------|--------------------------------------------------|
| 400         | `validation_error`      | Request validation failed                        |
| 400         | `bad_request`           | Malformed request                                |
| 401         | `unauthorized`          | Missing or invalid authentication token          |
| 403         | `forbidden`             | User lacks permission for this action            |
| 404         | `not_found`             | Resource does not exist                          |
| 409         | `conflict`              | Resource conflict (e.g., duplicate slug)         |
| 429         | `rate_limit_exceeded`   | Too many requests; see Retry-After header        |
| 500         | `internal_server_error` | Unexpected server error                          |
| 503         | `service_unavailable`   | Service temporarily unavailable (maintenance)    |

---

## Headers

### Authentication
All authenticated endpoints require:
```
Authorization: Bearer <access_token>
```

### Rate Limiting
Responses include rate limit headers:
```
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 95
X-RateLimit-Reset: 1640995200
```

When rate limit is exceeded:
```
Retry-After: 3600
```

---

## Versioning

All endpoints are prefixed with `/api/v1/`. Breaking changes will increment the version (e.g., `/api/v2/`).

---

> **Maintained by:** Engineering Team
> **Review cadence:** Before each API change; sync with frontend/mobile teams