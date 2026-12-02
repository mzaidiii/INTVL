# INTVL Territory Game - Complete 5-Phase API Integration Plan

> **Document Version**: 1.0.0  
> **Target API Specification**: Territory Game Backend OpenAPI v1.1.0 (`FRONTEND_INTEGRATION_MANUAL.md`)  
> **Base URL**: `https://territory-backend-jl8h.onrender.com`  
> **Client Version**: `1.0.0`

---

## Executive Summary & Current Gap Assessment

| Phase | Functional Scope | Total APIs | Implemented | Gaps / Missing | Priority |
| :--- | :--- | :---: | :---: | :--- | :---: |
| **Phase 1** | Auth, Dev Secrets & Seeded Test Users | 1 | 0 | `X-Dev-Secret` missing; seeded player presets missing | **P0** |
| **Phase 2** | Activity Lifecycle (Pause, Resume, Dwell/Stale) | 4 | 0 | `/pause`, `/resume` missing; idle/dwell detection missing; recovery status incomplete | **P0** |
| **Phase 3** | Public Profiles & Social Player Inspection | 2 | 1 | `GET /v1/players/:id` missing; stats inspection locked to self | **P1** |
| **Phase 4** | Dev Tools Suite & Battle Simulation APIs | 4 | 0 | `/dev/test-users`, `/dev/claim-shape`, `/dev/scenarios/*`, `/dev/reset` missing | **P1** |
| **Phase 5** | Conquest Feedback, Warnings & Edge-Case Polish | 0 (UI) | 0 | Capture banners, warning toasts, and gap break polylines missing | **P2** |

---

## Architecture Diagram: Target Integration Flow

```mermaid
flowchart TD
    subgraph Phase1["Phase 1: Auth & Headers"]
        A1["AuthInterceptor"] -->|Injects| A2["X-Dev-Player & X-Dev-Secret"]
        A3["PreferencesService"] -->|Seeds| A4["Alice, Bob, Carol, Dave, Erin"]
    end

    subgraph Phase2["Phase 2: Activity Lifecycle"]
        B1["POST /v1/activities/start"] --> B2["Streaming Points"]
        B2 -->|POST .../pause| B3["Activity Paused"]
        B3 -->|POST .../resume| B2
        B2 -->|Dwell >= 10m| B4["Idle Warning Banner (auto_end_in_s)"]
        B2 -->|Dwell >= 20m / Stale| B5["Stale Dialog (Finish / Abandon)"]
        B2 -->|POST .../finish| B6["Validate Claims"]
    end

    subgraph Phase3["Phase 3: Social & Inspection"]
        C1["Leaderboard Entry / Map Sheet"] -->|Tap Athlete| C2["GET /v1/players/:id"]
        C2 --> C3["GET /v1/players/:id/stats"]
        C3 --> C4["Public Profile Bottom Sheet"]
    end

    subgraph Phase4["Phase 4: Dev Simulation Suite"]
        D1["Dev Tools Drawer"] --> D2["POST /dev/claim-shape"]
        D1 --> D3["POST /dev/scenarios/:name"]
        D1 --> D4["POST /dev/reset"]
        D1 --> D5["GET /dev/test-users"]
    end

    subgraph Phase5["Phase 5: Conquest & Warnings"]
        B6 -->|territories_affected > 0| E1["Capture Celebration Banner"]
        B6 -->|warnings: gap_break / dwell_collapsed| E2["Warning Toasts"]
        B6 -->|result: rejected| E3["User-Friendly Rejection Modal"]
    end
```

---

# Phase 1: Authentication, Dev Secrets & Seeded Test Users

### 1.1 Objectives
1. Provide valid authentication for staging and dev testing without requiring Firebase setup on every test device.
2. Inject `X-Dev-Secret` alongside `X-Dev-Player` on all staging/dev requests.
3. Replace hardcoded test nicknames with the 5 authoritative seeded players specified in the integration manual.

