#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_PATH="$ROOT_DIR/sidebar-icons.xcodeproj"
SCHEME="sidebar-icons"
APP_NAME="Sidebar Icons"
CONFIGURATION="${CONFIGURATION:-Release}"
ONLY_ACTIVE_ARCH="${ONLY_ACTIVE_ARCH:-YES}"
DERIVED_DATA="$ROOT_DIR/.build/DerivedData"
DIST_DIR="$ROOT_DIR/dist"
STAGING_DIR="$ROOT_DIR/.build/dmg-staging"

# Defaults are intentionally public-safe. This produces an ad-hoc signed build
# that contains no Apple Development or Developer ID identity.
#
# For a trusted public release, set:
#   SIGN_IDENTITY='Developer ID Application: Example, Inc. (TEAMID1234)'
#   DEVELOPMENT_TEAM='TEAMID1234'
#   BUNDLE_ID='your.unique.bundle.id'
#   NOTARIZE=1
#   NOTARY_PROFILE='notarytool-keychain-profile'
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-}"
BUNDLE_ID="${BUNDLE_ID:-com.example.SidebarIcons}"
NOTARIZE="${NOTARIZE:-0}"
NOTARY_PROFILE="${NOTARY_PROFILE:-}"

APP_PATH="$DERIVED_DATA/Build/Products/$CONFIGURATION/$APP_NAME.app"
DMG_NAME="$APP_NAME.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"
RW_DMG_PATH="$DIST_DIR/$APP_NAME-rw.dmg"

rm -rf "$DERIVED_DATA" "$STAGING_DIR"
mkdir -p "$DIST_DIR" "$STAGING_DIR"
rm -f "$DMG_PATH" "$RW_DMG_PATH"

echo "Building $APP_NAME ($CONFIGURATION)…"
xcodebuild \
  -project "$PROJECT_PATH" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -derivedDataPath "$DERIVED_DATA" \
  ONLY_ACTIVE_ARCH="$ONLY_ACTIVE_ARCH" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="$SIGN_IDENTITY" \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
  PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  ENABLE_APP_SANDBOX=NO \
  CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  build

if [[ ! -d "$APP_PATH" ]]; then
  echo "Built app was not found at: $APP_PATH" >&2
  exit 1
fi

echo "Verifying app signature…"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

echo "Creating DMG…"
hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDRW \
  "$RW_DMG_PATH" >/dev/null

hdiutil convert "$RW_DMG_PATH" \
  -format UDZO \
  -imagekey zlib-level=9 \
  -o "$DMG_PATH" >/dev/null

rm -f "$RW_DMG_PATH"

if [[ "$SIGN_IDENTITY" != "-" && -n "$SIGN_IDENTITY" ]]; then
  echo "Signing DMG…"
  codesign --force --sign "$SIGN_IDENTITY" --timestamp "$DMG_PATH"
fi

if [[ "$NOTARIZE" == "1" ]]; then
  if [[ -z "$NOTARY_PROFILE" ]]; then
    echo "NOTARY_PROFILE is required when NOTARIZE=1." >&2
    exit 1
  fi

  echo "Submitting DMG for notarization…"
  xcrun notarytool submit "$DMG_PATH" \
    --keychain-profile "$NOTARY_PROFILE" \
    --wait

  echo "Stapling notarization ticket…"
  xcrun stapler staple "$DMG_PATH"
fi

echo "Created: $DMG_PATH"
