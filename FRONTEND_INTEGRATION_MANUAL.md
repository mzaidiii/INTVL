# Territory Game Backend - Complete Frontend & Mobile Developer Integration Manual (v1.1)

> **Document Purpose**: This document is the single, authoritative integration manual for frontend and mobile app developers (Flutter, React Native, Swift iOS, Kotlin Android) building against the Territory Game Backend API.
> 
> It provides the end-to-end architecture, step-by-step lifecycles, authentication schemes, strict API contracts (headers, bodies, query parameters, responses, and error shapes), and ready-to-use testing tools.

---

## Table of Contents
1. [System Architecture & Core Game Rules](#1-system-architecture--core-game-rules)
2. [Environments, Base URLs & Health Check](#2-environments-base-urls--health-check)
3. [Authentication & Authorization](#3-authentication--authorization)
   - [Development & Staging Bypass (X-Dev-Player)](#a-development--staging-bypass-x-dev-player)
   - [Production Authentication (Firebase ID Token)](#b-production-authentication-firebase-id-token)
4. [Global Headers, Conventions & Error Handling](#4-global-headers-conventions--error-handling)
   - [Standard Request & Response Headers](#standard-request--response-headers)
   - [Standard Error Format & Error Code Dictionary](#standard-error-format--error-code-dictionary)
   - [Idempotency Protocol (Safe Retries)](#idempotency-protocol-safe-retries)
5. [The Activity Lifecycle (Step-by-Step Mobile Flow)](#5-the-activity-lifecycle-step-by-step-mobile-flow)
   - [Phase 1: Session Recovery on App Boot](#phase-1-session-recovery-on-app-boot)
   - [Phase 2: Starting a New Session](#phase-2-starting-a-new-session)
   - [Phase 3: Streaming GPS Points (Batches & Watermark)](#phase-3-streaming-gps-points-batches--watermark)
   - [Phase 4: Dwell & Inactivity Handling (Idle Warnings)](#phase-4-dwell--inactivity-handling-idle-warnings)
   - [Phase 5: Pausing & Resuming Sessions](#phase-5-pausing--resuming-sessions)
   - [Phase 6: Finishing & Extracting Territory Claims](#phase-6-finishing--extracting-territory-claims)
   - [Phase 7: Abandoning an Activity](#phase-7-abandoning-an-activity)
6. [Live Map & Territory Synchronization](#6-live-map--territory-synchronization)
   - [Viewport Bounding Box Query & ETag Caching](#a-viewport-bounding-box-query--etag-caching)
   - [Incremental Change Feed (Real-Time Map Sync)](#b-incremental-change-feed-real-time-map-sync)
7. [Player Profile, History & Leaderboards](#7-player-profile-history--leaderboards)
   - [Player Profile Management](#player-profile-management)
   - [Activity History (Cursor Pagination)](#activity-history-cursor-pagination)
   - [Global Leaderboards](#global-leaderboards)
8. [Dev Tools & Multi-User Testing Tools](#8-dev-tools--multi-user-testing-tools)
   - [Seeded Test Users](#seeded-test-users)
   - [Instant Shape Claiming (/dev/claim-shape)](#instant-shape-claiming-devclaim-shape)
   - [Automated Battle Scenarios (/dev/scenarios)](#automated-battle-scenarios-devscenarios)
   - [Resetting Map & Data (/dev/reset)](#resetting-map--data-devreset)
9. [Complete API Reference Sheet](#9-complete-api-reference-sheet)
10. [Mobile Developer Golden Rules & Pitfalls](#10-mobile-developer-golden-rules--pitfalls)

---

## 1. System Architecture & Core Game Rules

The backend powers a real-world GPS territory conquest game:
1. **Tracks become Polygons**: When a player walks or runs in a closed loop, the enclosed area is converted into a geometric polygon owned by that player on a shared map.
2. **Strict Single Ownership**: Every square metre of territory belongs to exactly **one** owner. Overlaps between live territories are strictly impossible in the database.
3. **Territory Conquest (Captures)**: When Player B walks a loop that overlaps land owned by Player A, Player B captures that overlapping section.
4. **Automatic Geometry Trimming**:
   - The overlapping intersection is transferred to Player B.
   - Any surviving leftover pieces of Player A's polygon that are $\ge 2\text{ m}^2$ (`SLIVER_M2`) remain owned by Player A.
   - Micro-slivers $< 2\text{ m}^2$ are discarded to keep map geometries clean.
   - If Player B already owns adjacent land, the new loop automatically merges with Player B's existing territory into a single contiguous polygon.
5. **No Fake Polygons / No Straight Lines**: Open lines (out-and-backs), straight streets, or unclosed tracks **never** create territory. Only genuine enclosed loops satisfying strict compactness rules produce land.

---

## 2. Environments, Base URLs & Health Check

### Base URLs
- **Live Staging / Production URL**: `https://territory-api-kd3p.onrender.com`
- **Local Backend (Docker Compose)**: `http://localhost:3000` (or `http://10.0.2.2:3000` on Android Emulator)
- **Interactive Swagger Documentation**: `https://territory-api-kd3p.onrender.com/docs`

> [!IMPORTANT]
> All core game endpoints are prefixed with `/v1`.
> System endpoints (`/health`) and dev endpoints (`/dev/*`, `/debug`) are at root level.

### Health Check Endpoint
Before initiating game operations, verify backend and database health:

- **Method**: `GET`
- **Path**: `/health`
- **Auth**: None
- **Response `200 OK`**:
```json
{
  "status": "ok",
  "database": "connected",
  "postgis_version": "3.6.2"
}
```

---

## 3. Authentication & Authorization

The backend supports two authentication modes: **Development / Staging Bypass** and **Production Firebase Authentication**.

### A. Development & Staging Bypass (`X-Dev-Player`)
On staging and local environments (`APP_ENV=staging` or `APP_ENV=local`), you do **not** need Firebase configured in your mobile app to test multi-user gameplay.

You can authenticate as any seeded player simply by passing two HTTP headers on any protected endpoint:

```http
X-Dev-Secret: <DEV_TOOLS_SECRET>
X-Dev-Player: alice
```

#### Available Seeded Test Players:
| Player Name | Stable UUID | Display Name |
| :--- | :--- | :--- |
| `alice` | `00000000-0000-4000-8000-000000000001` | Alice |
| `bob` | `00000000-0000-4000-8000-000000000002` | Bob |
| `carol` | `00000000-0000-4000-8000-000000000003` | Carol |
| `dave` | `00000000-0000-4000-8000-000000000004` | Dave |
| `erin` | `00000000-0000-4000-8000-000000000005` | Erin |

> [!TIP]
> **Mobile App Recommendation**: Build a hidden **"Developer / Switch Account"** drawer in your debug build. Toggling between `alice` and `bob` allows a single tester on one device to test capturing another player's territory in seconds.

### B. Production Authentication (Firebase ID Token)
In production (`APP_ENV=production`), all authenticated requests require a standard Google Firebase Bearer token:

```http
Authorization: Bearer <firebase_id_token>
```
- The backend automatically verifies the token signature against Google Public Keys.
- On the player's very first authenticated request, a player record and initial statistics row (`owned_area_m2: 0`, `territory_count: 0`, `covered_area_m2: 0`, `distance_m: 0`) are automatically created.

---

## 4. Global Headers, Conventions & Error Handling

### Standard Request & Response Headers

| Header | Direction | Type | Requirement | Description |
| :--- | :--- | :--- | :--- | :--- |
| `Authorization` | Request | String | Production | `Bearer <firebase_jwt>` |
| `X-Dev-Player` | Request | String | Dev/Staging | Seeded player name (`alice`, `bob`, etc.) |
| `X-Dev-Secret` | Request | String | Dev/Staging | Shared dev secret configured on the server |
| `Idempotency-Key`| Request | UUID | Mandatory for mutations | Client-generated UUID for `/start`, `/finish`, `/pause`, `/resume`, `/abandon` |
| `X-App-Version` | Request | SemVer | Recommended | e.g. `1.1.0`. Enforces `MIN_APP_VERSION = 1.0.0` (returns `426` if outdated) |
| `If-None-Match` | Request | String | Optional | ETag for map caching (`GET /v1/territories`) |
| `Content-Type` | Request | String | Required | Must be `application/json` for requests with a body |
| `x-request-id` | Response| UUID | Always Present | Server correlation ID for tracing and error reporting |
| `ETag` | Response| String | On Map Calls | Viewport state hash for cache validation |

---

### Standard Error Format & Error Code Dictionary

All error responses return standard HTTP status codes along with a consistent JSON body:

```json
{
  "error": {
    "code": "points_missing",
    "message": "Stored points watermark does not match expected_last_seq",
    "details": {
      "missing_from": 42
    }
  }
}
```

#### Error Code Reference Table

| HTTP Code | Error Code (`error.code`) | When it occurs | Frontend Action |
| :--- | :--- | :--- | :--- |
| `400` | `validation_error` | Missing field, invalid coordinate range, or schema error | Inspect `details.validation` and fix request shape |
| `400` | `batch_too_large` | `points` array exceeds `500` items | Split GPS points into chunks of $\le 500$ points |
| `401` | `unauthorized` | Missing/expired Bearer token or invalid dev credentials | Re-authenticate via Firebase or check dev headers |
| `403` | `forbidden` | Account suspended/banned or non-admin calling admin routes | Display suspension notice |
| `404` | `not_found` | Activity ID or player ID does not exist | Verify UUID passed in URL |
| `409` | `activity_already_active` | Trying to start a session when one is already `active` or `paused` | Call `GET /v1/activities/active` to recover ongoing session |
| `409` | `activity_not_active` | Calling `/points`, `/finish`, or `/abandon` on an already finished/abandoned activity | Refresh activity state |
| `409` | `points_missing` | Finish called with `expected_last_seq` higher than uploaded points | Resend missing points starting from `details.missing_from` |
| `409` | `idempotency_conflict` | Same `Idempotency-Key` reused with a different request payload | Always generate a brand new UUID for distinct user actions |
| `409` | `activity_paused` | Uploading points with `seq > last_seq` while paused | Stop upload stream while paused; wait until resume |
| `409` | `activity_ended` | Uploading points with timestamps newer than session timeout | Alert user session timed out due to inactivity; finish or abandon |
| `409` | `invalid_state` | Attempting to pause a non-active activity or resume a non-paused activity | Re-sync local UI state with `GET /v1/activities/active` |
| `426` | `upgrade_required` | `X-App-Version` is below minimum required (`1.0.0`) | Show mandatory app update prompt |
| `429` | `rate_limited` | Uploading points faster than 60 batches per 60 seconds | Throttle background point batch sync interval |
| `503` | `busy` | High database transaction concurrency or lock contention | **Retry request after 1-2s jitter using the SAME `Idempotency-Key`** |

---

### Idempotency Protocol (Safe Retries)
All mutating state endpoints (`/start`, `/finish`, `/pause`, `/resume`, `/abandon`) require the `Idempotency-Key` header with a valid UUID.

1. **How it works**: The backend stores the response alongside the player's key in the same atomic database transaction.
2. **Network Drops & Timeouts**: If a network connection drops while finishing a walk, the app can safely resend the exact same request with the exact same `Idempotency-Key`.
3. **No Duplicate Land Claims**: The server recognizes the key and returns the original stored response without re-executing loop extraction or double-modifying map state.

---

## 5. The Activity Lifecycle (Step-by-Step Mobile Flow)

Below is the state machine governing user tracking sessions:

```
                  ┌──────────────────┐
                  │   App Launched   │
                  └─────────┬────────┘
                            │ GET /v1/activities/active
                            ▼
           ┌────────────────────────────────┐
           │ Existing active/paused/stale?  │
          Yes                              No
           │                                │
           ▼                                ▼
    Restore UI State               POST /v1/activities/start
  (Resume live tracking)                    │
           │                                ▼
           │                        Activity Created
           │                     (Save integrity_nonce)
           │                                │
           └───────────────┬────────────────┘
                           │
                           ▼
          Streaming Points (seq: 1, 2, 3...)
                           │
       ┌───────────────────┼───────────────────┐
       │                   │                   │
  User Pauses         Idle > 10m          User Finishes
       │                   │                   │
POST .../pause      Countdown Banner    POST .../finish
       │            (auto_end_in_s)            │
       ▼                   │                   ▼
    Paused            Idle > 20m         Validate Loops
(Hold GPS stream)          │             & Capture Land
       │                   ▼                   │
POST .../resume         Stale                  ▼
       │            (end_reason)         Territory Delta
       ▼                   │              Rendered on Map
Back to Streaming          ▼
                 Prompt Finish/Abandon
```

---

### Phase 1: Session Recovery on App Boot
Whenever the mobile app opens or returns to foreground after being killed:

#### Request
- **Method**: `GET`
- **Path**: `/v1/activities/active`
- **Headers**: Auth headers

#### Responses
- **`204 No Content`**: No activity is currently in progress. Show the normal "Start Walk" button.
- **`200 OK`**: An activity is already ongoing, paused, or timed out.
```json
{
  "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
  "activity_type": "walk",
  "status": "active",
  "started_at": "2026-11-26T06:00:00.000Z",
  "last_point_at": "2026-11-26T06:14:30.000Z",
  "last_seq": 88,
  "paused_at": null,
  "auto_end_at": null,
  "ended_at": null,
  "end_reason": null
}
```
**Mobile App Action**:
- If `status == "active"`: Immediately resume live recording screen. Next GPS point sequence will be `last_seq + 1` (89).
- If `status == "paused"`: Show paused UI with "Resume" button.
- If `status == "stale"`: Session timed out while app was closed. Prompt player: **"Session ended due to inactivity"** with buttons:
  - **Finish & Claim** (`POST /v1/activities/{id}/finish`)
  - **Discard Walk** (`POST /v1/activities/{id}/abandon`)

---

### Phase 2: Starting a New Session
When the player taps "Start Walk" or "Start Run":

#### Request
- **Method**: `POST`
- **Path**: `/v1/activities/start`
- **Headers**:
  - `Idempotency-Key: <unique-uuid>`
  - `X-App-Version: 1.1.0`
- **Body**:
```json
{
  "activity_type": "walk"
}
```
*(Valid `activity_type` values: `"walk"` or `"run"`)*

#### Response `201 Created`
```json
{
  "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
  "status": "active",
  "integrity_nonce": "5e8b417c8a32454b8d7890f67123abcd",
  "started_at": "2026-11-26T06:30:00.000Z"
}
```

> [!CRITICAL]
> **Store the `integrity_nonce`!**
> You must persist `integrity_nonce` locally. When finishing the activity, you must bind this nonce into your device integrity token.

---

### Phase 3: Streaming GPS Points (Batches & Watermark)
While the user walks, sample GPS points and stream them in background batches.

#### Point Requirements:
1. **`seq` MUST be 1-based and strictly contiguous** (`1, 2, 3, 4, ...`).
   *(Never start at 0! `seq < 1` is rejected with `validation_error`)*.
2. **`ts`**: Strict ISO 8601 UTC timestamp format (`YYYY-MM-DDTHH:mm:ss.sssZ`). Timestamps must be non-decreasing.
3. **`accuracy_m`**: Horizontal GPS accuracy in metres. Points with `accuracy_m > 30` are stored for track history but filtered out of territory loop calculation.

#### Request
- **Method**: `POST`
- **Path**: `/v1/activities/{id}/points`
- **Body**:
```json
{
  "points": [
    { "seq": 1, "lat": 12.971600, "lng": 77.594600, "ts": "2026-11-26T06:30:00.000Z", "accuracy_m": 4.5 },
    { "seq": 2, "lat": 12.972000, "lng": 77.594600, "ts": "2026-11-26T06:30:15.000Z", "accuracy_m": 4.2 },
    { "seq": 3, "lat": 12.972000, "lng": 77.595200, "ts": "2026-11-26T06:30:30.000Z", "accuracy_m": 5.0 },
    { "seq": 4, "lat": 12.971600, "lng": 77.595200, "ts": "2026-11-26T06:30:45.000Z", "accuracy_m": 4.8 },
    { "seq": 5, "lat": 12.971600, "lng": 77.594600, "ts": "2026-11-26T06:31:00.000Z", "accuracy_m": 4.1 }
  ]
}
```

#### Response `202 Accepted`
```json
{
  "accepted": 5,
  "last_seq": 5,
  "status": "active",
  "end_reason": null,
  "idle_for_s": null,
  "auto_end_in_s": null
}
```
- `accepted`: Number of points processed in this batch.
- `last_seq`: The server's contiguous high-water mark. If there is a sequence gap (e.g. client sent 1, 2, then 5), `last_seq` stays at 2 until 3 and 4 are uploaded.

---

### Phase 4: Dwell & Inactivity Handling (Idle Warnings)
The backend automatically analyzes dwell time (standing still inside a 20-metre radius `DWELL_RADIUS_M`):

| Idle Duration | Server Response Fields | Frontend UI Action |
| :--- | :--- | :--- |
| $< 2\text{ min}$ (`DWELL_MIN_S`) | `idle_for_s: null`, `auto_end_in_s: null` | Normal recording UI |
| $2\text{ to } 10\text{ min}$ | `idle_for_s: 340`, `auto_end_in_s: null` | Normal recording UI |
| $\ge 10\text{ min}$ (`IDLE_WARN_MIN`) | `idle_for_s: 620`, `auto_end_in_s: 580` | **Show warning banner**: *"Still there? Session will end in 9:40 due to inactivity."* |
| $\ge 20\text{ min}$ (`IDLE_END_MIN`) | `status: "stale"`, `end_reason: "idle_timeout"` | Stop GPS streaming. Show dialog: *"Session ended due to inactivity."* |

---

### Phase 5: Pausing & Resuming Sessions

#### Pausing an Activity
When the player taps "Pause":
- **Method**: `POST`
- **Path**: `/v1/activities/{id}/pause`
- **Headers**: `Idempotency-Key: <unique-uuid>`
- **Body**:
```json
{
  "last_seq": 85
}
```
*(Where `last_seq` is the highest sequence number assigned by the client before pausing)*

#### Response `200 OK`
```json
{
  "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
  "status": "paused",
  "paused_at": "2026-11-26T07:00:00.000Z",
  "auto_end_at": "2026-11-26T07:30:00.000Z"
}
```
> [!NOTE]
> - Max pause duration is **30 minutes** (`PAUSE_MAX_MIN`). After 30 minutes, the server background job automatically marks the session as `stale` (`end_reason: "pause_timeout"`).
> - Late buffered points with `seq <= last_seq` are still accepted; points with `seq > last_seq` return `409 activity_paused`.

#### Resuming an Activity
When the player taps "Resume":
- **Method**: `POST`
- **Path**: `/v1/activities/{id}/resume`
- **Headers**: `Idempotency-Key: <unique-uuid>`
- **Response `200 OK`**:
```json
{
  "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
  "status": "active"
}
```

#### What happens if the player relocated while paused?
- **Resumed $\le 50\text{ metres}$ away (`RESUME_NEAR_M`)**: The track joins continuously. A loop can close across the pause contact!
- **Resumed $> 50\text{ metres}$ away after $\ge 2\text{ minutes}$ (`GAP_BREAK_S`)**: The backend splits the track into separate segments. Loops are extracted independently within each segment; distance travelled during the pause gap is **not** counted (response returns warning `gap_break`).
- **Resumed $> 200\text{ metres}$ away within seconds**: Anti-cheat triggers `teleport_detected` and rejects territory claims.

---

### Phase 6: Finishing & Extracting Territory Claims
When the player taps "Finish Walk":

#### Request
- **Method**: `POST`
- **Path**: `/v1/activities/{id}/finish`
- **Headers**: `Idempotency-Key: <unique-uuid>`
- **Body**:
```json
{
  "expected_last_seq": 140,
  "device_integrity_token": "fake:5e8b417c8a32454b8d7890f67123abcd"
}
```
- `expected_last_seq`: The highest sequence number uploaded.
  - If the server has missing points (e.g. server `last_seq` is 135), the server immediately returns `409 points_missing` with `{ "missing_from": 136 }`. The mobile app simply uploads the missing points and calls finish again!
- `device_integrity_token`:
  - **Dev/Staging**: Send `"fake:<integrity_nonce>"`.
  - **Android Production**: Google Play Integrity attestation token binding `integrity_nonce`.
  - **iOS Production**: Apple App Attest token binding `integrity_nonce`.

---

#### Territory Extraction & Validation Rules
When `/finish` executes, the backend runs loop extraction. For a loop to be claimed, it must satisfy:
1. **Closure**: Start and end points close within **25 metres** (`CLOSURE_M`).
2. **Path Length**: Track distance along the loop is at least **50 metres** (`MIN_PATH_M`).
3. **Enclosed Area**: Enclosed land is at least **150 m²** (`MIN_AREA_M2`).
4. **Vertices**: At least **4 vertices** (`MIN_VERTICES`).
5. **Compactness**: $\frac{4 \pi \cdot \text{Area}}{\text{Perimeter}^2} \ge 0.3$ (`MIN_COMPACTNESS`).
   *(Filters out thin corridors, e.g. walking down an alleyway and walking back)*.
6. **Inscribed Circle**: A circle with radius at least **8 metres** (`MIN_INSCRIBED_RADIUS_M`) must fit inside the polygon.
7. **Maximum Area**: Single claim cannot exceed **5,000,000 m²** (`MAX_CLAIM_AREA_M2`).

---

#### Response `200 OK` (Claim Validated & Land Captured)
```json
{
  "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
  "status": "finished",
  "result": "validated",
  "area_claimed_m2": 4520.5,
  "claims": [
    {
      "claim_id": "1c7a83d2-3c1a-4d2b-9e4a-9b1deb4d3b7d",
      "loop_index": 0,
      "status": "validated",
      "area_m2": 4520.5
    }
  ],
  "territory_delta": {
    "type": "FeatureCollection",
    "features": [
      {
        "type": "Feature",
        "properties": {
          "territory_id": "8e3b2a1c-9f8e-4a7b-8c6d-5e4f3a2b1c0d",
          "owner_id": "00000000-0000-4000-8000-000000000001",
          "owner_name": "Alice",
          "area_m2": 4520.5,
          "version": 104
        },
        "geometry": {
          "type": "Polygon",
          "coordinates": [
            [
              [77.5946, 12.9716],
              [77.5946, 12.9720],
              [77.5952, 12.9720],
              [77.5952, 12.9716],
              [77.5946, 12.9716]
            ]
          ]
        }
      }
    ]
  },
  "territories_affected": [
    {
      "owner_id": "00000000-0000-4000-8000-000000000002",
      "area_lost_m2": 1250.0
    }
  ],
  "distance_m": 850.25,
  "covered_area_m2": 12450.0,
  "segments": 1,
  "warnings": []
}
```

#### What the Mobile App Does with `FinishResult`:
1. **Immediate Map Update**: Add `territory_delta.features` directly onto your map view. There is **no need** to re-query the entire map!
2. **Capture Banner**: If `territories_affected` is non-empty, celebrate the capture: *"You captured 1,250 m² from rival players!"*
3. **Handle Warnings**:
   - `dwell_collapsed`: *"Time spent standing still was filtered out."*
   - `gap_break`: *"Part of your route wasn't counted because you moved while paused."*

---

#### Response `200 OK` (Loop Rejected)
If the walk was an open track or failed validation rules:
```json
{
  "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
  "status": "finished",
  "result": "rejected",
  "reject_reason": "not_closed_loop",
  "area_claimed_m2": 0,
  "claims": [
    {
      "claim_id": "...",
      "loop_index": 0,
      "status": "rejected",
      "reject_reason": "not_closed_loop"
    }
  ],
  "territory_delta": { "type": "FeatureCollection", "features": [] },
  "territories_affected": [],
  "distance_m": 1250.0,
  "covered_area_m2": 15000.0,
  "segments": 1,
  "warnings": []
}
```
*(Notice: Even when no territory is claimed, `distance_m` and `covered_area_m2` are still credited to the player's lifetime statistics!)*

#### User-Facing Explanations for `reject_reason`:
- `not_closed_loop`: *"Your path did not form a closed loop. Return to your starting point within 25 metres to claim land."*
- `area_too_small`: *"The enclosed area is smaller than the 150 m² minimum."*
- `loop_too_thin`: *"The path was too narrow or walked out-and-back along the same street."*
- `path_too_short`: *"Loop distance was under 50 metres."*
- `too_few_points`: *"Not enough valid GPS coordinates recorded."*
- `teleport_detected`: *"Unnatural GPS jump detected."*
- `implausible_speed`: *"Speed exceeded walking/running limits (max 20 km/h walk, 30 km/h run)."*
- `integrity_check_failed`: *"Device security verification failed."*
- `duplicate_submission`: *"This exact track has already been submitted."*

---

### Phase 7: Abandoning an Activity
If a player chooses to discard their session without claiming land or recording stats:

#### Request
- **Method**: `POST`
- **Path**: `/v1/activities/{id}/abandon`
- **Headers**: `Idempotency-Key: <unique-uuid>`

#### Response `200 OK`
```json
{
  "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
  "status": "abandoned"
}
```

---

## 6. Live Map & Territory Synchronization

### A. Viewport Bounding Box Query & ETag Caching
When the player views the map screen or pans/zooms:

#### Request
- **Method**: `GET`
- **Path**: `/v1/territories?bbox={minLng},{minLat},{maxLng},{maxLat}&zoom={zoom}`
- **Headers**: `If-None-Match: <cached-etag>` (optional)

*Example*:
`GET /v1/territories?bbox=77.5800,12.9600,77.6000,12.9800&zoom=15`

#### Responses
- **`304 Not Modified`**: No territories inside the viewport have changed since your last fetch. **Do not re-render or re-parse!**
- **`200 OK`**:
```json
{
  "type": "FeatureCollection",
  "features": [
    {
      "type": "Feature",
      "properties": {
        "territory_id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
        "owner_id": "00000000-0000-4000-8000-000000000001",
        "owner_name": "Alice",
        "area_m2": 3200.0,
        "version": 102
      },
      "geometry": {
        "type": "Polygon",
        "coordinates": [
          [
            [77.585, 12.965],
            [77.585, 12.970],
            [77.590, 12.970],
            [77.590, 12.965],
            [77.585, 12.965]
          ]
        ]
      }
    }
  ]
}
```
**Response Headers**:
- `ETag: "12-104-98"` *(Store this string locally for `If-None-Match`)*.

---

### B. Incremental Change Feed (Real-Time Map Sync)
To keep the player's map updated in real time as other players claim or capture land nearby:

1. Look at the highest `version` integer present in your currently rendered territories.
2. Poll `GET /v1/territories/changes?since={version}` every 10–15 seconds.

#### Request
- **Method**: `GET`
- **Path**: `/v1/territories/changes?since=102`

#### Response `200 OK`
```json
{
  "version": 105,
  "changed": {
    "type": "FeatureCollection",
    "features": [
      {
        "type": "Feature",
        "properties": {
          "territory_id": "7d2b3c4e-5f6a-7b8c-9d0e-1f2a3b4c5d6e",
          "owner_id": "00000000-0000-4000-8000-000000000002",
          "owner_name": "Bob",
          "area_m2": 2400.0,
          "version": 105
        },
        "geometry": { "type": "Polygon", "coordinates": [...] }
      }
    ]
  },
  "removed": [
    "3fa85f64-5717-4562-b3fc-2c963f66afa6"
  ]
}
```

#### How the Frontend Updates the Map:
1. Loop through `removed` string IDs: Remove those polygons from your map engine.
2. Loop through `changed.features`: Add or update those polygons on your map.
3. Save `version` (105) for your next poll call.

---

## 7. Player Profile, History & Leaderboards

### Player Profile Management

#### Get Current Player Profile
- **Method**: `GET`
- **Path**: `/v1/players/me`
- **Response `200 OK`**:
```json
{
  "player_id": "00000000-0000-4000-8000-000000000001",
  "display_name": "Alice",
  "avatar_url": "https://example.com/avatar.png",
  "created_at": "2026-11-20T10:00:00.000Z"
}
```

#### Update Display Name or Avatar
- **Method**: `PATCH`
- **Path**: `/v1/players/me`
- **Body**:
```json
{
  "display_name": "Alice The Conqueror",
  "avatar_url": "https://example.com/new-avatar.png"
}
```

#### Get Public Player Stats (Any Player)
- **Method**: `GET`
- **Path**: `/v1/players/{id}/stats`
- **Response `200 OK`**:
```json
{
  "player_id": "00000000-0000-4000-8000-000000000001",
  "owned_area_m2": 15420.0,
  "covered_area_m2": 45200.0,
  "distance_m": 12850.5,
  "territory_count": 4
}
```

---

### Activity History (Cursor Pagination)
Displays the logged-in player's past tracking sessions, newest first:

- **Method**: `GET`
- **Path**: `/v1/players/me/activities?limit=20&cursor={next_cursor}`

#### Response `200 OK`
```json
{
  "items": [
    {
      "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
      "activity_type": "walk",
      "status": "finished",
      "started_at": "2026-11-26T06:30:00.000Z",
      "finished_at": "2026-11-26T07:15:00.000Z",
      "distance_m": 3200.5,
      "covered_area_m2": 14200.0,
      "area_claimed_m2": 4520.5
    }
  ],
  "next_cursor": "eyJzdGFydGVkX2F0IjoiMjAyNi0xMS0yNlQwNjozMDowMC4wMDBaIiwiaWQiOiI5YjFkZWI0ZC0zYjdkLTRiYWQtOWJkZC0yYjBkN2IzZGNiNmQifQ=="
}
```
*(If `next_cursor` is `null`, there are no older activities)*.

---

### Global Leaderboards

- **Method**: `GET`
- **Path**: `/v1/leaderboards/{metric}?limit=50`
- **Valid Metrics**:
  - `area-owned` (Total live territory currently owned in m²)
  - `area-covered` (Exploration footprint covered in m²)
  - `distance` (Total walking/running distance in metres)

#### Response `200 OK`
```json
{
  "metric": "area-owned",
  "unit": "m2",
  "entries": [
    { "rank": 1, "player_id": "00000000-0000-4000-8000-000000000001", "player_name": "Alice", "value": 45200.0 },
    { "rank": 2, "player_id": "00000000-0000-4000-8000-000000000002", "player_name": "Bob", "value": 31500.0 },
    { "rank": 3, "player_id": "00000000-0000-4000-8000-000000000003", "player_name": "Carol", "value": 18200.0 }
  ],
  "me": {
    "rank": 1,
    "value": 45200.0
  }
}
```
*(Notice: The response provides the caller's rank in `me`, so you can display a sticky header showing their own standing even if they are not in the top 50)*.

---

## 8. Dev Tools & Multi-User Testing Tools

To thoroughly test captures, split polygons, and leaderboards without having to walk outside for hours, the staging environment provides dedicated simulation tools.

> **Required Headers for all `/dev/*` endpoints**:
> ```http
> X-Dev-Secret: <DEV_TOOLS_SECRET>
> ```

---

### Instant Shape Claiming (`/dev/claim-shape`)
Generates a synthetic walk for any player and claims land anywhere on Earth:

- **Method**: `POST`
- **Path**: `/dev/claim-shape`
- **Body**:
```json
{
  "player": "bob",
  "activity_type": "walk",
  "shape": "circle",
  "center": { "lat": 12.9716, "lng": 77.5946 },
  "size_m": 100
}
```
*(Shapes supported: `"circle"`, `"square"`, or `"polygon"` with custom coordinate rings)*.

---

### Automated Battle Scenarios (`/dev/scenarios`)
Instantly sets up complex multi-user combat scenarios centered around your current location:

- **Method**: `POST`
- **Path**: `/dev/scenarios/{name}`
- **Body**:
```json
{
  "center": { "lat": 12.9716, "lng": 77.5946 },
  "size_m": 80
}
```

#### Available Scenarios:
1. **`overlap`**: Alice claims a square; Bob claims a square overlapping half of it. Tests capture mechanics.
2. **`split`**: Alice claims a large square; Bob walks a stripe through the middle. Tests splitting one polygon into two pieces.
3. **`triple`**: Alice and Carol claim adjacent squares; Bob claims a loop overlapping both. Tests multi-victim captures.
4. **`pause-far`**: Dave walks a loop, pauses, moves 1 km away, and walks another loop. Tests segmentation across pauses.

---

### Resetting Map & Data (`/dev/reset`)
Cleans up test data without corrupting the database:

- **Method**: `POST`
- **Path**: `/dev/reset`
- **Body**:
```json
{
  "scope": "all"
}
```
*(Soft-deletes all live territories through normal versioned state, allowing your mobile app's change feed to reflect removals immediately)*.

---

## 9. Complete API Reference Sheet

| Method | Endpoint | Auth | Idempotency Key? | Description |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/health` | None | No | Checks database connectivity & PostGIS version |
| `GET` | `/v1/players/me` | Bearer / Dev | No | Retrieves current player profile |
| `PATCH`| `/v1/players/me` | Bearer / Dev | No | Updates display name or avatar |
| `GET` | `/v1/players/:id` | Bearer / Dev | No | Public profile of any player |
| `GET` | `/v1/players/:id/stats` | Bearer / Dev | No | Lifetime statistics of any player |
| `GET` | `/v1/players/me/activities` | Bearer / Dev | No | Paginated activity history |
| `POST`| `/v1/activities/start` | Bearer / Dev | **Required** | Begins tracking walk/run session |
| `GET` | `/v1/activities/active` | Bearer / Dev | No | Fetches active, paused, or stale session |
| `GET` | `/v1/activities/:id` | Bearer / Dev | No | Fetches activity status & finish result |
| `POST`| `/v1/activities/:id/points` | Bearer / Dev | No | Uploads batch of GPS points ($\le 500$) |
| `POST`| `/v1/activities/:id/pause` | Bearer / Dev | **Required** | Pauses active session |
| `POST`| `/v1/activities/:id/resume`| Bearer / Dev | **Required** | Resumes paused session |
| `POST`| `/v1/activities/:id/finish`| Bearer / Dev | **Required** | Ends session & claims territory |
| `POST`| `/v1/activities/:id/abandon`| Bearer / Dev | **Required** | Discards session without claims |
| `GET` | `/v1/territories` | Public | No | Live GeoJSON polygons in bounding box (ETag supported) |
| `GET` | `/v1/territories/changes` | Public | No | Real-time incremental change feed (`since=version`) |
| `GET` | `/v1/leaderboards/:metric`| Bearer / Dev | No | Global rankings (`area-owned`, `area-covered`, `distance`) |
| `GET` | `/dev/test-users` | Dev Secret | No | Lists seeded test accounts |
| `POST`| `/dev/claim-shape` | Dev Secret | No | Instantly generates synthetic land claim |
| `POST`| `/dev/scenarios/:name` | Dev Secret | No | Runs battle test scenarios (`overlap`, `split`, etc.) |
| `POST`| `/dev/reset` | Dev Secret | No | Resets territories and test data |

---

## 10. Mobile Developer Golden Rules & Pitfalls

### 1. Sequence Numbers Start at 1
`seq` is an integer starting strictly at `1` (`seq: 1, 2, 3...`).
**Do NOT start at 0!** The backend validator strictly asserts `seq >= 1`. Submitting `0` causes an immediate `400 validation_error`.

### 2. Don't Invent UUIDs on Retries
When retrying `/v1/activities/{id}/finish` after a timeout or network interruption, **reuse the exact same `Idempotency-Key`**. Generating a new UUID on retry will create duplicate processing or return a `409 idempotency_conflict`.

### 3. Handle `409 points_missing` Gracefully
If you call `/finish` and receive:
```json
{ "error": { "code": "points_missing", "details": { "missing_from": 45 } } }
```
Your local queue dropped packets. Simply upload buffered points starting from `seq = 45`, and call `/finish` again.

### 4. Color-Coding Territories on the Map
Every polygon in `GET /v1/territories` includes `owner_id` and `owner_name`:
- If `owner_id == my_player_id`: Render in your primary brand color (e.g. bright blue or green, fill opacity 0.45).
- If `owner_id != my_player_id`: Generate a deterministic color using the hash of `owner_id` (e.g. red, purple, orange) so each rival player has a consistent visual identity on the map.

### 5. Never Draw Across a Pause Gap
If the user paused, moved to another park, and resumed, the server will split the route into segments. Do **not** connect the last point before pause to the first point after resume on your polyline layer!

### 6. Background Location Best Practices
- Filter out points with GPS accuracy $> 30\text{ metres}$ before drawing on the phone screen.
- Buffer points in local storage (SQLite, Realm, or Isar) so points are never lost if the phone enters a tunnel or temporary offline zone.
- Flush points in batches of 10 to 50 points to save mobile battery life.

---
*Territory Game Backend — OpenAPI Specification v1.1.0 Compatible*
