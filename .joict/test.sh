#!/usr/bin/env bash
# test.sh <upstream checkout>: unit tests of the Assist audio code.
# AssistViewModelTest is upstream's; the Bluetooth voice route tests arrive with
# the bt-voice-route patch, so they are selected only when present (gradle fails
# on a --tests filter that matches nothing).
set -euo pipefail
cd "$1"
tasks=(:app:testFullDebugUnitTest --tests '*AssistViewModelTest*')
if [ -f app/src/test/kotlin/io/homeassistant/companion/android/assist/AssistBluetoothVoiceRouteTest.kt ]; then
  tasks+=(--tests '*AssistBluetoothVoiceRoute*')
fi
if [ -f common/src/test/kotlin/io/homeassistant/companion/android/common/util/BluetoothVoiceRouteTest.kt ]; then
  tasks=(:common:testDebugUnitTest --tests '*BluetoothVoiceRoute*' "${tasks[@]}")
fi
./gradlew --no-daemon "${tasks[@]}"
