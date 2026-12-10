#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DATA="${ROOT_DIR}/.build/tests"

echo "==> Running persistence tests"
xcodebuild test \
  -project "${ROOT_DIR}/TsunagariTecho.xcodeproj" \
  -scheme TsunagariTechoTests \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone SE (3rd generation),OS=17.5' \
  -derivedDataPath "${DERIVED_DATA}" \
  CODE_SIGNING_ALLOWED=NO
