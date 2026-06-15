#!/usr/bin/env bash
set -euo pipefail

SOURCE_BUNDLE="${1:-$HOME/Downloads/auralaid_bundle}"
TARGET_BUNDLE="${2:-$HOME/auralaid_bundle}"

if [ ! -d "$SOURCE_BUNDLE" ]; then
  echo "Source bundle directory not found: $SOURCE_BUNDLE"
  echo "Usage: $0 /path/to/source_bundle /path/to/target_bundle"
  exit 1
fi

mkdir -p "$TARGET_BUNDLE"
cp -r "$SOURCE_BUNDLE"/. "$TARGET_BUNDLE"/

echo "Bundle copied to: $TARGET_BUNDLE"
echo "Run app with:"
echo "  ./run_auralaid_pi.sh \"$TARGET_BUNDLE\" auralaid_mobile"
