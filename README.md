# INTVL — Territory Conquest Fitness

INTVL is a location-based fitness application where players walk or run in the real world to record routes, close loops, claim geographical territories, and compete on leaderboards.

---

## Features

- **Interactive Mapbox Vector Map:** Powered by `mapbox_maps_flutter` with smooth pan, zoom, rotation, and light/dark theme switching (`MapboxStyles.LIGHT` / `MapboxStyles.DARK`).
- **Live Territory Visualization & Selection:** GPU-accelerated GeoJSON polygon/multipolygon rendering with deterministic per-player colors, viewport debouncing, ETag (`304 Not Modified`) caching, and tap-to-inspect territory details.
- **Background GPS Activity Tracking:** Foreground/background location tracking via `geolocator` (`AndroidSettings` foreground service on Android, `AppleSettings` background updates on iOS) with local SQLite persistence and crash recovery.
- **Territory Capture & Async Processing:** Submits completed routes to the backend, applies delta territory updates, and polls/recovers asynchronous claims.
- **History, Stats & Leaderboards:** Activity history, player area/distance metrics, trend charts, and competitive leaderboards.

---

## Quick Start (Local Development)

### 1. Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.13.5`)
- A **Mapbox Public Access Token** (`pk.*`) from [Mapbox Account Tokens](https://account.mapbox.com/access-tokens/)

### 2. Configure Mapbox Token
Copy the example environment file and add your Mapbox public token:
```bash
cp .env.example.json .env.json
```
Edit `.env.json`:
```json
{
  "MAPBOX_ACCESS_TOKEN": "pk.eyJ1..."
}
```
> `.env.json` is listed in `.gitignore` and bundled as a Flutter asset at build time. `MapboxConfig` checks `--dart-define=MAPBOX_ACCESS_TOKEN=...` first and falls back to `.env.json`, so no extra CLI flags are required.

### 3. Install Dependencies & Run
```bash
flutter pub get
flutter run
```

---

## Building for TestFlight (iOS IPA on macOS)

1. Ensure `.env.json` exists in the project root with your `pk.*` Mapbox token.
2. Fetch dependencies and open the Xcode workspace:
   ```bash
   flutter pub get
   open ios/Runner.xcworkspace
   ```
3. In Xcode (**Runner → Signing & Capabilities**):
   - Enable **Automatically manage signing** and select your **Apple Developer Team**.
   - Change **Bundle Identifier** from `com.example.intvl` to your unique reverse-domain ID (e.g., `com.yourcompany.intvl`).
4. Build the release IPA:
   ```bash
   bash scripts/build_ipa.sh
   ```
5. Upload `build/ios/ipa/intvl.ipa` to App Store Connect / TestFlight via **Apple Transporter** or **Xcode Organizer**.

---

## Platform Configuration

- **iOS (`ios/Runner/Info.plist`):** Configured with `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription`, `UIBackgroundModes` (`location`), and `ITSAppUsesNonExemptEncryption` (`false`). Minimum deployment target: iOS `15.0`.
- **Android (`android/app/src/main/AndroidManifest.xml`):** Configured with `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, `WAKE_LOCK`, and `GeolocatorLocationService`.

---

## Quality Checks

```bash
flutter analyze
flutter test
```