### 1.2 Target API & Header Contracts
- **Header**: `X-Dev-Secret: <DEV_TOOLS_SECRET>` (Default staging secret configured on the server)
- **Header**: `X-Dev-Player: <player_name>`
- **Seeded Test Players Reference**:

| Player Name | Stable UUID | Display Name |
| :--- | :--- | :--- |
| `alice` | `00000000-0000-4000-8000-000000000001` | Alice |
| `bob` | `00000000-0000-4000-8000-000000000002` | Bob |
| `carol` | `00000000-0000-4000-8000-000000000003` | Carol |
| `dave` | `00000000-0000-4000-8000-000000000004` | Dave |
| `erin` | `00000000-0000-4000-8000-000000000005` | Erin |

### 1.3 Implementation Steps

#### Step 1.1: Update Constants
- **File**: `lib/core/constants/api_constants.dart`
  ```dart
  static const String headerDevSecret = 'X-Dev-Secret';
  static const String defaultDevSecret = 'territory-dev-secret-2026'; // Configurable via environment/settings
  static const String defaultDevPlayer = 'alice';
  ```
- **File**: `lib/core/constants/app_constants.dart`
  - Add `List<TestPlayer> seededPlayers` with their fixed UUIDs and names.

#### Step 1.2: Update Storage & Preferences
- **File**: `lib/core/storage/preferences_service.dart`
  - Add `String getDevSecret()` and `Future<bool> setDevSecret(String secret)`.
  - Default `getDevPlayerName()` to `'alice'`.

#### Step 1.3: Update Auth Interceptor
- **File**: `lib/core/network/api_interceptors.dart`
  ```dart
  // In development mode, supply X-Dev-Player and X-Dev-Secret headers
  final devPlayer = _preferencesService.getDevPlayerName();
  final devSecret = _preferencesService.getDevSecret();
  if (devPlayer.isNotEmpty) {
    options.headers[ApiConstants.headerDevPlayer] = devPlayer;
  }
  if (devSecret.isNotEmpty) {
    options.headers[ApiConstants.headerDevSecret] = devSecret;
  }
  ```

#### Step 1.4: Update Dev Player Switcher UI
- **File**: `lib/features/settings/presentation/screens/settings_screen.dart`
  - Redesign `_showSwitchDevPlayerDialog`:
    - Display one-tap quick-selection chips for `Alice`, `Bob`, `Carol`, `Dave`, and `Erin`.
    - Allow entering a custom nickname or custom dev secret if needed.
    - When switched, invalidate and refresh profile, stats, history, and map viewport.

---

# Phase 2: Activity Lifecycle Completion (Pause, Resume, Dwell & Inactivity)

### 2.1 Objectives
1. Implement `POST /v1/activities/:id/pause` to allow pausing without dropping late buffered GPS points.
2. Implement `POST /v1/activities/:id/resume` to resume tracking and handle pause-relocation gap splits.
3. Support Phase 4 dwell time detection (`idle_for_s`, `auto_end_in_s`) with UI warning countdowns.
4. Enhance `GET /v1/activities/active` startup recovery to handle `paused` and `stale` states.

### 2.2 Target API Contracts

#### A. Pause Session
- **Method**: `POST`
- **Path**: `/v1/activities/{id}/pause`
- **Headers**: `Idempotency-Key: <UUID>`
- **Request Body**:
  ```json
  {
    "last_seq": 85
  }
  ```
- **Response `200 OK`**:
  ```json
  {
    "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
    "status": "paused",
    "paused_at": "2026-11-26T07:00:00.000Z",
    "auto_end_at": "2026-11-26T07:30:00.000Z"
  }
  ```

#### B. Resume Session
- **Method**: `POST`
- **Path**: `/v1/activities/{id}/resume`
- **Headers**: `Idempotency-Key: <UUID>`
- **Response `200 OK`**:
  ```json
  {
    "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
    "status": "active"
  }
  ```

