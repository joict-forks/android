#!/usr/bin/env bash
# test.sh <upstream checkout>: unit tests of the Assist audio code.
# AssistViewModelTest is upstream's; the Bluetooth voice route tests arrive with
# the bt-voice-route patch, so they are selected only when present (gradle fails
# on a --tests filter that matches nothing).
set -euo pipefail
cd "$1"
# Unit tests build the debug variant (package ...android.debug), which our Firebase
# project does not register; the release APK is already in dist, so put upstream's
# mock config (it covers both packages) back for the tests.
for module in app wear automotive; do cp .github/mock-google-services.json "$module/google-services.json"; done
tasks=(:app:testFullDebugUnitTest --tests '*AssistViewModelTest*')
if [ -f app/src/test/kotlin/io/homeassistant/companion/android/assist/AssistBluetoothVoiceRouteTest.kt ]; then
  tasks+=(--tests '*AssistBluetoothVoiceRoute*')
fi
if [ -f common/src/test/kotlin/io/homeassistant/companion/android/common/util/BluetoothVoiceRouteTest.kt ]; then
  tasks=(:common:testDebugUnitTest --tests '*BluetoothVoiceRoute*' --tests '*AssistViewModelBaseTest*' "${tasks[@]}")
fi
if [ -f app/src/test/kotlin/io/homeassistant/companion/android/assist/AssistAttachmentReaderTest.kt ]; then
  tasks+=(--tests '*AssistAttachmentReaderTest*' --tests '*AssistSheetTest*')
fi
./gradlew --no-daemon "${tasks[@]}"
