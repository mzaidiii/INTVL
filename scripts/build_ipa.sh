#!/usr/bin/env bash
set -euo pipefail

# Build a TestFlight/App Store-ready IPA on macOS.
# Usage:
#   1. Copy .env.example.json -> .env.json and set your Mapbox public token (pk.*), OR
#      export MAPBOX_ACCESS_TOKEN="pk.eyJ1..."
#   2. Ensure ios/Runner.xcodeproj has your real Bundle ID (not com.example.intvl)
#      and your Apple Development Team selected in Xcode Signing & Capabilities.
#   3. Run: bash scripts/build_ipa.sh

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if grep -q "com\.example\.intvl" ios/Runner.xcodeproj/project.pbxproj; then
  echo "WARNING: PRODUCT_BUNDLE_IDENTIFIER is still 'com.example.intvl'."
  echo "App Store Connect / TestFlight will reject 'com.example.*' bundle IDs."
  echo "Update Bundle Identifier in Xcode (Runner -> Signing & Capabilities) before uploading."
  echo ""
fi

DART_DEFINE_ARGS=()
if [[ -f ".env.json" ]]; then
  echo "Using Mapbox token from .env.json"
  DART_DEFINE_ARGS+=(--dart-define-from-file=.env.json)
elif [[ -n "${MAPBOX_ACCESS_TOKEN:-}" ]]; then
  echo "Using Mapbox token from MAPBOX_ACCESS_TOKEN environment variable"
  DART_DEFINE_ARGS+=(--dart-define="MAPBOX_ACCESS_TOKEN=${MAPBOX_ACCESS_TOKEN}")
else
  echo "ERROR: Missing Mapbox access token."
  echo "Create .env.json (copy from .env.example.json) or set MAPBOX_ACCESS_TOKEN."
  exit 1
fi

flutter pub get
flutter build ipa --release "${DART_DEFINE_ARGS[@]}"

echo ""
echo "IPA build complete! Find your .ipa in: build/ios/ipa/"
echo "Upload it to TestFlight via Apple Transporter or Xcode Organizer."
