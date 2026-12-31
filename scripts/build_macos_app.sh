#!/bin/bash
# Build the native macOS .app bundle for whichever CPU architecture the
# running Python interpreter targets (x86_64 on Intel, arm64 on Apple
# Silicon). PyInstaller does not cross-compile: run this script on each
# architecture you want a bundle for (locally on an Intel Mac, and via the
# arm64 GitHub Actions runner for Apple Silicon).
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

# Native arch of the Python/PyInstaller actually doing the build.
NATIVE_ARCH="$(uname -m)"
case "$NATIVE_ARCH" in
    arm64) ARCH_LABEL="arm64" ;;
    x86_64) ARCH_LABEL="x86_64" ;;
    *) ARCH_LABEL="$NATIVE_ARCH" ;;
esac

DIST_DIR="$PROJECT_DIR/build/macos-dist/$ARCH_LABEL"
WORK_DIR="$PROJECT_DIR/build/macos-work/$ARCH_LABEL"
SPEC_DIR="$PROJECT_DIR/build/specs"
APP_BUNDLE="$PROJECT_DIR/BioLab Studio.app"
DIST_APP="$DIST_DIR/BioLab Studio.app"
APP_VERSION="0.1.0"

if [[ -x "$PROJECT_DIR/.venv/bin/pyinstaller" ]]; then
    PYINSTALLER="$PROJECT_DIR/.venv/bin/pyinstaller"
else
    PYINSTALLER="pyinstaller"
fi

mkdir -p "$SPEC_DIR"

"$PYINSTALLER" \
    --windowed \
    --noconfirm \
    --clean \
    --name "BioLab Studio" \
    --osx-bundle-identifier org.biolabstudio.desktop \
    --distpath "$DIST_DIR" \
    --workpath "$WORK_DIR" \
    --specpath "$SPEC_DIR" \
    "$PROJECT_DIR/src/biolab_studio/main.py"

plutil -replace CFBundleVersion -string "$APP_VERSION" "$DIST_APP/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$APP_VERSION" "$DIST_APP/Contents/Info.plist"
plutil -replace LSMinimumSystemVersion -string 12.0 "$DIST_APP/Contents/Info.plist"
codesign --force --deep --sign - "$DIST_APP"
codesign --verify --deep --strict "$DIST_APP"

if [[ -e "$APP_BUNDLE" ]]; then
    mkdir -p "$PROJECT_DIR/build/previous-apps"
    mv "$APP_BUNDLE" "$PROJECT_DIR/build/previous-apps/BioLab-Studio-$(date +%Y%m%d-%H%M%S).app"
fi
if [[ -e "$PROJECT_DIR/BioLab Studio.shell-wrapper.app" ]]; then
    mkdir -p "$PROJECT_DIR/build/previous-apps"
    mv "$PROJECT_DIR/BioLab Studio.shell-wrapper.app" \
        "$PROJECT_DIR/build/previous-apps/BioLab-Studio-shell-wrapper-$(date +%Y%m%d-%H%M%S).app"
fi
cp -R "$DIST_APP" "$APP_BUNDLE"
echo "Built native $ARCH_LABEL app bundle: $DIST_APP (also copied to: $APP_BUNDLE)"
echo "ARCH_LABEL=$ARCH_LABEL"
