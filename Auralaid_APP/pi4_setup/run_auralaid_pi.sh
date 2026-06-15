#!/usr/bin/env bash
set -euo pipefail

BUNDLE_DIR="${1:-$HOME/auralaid_bundle}"
APP_BINARY="${2:-auralaid_mobile}"

if [ ! -d "$BUNDLE_DIR" ]; then
  echo "Bundle directory not found: $BUNDLE_DIR"
  echo "Usage: $0 /path/to/linux_bundle [binary_name]"
  exit 1
fi

if [ ! -f "$BUNDLE_DIR/$APP_BINARY" ]; then
  echo "App binary not found: $BUNDLE_DIR/$APP_BINARY"
  echo "Use the executable filename generated in your Linux bundle."
  exit 1
fi

chmod +x "$BUNDLE_DIR/$APP_BINARY"
cd "$BUNDLE_DIR"

echo "Launching Auralaid bundle..."
"./$APP_BINARY"