#### C. Points Stream Response Contract (Phase 4 Dwell Fields)
- **Method**: `POST`
- **Path**: `/v1/activities/{id}/points`
- **Response `202 Accepted`**:
  ```json
  {
    "accepted": 5,
    "last_seq": 5,
    "status": "active",
    "end_reason": null,
    "idle_for_s": 620,
    "auto_end_in_s": 580
  }
  ```

#### D. Active Activity Check Contract (Phase 1 Recovery)
- **Method**: `GET`
- **Path**: `/v1/activities/active`
- **Response `200 OK`**:
  ```json
  {
    "activity_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
    "activity_type": "walk",
    "status": "active | paused | stale",
    "started_at": "2026-11-26T06:00:00.000Z",
    "last_point_at": "2026-11-26T06:14:30.000Z",
    "last_seq": 88,
    "paused_at": "2026-11-26T07:00:00.000Z",
    "auto_end_at": "2026-11-26T07:30:00.000Z",
    "ended_at": null,
    "end_reason": "idle_timeout | pause_timeout | null"
  }
  ```

### 2.3 Implementation Steps

#### Step 2.1: Extend Data Models & Enums
- **File**: `lib/features/activity/domain/entities/activity.dart`
  - Update `enum ActivityStatus`: add `paused` and `stale`.
  - Add helper getters: `isPaused`, `isStale`, `isActive`.
- **File**: `lib/features/activity/data/models/active_activity_response.dart`
  - Add fields: `DateTime? pausedAt`, `DateTime? autoEndAt`, `DateTime? endedAt`, `String? endReason`.
- **File**: `lib/features/activity/data/models/activity_points_response.dart`
  - Add fields: `String status`, `int? idleForS`, `int? autoEndInS`, `String? endReason`.
- **New File**: `lib/features/activity/data/models/activity_pause_response.dart`
  - Model for response containing `activityId`, `status`, `pausedAt`, `autoEndAt`.

#### Step 2.2: Update Activity Remote Data Source & Repository
- **File**: `lib/core/constants/api_constants.dart`
  ```dart
  static String activityPause(String id) => '/v1/activities/$id/pause';
  static String activityResume(String id) => '/v1/activities/$id/resume';
  ```
- **File**: `lib/features/activity/data/datasources/activity_remote_datasource.dart`
  - Add `Future<ActivityPauseResponse> pauseActivity({required String activityId, required int lastSeq, required String idempotencyKey})`
  - Add `Future<bool> resumeActivity({required String activityId, required String idempotencyKey})`
- **File**: `lib/features/activity/data/repositories/activity_repository_impl.dart`
  - Expose pause and resume methods with exception mapping.

#### Step 2.3: Update Activity Tracking Provider & State
- **File**: `lib/features/activity/presentation/providers/activity_tracking_state.dart`
  - Add state fields:
    - `int? idleForS`
    - `int? autoEndInS`
    - `String? endReason`
    - `bool isPaused`
- **File**: `lib/features/activity/presentation/providers/activity_tracking_provider.dart`
  - Implement `pauseActivity()`:
    1. Send remaining local buffered points ($\le \text{last\_seq}$).
    2. Stop GPS recording stream.
    3. Call `POST /v1/activities/:id/pause` with unique `Idempotency-Key`.
    4. Transition state to `ActivityStatus.paused`.
  - Implement `resumeActivity()`:
    1. Call `POST /v1/activities/:id/resume` with unique `Idempotency-Key`.
    2. Re-initialize GPS tracker at `currentSeq = lastSeq + 1`.
    3. Transition state to `ActivityStatus.active`.
  - Listen to points upload response:
    - If `idleForS >= 600`, update `autoEndInS` to drive the countdown banner.
    - If `status == 'stale'`, trigger stale recovery flow.

#### Step 2.4: Update Startup Recovery Logic
- **File**: `lib/features/activity/services/activity_recovery_service.dart`
  - Handle `remoteActivity.status == 'paused'`:
    - Restore session in paused UI state, with "Resume Walk" button enabled.
  - Handle `remoteActivity.status == 'stale'`:
    - Restore session in stale state and prompt player:
      - **Finish & Claim** (`finishActivity()`)
      - **Discard Walk** (`abandonActivity()`)

