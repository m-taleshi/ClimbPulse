#!/bin/bash
# Runs the tests on this Mac.
#
#   scripts/test.sh         everything: unit and UI tests on an iPhone simulator
#   scripts/test.sh core    unit tests without a simulator, as on GitHub
#   scripts/test.sh unit    unit tests on an iPhone simulator
#   scripts/test.sh ui      UI tests on an iPhone simulator
#   scripts/test.sh noise   prints the table of noisy signals in docs/PPG_VALIDATION.md
#
# Uses the first iPhone simulator of the newest installed iOS.
# Set SIMULATOR to a simulator id to use another one.

set -euo pipefail
cd "$(dirname "$0")/.."

# Build outside the repository, which may be in a synced folder.
build="${TMPDIR:-/tmp}/climbpulse-tests"
mkdir -p "$build"

mode="${1:-all}"
case "$mode" in
  core) exec swift test --scratch-path "$build/core" ;;
  noise)
    export NOISE_TABLE=1
    swift test -c release -Xswiftc -enable-testing --scratch-path "$build/noise" --filter NoiseTableTests | grep "^|"
    exit ;;
  all)  bundles=(-only-testing:ClimbPulseTests -only-testing:ClimbPulseUITests) ;;
  unit) bundles=(-only-testing:ClimbPulseTests) ;;
  ui)   bundles=(-only-testing:ClimbPulseUITests) ;;
  *)    sed -n '2,11s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac

# simctl lists the runtimes from oldest to newest.
simulator="${SIMULATOR:-$(xcrun simctl list devices available | awk '
  /^-- /                 { ios = /^-- iOS /; if (ios) id = "" }
  ios && !id && /iPhone/ { match($0, /[0-9A-F-]+\) \(/); id = substr($0, RSTART, RLENGTH - 3) }
  END                    { print id }')}"
if [ -z "$simulator" ]; then
  echo "No iPhone simulator found. Add one in Xcode, Settings, Components." >&2
  exit 1
fi

result="$build/$mode.xcresult"
rm -rf "$result"
status=0
xcodebuild test -quiet \
  -project ClimbPulse.xcodeproj \
  -scheme ClimbPulse \
  -destination "platform=iOS Simulator,id=$simulator" \
  -derivedDataPath "$build/DerivedData" \
  -resultBundlePath "$result" \
  "${bundles[@]}" \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= || status=$?

# Say how many tests ran. A build failure leaves no test counts.
summary="$(xcrun xcresulttool get test-results summary --path "$result" 2>/dev/null || true)"
count() { plutil -extract "$1" raw -o - - <<<"$summary" 2>/dev/null || echo 0; }
echo "Passed: $(count passedTests)  Failed: $(count failedTests)  Details: $result"
exit "$status"
