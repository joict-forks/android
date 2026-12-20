#!/usr/bin/env bash
# test.sh <upstream checkout>: unit tests of the patched Assist audio code.
set -euo pipefail
cd "$1"
./gradlew --no-daemon :common:testDebugUnitTest --tests '*BluetoothVoiceRoute*' \
  :app:testFullDebugUnitTest --tests '*AssistBluetoothVoiceRoute*' --tests '*AssistViewModelTest*'
