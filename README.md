# INTVL — Territory Conquest Fitness

INTVL is a territory-based mobile fitness application where users walk or run in the real physical world to close loops, claim geographical land areas, and compete with other players.

---

## Phase 2: Mapbox Integration & Live Territory Visualization

Phase 2 replaces the static placeholder on the Home Screen with an interactive Mapbox vector map powered by real territory polygons from our backend.

### Key Features
- **Interactive Mapbox Vector Map**: Powered by `mapbox_maps_flutter` with smooth zoom, pan, and rotation gestures.
- **Dynamic Theme Styles**: Automatically transitions between Mapbox Light (`mapbox://styles/mapbox/light-v11`) in light mode and Mapbox Dark (`mapbox://styles/mapbox/dark-v11`) in dark mode, restoring territory layers upon reload.
- **Deterministic Territory Styling**:
  - **Current Player's Territory**: Styled in INTVL's signature primary green (`#00E676`) with distinct outline.
  - **Other Players' Territories**: Deterministically hashed by `owner_id` into distinct, non-green high-contrast hues that remain visually stable across builds and reloads.
- **GeoJSON Polygon & MultiPolygon Support**: Correctly renders complex single and multipolygon geometries using GPU-accelerated Fill and Line layers.
- **Territory Selection**: Tap any polygon to inspect owner name, ownership status, formatted area (m² / km²), and territory ID. Tapping outside clears selection.
- **Viewport Debouncing & Bounding Box Queries**: Camera movements debounce requests by 300ms before querying `GET /v1/territories?bbox=minLng,minLat,maxLng,maxLat&zoom=15`.
- **ETag & HTTP 304 Caching**: Viewports validate ETags (`If-None-Match`). On `304 Not Modified`, existing polygons are retained with zero payload transferred.
- **Foreground Location Services**: Uses `geolocator` to request foreground location permissions, show current position on map with Mapbox location puck, and recenter the camera.
- **Secure Build-Time Configuration**: Mapbox access tokens are supplied via compile-time `--dart-define` and never hardcoded. Missing tokens display an informative guide card instead of crashing.
- **Strict Scope Separation**: Start Run / Walk button is clearly indicated as a Phase 3 feature. No tracking streams or activity APIs are invoked in Phase 2.

---

## Running the Application

