#!/bin/bash
# Package a built "BioLab Studio.app" into a drag-to-Applications .dmg.
# Usage: make_dmg.sh <path-to-BioLab Studio.app> <arch-label> <version>
set -euo pipefail

APP_PATH="${1:?Usage: make_dmg.sh <path-to-app> <arch-label> <version>}"
ARCH_LABEL="${2:?Usage: make_dmg.sh <path-to-app> <arch-label> <version>}"
VERSION="${3:?Usage: make_dmg.sh <path-to-app> <arch-label> <version>}"

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="$PROJECT_DIR/build/dmg"
STAGING_DIR="$PROJECT_DIR/build/dmg-staging/$ARCH_LABEL"
DMG_NAME="BioLab-Studio-v${VERSION}-macOS-${ARCH_LABEL}.dmg"

rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR" "$OUT_DIR"

cp -R "$APP_PATH" "$STAGING_DIR/BioLab Studio.app"
ln -s /Applications "$STAGING_DIR/Applications"

rm -f "$OUT_DIR/$DMG_NAME"
hdiutil create \
    -volname "BioLab Studio" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$OUT_DIR/$DMG_NAME"

echo "Created: $OUT_DIR/$DMG_NAME"