#### Step 2.5: UI Controls & Inactivity Banners
- **File**: `lib/features/activity/presentation/widgets/activity_controls.dart`
  - Transform bottom controls:
    - If `active`: Show **Pause** (amber/outline) and **Finish** (green/filled).
    - If `paused`: Show **Resume** (green/filled) and **Abandon** (red/outline).
- **File**: `lib/features/activity/presentation/screens/active_activity_screen.dart`
  - Add `IdleCountdownBanner`:
    - Displays when `autoEndInS != null`: *"Still there? Session will end in {mm:ss} due to inactivity."*
  - Add `StaleSessionDialog`:
    - Shown automatically when session has timed out.

---

# Phase 3: Public Profiles & Social Player Inspection

### 3.1 Objectives
1. Implement `GET /v1/players/:id` to retrieve any player's public profile.
2. Allow inspecting public lifetime statistics (`GET /v1/players/:id/stats`) for rival players.
3. Enable tapping on any player in the Leaderboard or Map Territory Sheet to inspect their profile.

### 3.2 Target API Contracts

#### A. Get Public Player Profile
- **Method**: `GET`
- **Path**: `/v1/players/{id}`
- **Auth**: Bearer or Dev headers
- **Response `200 OK`**:
  ```json
  {
    "player_id": "00000000-0000-4000-8000-000000000002",
    "display_name": "Bob",
    "avatar_url": "https://example.com/avatar2.png",
    "created_at": "2026-11-20T10:00:00.000Z"
  }
  ```

#### B. Get Public Player Stats
- **Method**: `GET`
- **Path**: `/v1/players/{id}/stats`
- **Auth**: Bearer or Dev headers
- **Response `200 OK`**:
  ```json
  {
    "player_id": "00000000-0000-4000-8000-000000000002",
    "owned_area_m2": 31500.0,
    "covered_area_m2": 72400.0,
    "distance_m": 24500.0,
    "territory_count": 8
  }
  ```

### 3.3 Implementation Steps

#### Step 3.1: Add API Constants & Datasource Methods
- **File**: `lib/core/constants/api_constants.dart`
  ```dart
  static String playerProfile(String id) => '/v1/players/$id';
  ```
- **File**: `lib/features/profile/data/datasources/profile_remote_datasource.dart`
  - Add `Future<PlayerModel> getPlayerProfile(String playerId);`
  - Implementation calls `GET /v1/players/$playerId`.
- **File**: `lib/features/profile/domain/repositories/profile_repository.dart`
  - Add `Future<PlayerModel> getPlayerProfile(String playerId);`

#### Step 3.2: Create Public Profile Provider & Sheet
- **New File**: `lib/features/profile/presentation/providers/public_profile_provider.dart`
  - Family provider: `publicProfileProvider(String playerId)` fetches profile and stats in parallel using `Future.wait`.
- **New File**: `lib/features/profile/presentation/widgets/public_profile_bottom_sheet.dart`
  - Bottom sheet showing:
    - Player Avatar, Display Name, and "Member Since" date.
    - 4-stat grid: **Land Owned (m²)**, **Territories Count**, **Ground Covered (m²)**, **Total Distance (km)**.
    - Deterministic player color badge matching the map polygon color.

#### Step 3.3: Wire Interactions to Open Public Profile
- **File**: `lib/features/leaderboard/presentation/widgets/leaderboard_entry_tile.dart`
  - Wrap tile in `InkWell`: on tap, trigger `showModalBottomSheet` with `PublicProfileBottomSheet(playerId: entry.playerId)`.
- **File**: `lib/features/map/presentation/widgets/territory_info_sheet.dart`
  - Make rival owner name clickable to open `PublicProfileBottomSheet(playerId: territory.properties.ownerId)`.

