#!/usr/bin/env bash
# Checks that every packaged .app in app/dist carries a valid code signature.
# Run after building: (cd app && npm run dist)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/app/dist"

PASS=0
FAIL=0

for build_dir in mac mac-arm64; do
  app_path="$DIST_DIR/$build_dir/Clean Mac.app"
  if [[ ! -d "$app_path" ]]; then
    echo "FAIL: $build_dir: app not found at '$app_path' (run npm run dist)" >&2
    FAIL=$((FAIL + 1))
    continue
  fi
  if signature_error="$(codesign --verify --deep --strict "$app_path" 2>&1)"; then
    PASS=$((PASS + 1))
  else
    echo "FAIL: $build_dir: invalid signature: $signature_error" >&2
    FAIL=$((FAIL + 1))
  fi
done

echo "PASS=$PASS FAIL=$FAIL"
[[ "$FAIL" -eq 0 ]]
