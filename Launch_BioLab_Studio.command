#!/bin/bash
set -e
APP_DIR="$(cd "$(dirname "$0")" && pwd)"
export MPLCONFIGDIR="$APP_DIR/.cache/matplotlib"
mkdir -p "$MPLCONFIGDIR"
cd "$APP_DIR"
exec .venv/bin/biolab-studio