---

# Phase 4: Developer Tools Suite & Battle Simulation APIs

### 4.1 Objectives
1. Provide mobile developers and QA testers with an in-app Simulation & Admin Drawer.
2. Integrate all 4 `/dev/*` backend test endpoints to simulate territory capture without walking outside.

### 4.2 Target API Contracts

All dev endpoints require:
```http
X-Dev-Secret: <DEV_TOOLS_SECRET>
```

#### A. Seeded Test Users
- **Method**: `GET`
- **Path**: `/dev/test-users`
- **Response `200 OK`**:
  ```json
  [
    { "name": "alice", "player_id": "00000000-0000-4000-8000-000000000001", "display_name": "Alice" },
    { "name": "bob", "player_id": "00000000-0000-4000-8000-000000000002", "display_name": "Bob" }
  ]
  ```

#### B. Instant Synthetic Shape Claim
- **Method**: `POST`
- **Path**: `/dev/claim-shape`
- **Body**:
  ```json
  {
    "player": "bob",
    "activity_type": "walk",
    "shape": "circle | square | polygon",
    "center": { "lat": 12.9716, "lng": 77.5946 },
    "size_m": 100
  }
  ```

#### C. Automated Battle Scenarios
- **Method**: `POST`
- **Path**: `/dev/scenarios/{name}`
- **Valid Scenario Names**:
  - `overlap`: Alice claims a square; Bob claims a square overlapping half. Tests capture.
  - `split`: Alice claims a square; Bob cuts through the middle. Tests polygon bisecting.
  - `triple`: Alice and Carol claim adjacent squares; Bob overlaps both. Tests multi-victim capture.
  - `pause-far`: Dave walks a loop, pauses, relocates 1km away, walks second loop. Tests segmentation.
- **Body**:
  ```json
  {
    "center": { "lat": 12.9716, "lng": 77.5946 },
    "size_m": 80
  }
  ```

#### D. Reset Map & Data
- **Method**: `POST`
- **Path**: `/dev/reset`
- **Body**:
  ```json
  {
    "scope": "all"
  }
  ```

### 4.3 Implementation Steps

#### Step 4.1: Dev Feature Architecture
- Create directory structure: `lib/features/dev/`
  - `data/datasources/dev_remote_datasource.dart`
  - `data/repositories/dev_repository_impl.dart`
  - `domain/repositories/dev_repository.dart`
  - `presentation/providers/dev_tools_provider.dart`
  - `presentation/screens/dev_tools_sheet.dart`

#### Step 4.2: Add Dev Endpoints to Constants
- **File**: `lib/core/constants/api_constants.dart`
  ```dart
  static const String devTestUsers = '/dev/test-users';
  static const String devClaimShape = '/dev/claim-shape';
  static String devScenario(String name) => '/dev/scenarios/$name';
  static const String devReset = '/dev/reset';
  ```

#### Step 4.3: Implement Dev Remote DataSource
- Implement methods in `DevRemoteDataSourceImpl` using `ApiClient`:
  - `getTestUsers()`
  - `claimShape({required String player, required String shape, required double lat, required double lng, required double sizeM})`
  - `runScenario({required String scenarioName, required double lat, required double lng, required double sizeM})`
  - `resetMap({String scope = 'all'})`

#### Step 4.4: Build Dev Tools Modal Sheet
- Add a floating debug badge / settings option to trigger `DevToolsSheet`:
  - **Account Switcher**: Instant one-tap button row: `[Alice] [Bob] [Carol] [Dave] [Erin]`.
  - **Quick Scenarios**: Dropdown for `overlap`, `split`, `triple`, `pause-far` centered on the user's current GPS position or current map viewport center.
  - **Instant Shape Claim**: Choose player, radius (50m, 100m, 200m), and spawn a polygon.
  - **Wipe Test Map (`/dev/reset`)**: Clears test data and refreshes local Mapbox polygons immediately via change feed.

---

