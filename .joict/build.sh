#!/usr/bin/env bash
# build.sh <upstream checkout> <dist dir>: the phone app as app-full-release.apk.
#
# BUILD_SECRETS_FILE (absent on pull requests) is JSON with:
#   keystore_b64, keystore_password, key_alias, key_password  release signing key
#   google_services   google-services.json of Firebase project joict-ha-push
#   push_url          the push relay Home Assistant sends notifications to
# Without it the build uses upstream's mock Firebase config and a throwaway key:
# good enough to check that the patches compile, never published.
set -euo pipefail
src=$1 dist=$2
recipe=$(cd "$(dirname "$0")" && pwd)
cd "$src"

# Version code from the upstream version and patch level: 2026.12.3-joict1 -> 2026120301.
# Always above the previous release, and far above upstream's own codes.
IFS=. read -r y m p <<<"$(cat "$recipe/base")"
level=$(cat "$recipe/patch-level")
export VERSION_CODE=$(( (10#$y * 10000 + 10#$m * 100 + 10#$p) * 100 + 10#$level ))
echo "version code $VERSION_CODE"

work=$(mktemp -d)
secret() { jq -r --arg k "$1" '.[$k] // empty' "$BUILD_SECRETS_FILE"; }
if [ -n "${BUILD_SECRETS_FILE:-}" ]; then
  secret keystore_b64 | base64 --decode > "$work/release.keystore"
  export KEYSTORE_PASSWORD=$(secret keystore_password) KEYSTORE_ALIAS=$(secret key_alias) KEYSTORE_ALIAS_PASSWORD=$(secret key_password)
  secret google_services > "$work/google-services.json"
  push_url=$(secret push_url)
  publish=true
else
  keytool -genkeypair -keystore "$work/release.keystore" -storepass check1 -keypass check1 -alias check \
    -keyalg RSA -keysize 2048 -validity 1 -dname CN=check >/dev/null
  export KEYSTORE_PASSWORD=check1 KEYSTORE_ALIAS=check KEYSTORE_ALIAS_PASSWORD=check1
  cp .github/mock-google-services.json "$work/google-services.json"
  push_url=http://push.invalid/api/sendPush/android/v1
  publish=false
fi
export KEYSTORE_PATH="$work/release.keystore"
for module in app wear automotive; do cp "$work/google-services.json" "$module/google-services.json"; done

./gradlew --no-daemon :app:assembleFullRelease \
  -PhomeAssistantAndroidPushUrl="$push_url" \
  -PhomeAssistantAndroidRateLimitUrl="${push_url%/sendPush/*}/checkRateLimits"

apk=app/build/outputs/apk/full/release/app-full-release.apk
test -s "$apk"
if [ "$publish" = true ]; then cp "$apk" "$dist/app-full-release.apk"; fi
rm -rf "$work"
