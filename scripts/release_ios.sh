#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export PUB_CACHE=/Volumes/WorkDrive/Develop/_tools/pub-cache
export TMPDIR=/Volumes/WorkDrive/Develop/_tools/cache

EXTRA_DEFINES=()
if [[ -n "${SUPABASE_URL:-}" && -n "${SUPABASE_ANON_KEY:-}" ]]; then
  EXTRA_DEFINES+=(
    "--dart-define=SUPABASE_URL=${SUPABASE_URL}"
    "--dart-define=SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}"
  )
fi

flutter pub get
flutter analyze
flutter test
flutter build ipa --release ${EXTRA_DEFINES[@]+"${EXTRA_DEFINES[@]}"}

echo ""
echo "App Store IPA ready under:"
echo "  $(pwd)/build/ios/ipa/"
