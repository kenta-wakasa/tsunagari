#!/bin/zsh
set -euo pipefail

# Required environment variables:
#   DEVELOPMENT_TEAM       Apple Developer Team ID
#   ASC_KEY_ID             App Store Connect API key ID
#   ASC_ISSUER_ID          App Store Connect issuer ID
#   ASC_KEY_PATH           path to the .p8 private key (never commit this file)

: "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM first}"
: "${ASC_KEY_ID:?Set ASC_KEY_ID first}"
: "${ASC_ISSUER_ID:?Set ASC_ISSUER_ID first}"
: "${ASC_KEY_PATH:?Set ASC_KEY_PATH first}"

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="${ROOT_DIR}/.build/testflight"
ARCHIVE_PATH="${BUILD_DIR}/TsunagariTecho.xcarchive"
EXPORT_DIR="${BUILD_DIR}/export"
mkdir -p "$BUILD_DIR"
rm -rf "$ARCHIVE_PATH" "$EXPORT_DIR"

echo "==> Archiving TsunagariTecho"
xcodebuild archive \
  -project "$ROOT_DIR/TsunagariTecho.xcodeproj" \
  -scheme TsunagariTecho \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
  CODE_SIGN_STYLE=Automatic \
  -allowProvisioningUpdates

cat > "$BUILD_DIR/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>${DEVELOPMENT_TEAM}</string>
  <key>uploadSymbols</key><true/>
  <key>compileBitcode</key><false/>
</dict></plist>
PLIST

echo "==> Exporting IPA"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$BUILD_DIR/ExportOptions.plist" \
  -allowProvisioningUpdates

echo "==> Uploading to TestFlight"
# altool resolves API key filenames from its private_keys search paths. Keep a
# symlink in the per-user search path so the original .p8 file can stay on the
# Desktop and is never copied into the project.
ALTOOL_KEY_DIR="/Users/kenta/private_keys"
ALTOOL_KEY_NAME="AuthKey_${ASC_KEY_ID}.p8"
mkdir -p "$ALTOOL_KEY_DIR"
ln -sfn "$ASC_KEY_PATH" "$ALTOOL_KEY_DIR/$ALTOOL_KEY_NAME"
xcrun altool --upload-app \
  --type ios \
  --file "$EXPORT_DIR/TsunagariTecho.ipa" \
  --apiKey "$ASC_KEY_ID" \
  --apiIssuer "$ASC_ISSUER_ID" \
  --private-key "$ALTOOL_KEY_NAME"

echo "Upload submitted. Processing in App Store Connect may take several minutes."