# Phase 5: Feedback, Celebrations & Edge-Case Polish

### 5.1 Objectives
1. Celebrate land captures when `territories_affected` is returned in `finishActivity`.
2. Surface backend loop validation warnings to users.
3. Provide human-friendly explanations for rejected loop submissions.
4. Prevent map polylines from incorrectly connecting across pause relocation gaps.

### 5.2 Target Contracts & Behaviors

#### A. Territory Conquest Banner
When `POST /v1/activities/:id/finish` returns:
```json
"territories_affected": [
  { "owner_id": "...", "area_lost_m2": 1250.0 }
]
```
- If `territories_affected.isNotEmpty`:
  - Calculate total captured area: $\sum \text{area\_lost\_m2}$.
  - Display full-screen celebration card: *"Conquest! You captured 1,250 m² from rival players!"*

#### B. Backend Warning Notices
When `warnings` array contains:
- `dwell_collapsed`: *"Time spent standing still was filtered out of your route."*
- `gap_break`: *"Part of your route wasn't counted because you relocated while paused."*

#### C. Loop Rejection Dictionary
Map all backend `reject_reason` codes to clear athlete-facing guidance:

| `reject_reason` Code | User Dialog Message |
| :--- | :--- |
| `not_closed_loop` | *"Your path did not form a closed loop. Return to your starting point within 25 metres to claim land."* |
| `area_too_small` | *"The enclosed area is smaller than the 150 m² minimum."* |
| `loop_too_thin` | *"The path was too narrow or walked out-and-back along the same street."* |
| `path_too_short` | *"Loop distance was under 50 metres."* |
| `too_few_points` | *"Not enough valid GPS coordinates recorded."* |
| `teleport_detected` | *"Unnatural GPS jump detected. Land claims require continuous movement."* |
| `implausible_speed` | *"Speed exceeded human walking/running limits (max 20 km/h walk, 30 km/h run)."* |
| `integrity_check_failed` | *"Device security verification failed."* |
| `duplicate_submission` | *"This track has already been submitted."* |

#### D. Never Connect Across Pause Gaps
- **File**: `lib/features/activity/presentation/widgets/activity_route_overlay.dart`
  - If a pause occurred and location resumed $> 50\text{ m}$ away (`RESUME_NEAR_M`), do **not** draw a continuous line between the pre-pause coordinate and post-pause coordinate. Render as two distinct polyline segments.

---

## Complete Verification & Testing Checklist

- [ ] **Phase 1 Verification**:
  - [ ] Check outgoing HTTP headers in debug log: verify both `X-Dev-Player` and `X-Dev-Secret` are present.
  - [ ] Switch active player from Alice to Bob in Settings: verify active profile and stats refresh to Bob.
- [ ] **Phase 2 Verification**:
  - [ ] Start an activity, walk 20m, tap **Pause**: verify state becomes `paused` and GPS stream pauses.
  - [ ] Tap **Resume**: verify state becomes `active` and next point starts Contiguous sequence (`last_seq + 1`).
  - [ ] Close app while paused and reopen: verify app recovers into paused state with Resume option.
  - [ ] Simulate 10-minute idle: verify idle warning countdown banner appears with `auto_end_in_s`.
- [ ] **Phase 3 Verification**:
  - [ ] Open Leaderboards, tap on rival player: verify public profile bottom sheet opens with correct stats.
  - [ ] Tap territory polygon on map, tap rival owner name: verify public profile bottom sheet opens.
- [ ] **Phase 4 Verification**:
  - [ ] Open Dev Tools drawer, click "Run Scenario: Overlap": verify territories appear immediately on Mapbox map.
  - [ ] Tap "Reset Map": verify all test polygons disappear cleanly via change feed.
- [ ] **Phase 5 Verification**:
  - [ ] Complete a walk overlapping a rival square: verify celebration conquest banner displays captured m².
  - [ ] Walk an unclosed line and finish: verify rejection modal explains `not_closed_loop` cleanly.
