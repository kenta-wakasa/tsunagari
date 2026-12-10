#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="${ROOT_DIR}/.build/local"

echo "==> Building TsunagariTecho for the iOS Simulator"
xcodebuild \
  -project "${ROOT_DIR}/TsunagariTecho.xcodeproj" \
  -scheme TsunagariTecho \
  -configuration Debug \
  -sdk iphonesimulator \
  -derivedDataPath "${BUILD_DIR}" \
  CODE_SIGNING_ALLOWED=NO \
  build

echo
echo "Build succeeded:"
echo "${BUILD_DIR}/Build/Products/Debug-iphonesimulator/TsunagariTecho.app"
