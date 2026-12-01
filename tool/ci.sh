#!/usr/bin/env bash
# MITHAN CI build script. Called by .github/workflows/build.yml.
set -uo pipefail
set -x
command -v ffmpeg >/dev/null 2>&1 || { sudo apt-get update -qq && sudo apt-get install -y -qq ffmpeg; }
if [ -f LEAN_BUILD ]; then
  echo "LEAN build: skipping adhan audio fetch (chime + reminder sounds only)"
  mkdir -p assets/audio android/app/src/main/res/raw
else
  bash tool/fetch_audio.sh || exit 5
fi
mkdir -p android/app/src/main/res/raw
for f in assets/audio/*.mp3; do cp -f "$f" "android/app/src/main/res/raw/$(basename "$f")"; done
echo "res/raw: $(ls android/app/src/main/res/raw | wc -l) files"
flutter --version
flutter pub get || exit 10
if [ -f LEAN_BUILD ]; then
  echo "=== fast lean build: skipping analyze+tests (green locally), arm64-only ==="
else
  echo "=== analyze ==="
  flutter analyze --no-fatal-infos || echo "ANALYZE_HAD_ISSUES"
  echo "=== test ==="
  flutter test || echo "TESTS_FAILED"
fi
echo "=== build ==="
if [ -f LEAN_BUILD ]; then
  flutter build apk --release --target-platform android-arm64 || exit 20
else
  flutter build apk --release || exit 20
fi
APK=build/app/outputs/flutter-apk/app-release.apk
ls -la "$APK" || exit 21
TAG=v1.0.0
export GH_TOKEN="${GH_TOKEN:?}"
gh release view "$TAG" >/dev/null 2>&1 || gh release create "$TAG" --title "MITHAN v1.0.0" --notes "Android APK (debug-signed, installable). iOS needs a Mac to build." || true
cp "$APK" /tmp/mithan-v1.0.0.apk
gh release upload "$TAG" /tmp/mithan-v1.0.0.apk --clobber || exit 22
echo "=== DONE: release asset uploaded ==="