### 1. Configure Mapbox Access Token
Obtain a public access token from [Mapbox Account Tokens](https://account.mapbox.com/access-tokens/).

Run the application with the build-time environment variable:
```bash
flutter run --dart-define=MAPBOX_ACCESS_TOKEN=YOUR_MAPBOX_ACCESS_TOKEN
```

For release builds:
```bash
flutter build apk --dart-define=MAPBOX_ACCESS_TOKEN=YOUR_MAPBOX_ACCESS_TOKEN
flutter build ipa --dart-define=MAPBOX_ACCESS_TOKEN=YOUR_MAPBOX_ACCESS_TOKEN
```

If the application is run without a token, a user-friendly setup card is displayed on the map viewport detailing how to supply the token, rather than crashing.

### 2. Development Authentication Header
In development and staging, requests identify the player using the `X-Dev-Player` header (configurable in the in-app Settings screen). The default nickname is `zaidi`.

---

## Platform Permissions Setup

### Android (`android/app/src/main/AndroidManifest.xml`)
Configured with foreground and background location permissions, foreground service declarations, and notification capabilities:
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.WAKE_LOCK" />

<!-- Foreground Location Service declaration for Android 14+ -->
<service
    android:name="com.baseflow.geolocator.GeolocatorLocationService"
    android:enabled="true"
    android:exported="false"
    android:foregroundServiceType="location" />
```

### iOS (`ios/Runner/Info.plist`)
Configured with foreground and background location permissions and background modes:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>INTVL requires your location to display your position on the live territory map and record your route.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>INTVL needs background location access to continue tracking your walk or run and conquer territories when your screen is locked or the app is minimized.</string>
<key>UIBackgroundModes</key>
<array>
    <string>location</string>
</array>
```

---

## Phase 3: Live Activity Tracking & Territory Capture

Phase 3 activates the live activity tracking engine, background location services, durable local SQLite queue persistence, batch GPS synchronization, live polyline visualization on Mapbox, crash recovery, and final activity validation and territory capture.

### Key Features
- **Activity Selection**: Modal sheet allowing users to select Walking (up to 20 km/h) or Running (up to 30 km/h) with pre-flight GPS & location permission checks.
- **Activity Start (`POST /v1/activities/start`)**: Generates unique UUID v4 `Idempotency-Key`, initializes durable local state, and starts native GPS collection.
- **Continuous Live GPS Tracking**:
  - Validates accuracy <= 30m (`ACCURACY_MAX_M`).
  - Speed ceiling verification (Walk: 20 km/h, Run: 30 km/h).
  - Geodetic distance accumulation using `Geolocator.distanceBetween`.
  - 1-based sequential sequence numbering (1, 2, 3...).
- **Background Location Tracking**:
  - **Android**: Foreground service with ongoing notification (`ForegroundNotificationConfig`), wake lock, and `foregroundServiceType="location"` for Android 14+.
  - **iOS**: CoreLocation background capability (`UIBackgroundModes: location`), `showsBackgroundLocationIndicator: true`, and `allowBackgroundLocationUpdates: true`.
- **Durable Local Persistence (SQLite)**:
  - Backed by `sqflite` (`intvl_activity.db`).
  - Stores active activity session, idempotency keys, and unbroken sequence point queue.
- **GPS Batch Synchronization (`POST /v1/activities/:id/points`)**:
  - Buffers points and flushes batches up to 500 points.
  - Maintains `last_seq` contiguous acknowledgement watermark.
  - Controlled retry with backoff on network failures.
- **Live Route Mapbox Visualization**:
  - Real-time GPU-rendered line layer (`ActivityRouteLayerManager`) displaying route polyline on top of Mapbox map with high contrast outline.
  - Automatically restores route polyline across style reloads and background transitions.
- **Finish Activity (`POST /v1/activities/:id/finish`)**:
  - Stops GPS collection, flushes pending point queue, and submits `expected_last_seq` with `Idempotency-Key`.
  - Automatically handles `HTTP 202 Accepted (processing)` with polling `GET /v1/activities/:id`.
  - Automatically handles `HTTP 409 Conflict (points_missing)` by re-transmitting missing sequence numbers.
  - Automatically handles `HTTP 503 Service Unavailable (busy)` with exponential backoff and identical idempotency key.
- **Abandon Activity (`POST /v1/activities/:id/abandon`)**:
  - Displays confirmation dialog warning user that no territory will be captured.
  - Calls backend with UUID idempotency key, stops tracking, and cleans active state.
- **Activity Result Screen**:
  - Displays validated, rejected, or flagged outcome.
  - Translates technical backend reject reasons (`not_closed_loop`, `area_too_small`, `loop_too_thin`, etc.) into clear, encouraging feedback.
  - Highlights newly captured land area, total distance, duration, and ground covered.
- **Crash Recovery (`GET /v1/activities/active`)**:
  - Reconciles local SQLite state with cloud on startup.
  - Prompts or restores active sessions with contiguous sequence synchronization.

---

## Backend Contract Gap Verification

As documented in the API specification:
- `GET /v1/territories` returns a pure GeoJSON `FeatureCollection` without a top-level global `version` property.
- `GET /v1/territories/changes?since={version}` requires an integer global `version` parameter.
- The `ETag` returned by `/territories` is an internal string hash (e.g., `W/"2184-1-0"`) and cannot be used as an integer `since` version.

**Phase 2 Resolution**: Viewport-based fetching and ETag caching (HTTP 304) are fully active. Delta synchronization (`syncDeltaChanges`) is isolated and prepared in `MapNotifier`, but disabled until an initial global version contract is exposed by the backend.

---

## Testing & Quality Assurance

Run static analysis:
```bash
flutter analyze
```

Run test suite:
```bash
flutter test
```
All 81 unit, integration, and widget tests pass.
#   I N T V L  
 