#!/usr/bin/env bash
# Sadaqa CI build script. Called by .github/workflows/build.yml.
set -uo pipefail
set -x

# --- fixed release signing key (GitHub secrets). Never sign a release with a random debug key. ---
if [ -z "${SADAQA_KEYSTORE_B64:-}" ] || [ -z "${SADAQA_KEYSTORE_PASS:-}" ]; then
  echo "FATAL: signing secrets missing"; exit 30
fi
KS="${RUNNER_TEMP:-/tmp}/sadaqa-release.jks"
echo "$SADAQA_KEYSTORE_B64" | base64 -d > "$KS"
export SADAQA_KS_PATH="$KS" SADAQA_KS_PASS="$SADAQA_KEYSTORE_PASS"

command -v ffmpeg >/dev/null 2>&1 || { sudo apt-get update -qq && sudo apt-get install -y -qq ffmpeg; }
bash tool/fetch_audio.sh || exit 5
mkdir -p android/app/src/main/res/raw
for f in assets/audio/*.mp3; do cp -f "$f" "android/app/src/main/res/raw/$(basename "$f")"; done
echo "res/raw: $(ls android/app/src/main/res/raw | wc -l) files"
flutter --version
flutter pub get || exit 10
echo "=== analyze ==="
flutter analyze --no-fatal-infos || echo "ANALYZE_HAD_ISSUES"
echo "=== test ==="
flutter test || echo "TESTS_FAILED"
echo "=== build ==="
flutter build apk --release --target-platform android-arm,android-arm64 || exit 20
APK=build/app/outputs/flutter-apk/app-release.apk
ls -la "$APK" || exit 21

# --- verify the APK carries the pinned signing certificate ---
APKSIGNER="$(ls "${ANDROID_HOME:-/usr/local/lib/android/sdk}"/build-tools/*/apksigner 2>/dev/null | tail -1)"
[ -n "$APKSIGNER" ] || APKSIGNER="$(find / -name apksigner -type f 2>/dev/null | head -1)"
GOT="$("$APKSIGNER" verify --print-certs "$APK" | grep 'certificate SHA-256 digest' | head -1 | awk '{print $NF}')"
WANT="$(cat tool/signing_cert.sha256)"
echo "signing cert: got=$GOT want=$WANT"
[ "$GOT" = "$WANT" ] || { echo "FATAL: APK is not signed with the pinned key"; exit 31; }

TAG=v1.0.0
export GH_TOKEN="${GH_TOKEN:?}"
gh release view "$TAG" >/dev/null 2>&1 || gh release create "$TAG" --title "Sadaqa" --notes "Android APK" || true
VNAME="$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')"
VCODE="$(grep '^version:' pubspec.yaml | sed 's/.*+//')"
cp "$APK" /tmp/mithan-v1.0.0.apk
SIZE="$(stat -c %s /tmp/mithan-v1.0.0.apk)"
SHA="$(sha256sum /tmp/mithan-v1.0.0.apk | awk '{print $1}')"
python3 tool/make_version_json.py "$VCODE" "$VNAME" "$SIZE" "$SHA" /tmp/version.json || exit 24
gh release upload "$TAG" /tmp/mithan-v1.0.0.apk --clobber || exit 22
gh release upload "$TAG" /tmp/version.json --clobber || exit 23
echo "=== DONE: release asset uploaded (versionCode $VCODE) ==="
