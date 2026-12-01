#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT_DIR/lib/utils.sh"

PASS=0
FAIL=0

assert_eq() {
  local expected="$1" actual="$2" msg="$3"
  if [[ "$expected" == "$actual" ]]; then
    PASS=$((PASS + 1))
  else
    echo "FAIL: $msg (expected '$expected', got '$actual')" >&2
    FAIL=$((FAIL + 1))
  fi
}

# 1. format_kb
assert_eq "0B" "$(format_kb 0)" "format_kb 0"
assert_eq "512 KB" "$(format_kb 512)" "format_kb 512"
assert_eq "1.00 MB" "$(format_kb 1024)" "format_kb 1024"
assert_eq "1.00 GB" "$(format_kb 1048576)" "format_kb 1048576"

# 2. select_items (skip, specific, all)
DRY_RUN="false"
AUTO_YES="false"

if printf "\n" | select_items "Test" "a|Item A" "b|Item B" >/dev/null; then
  echo "FAIL: select_items should return 1 on empty input" >&2
  FAIL=$((FAIL + 1))
else
  PASS=$((PASS + 1))
fi

select_items "Test" "a|Item A" "b|Item B" "c|Item C" >/dev/null <<< "1 3"
assert_eq "2" "${#SELECTED_ITEMS[@]}" "select_items specific count"
assert_eq "a" "${SELECTED_ITEMS[0]}" "select_items first"
assert_eq "c" "${SELECTED_ITEMS[1]}" "select_items third"

select_items "Test" "a|Item A" "b|Item B" >/dev/null <<< "t"
assert_eq "2" "${#SELECTED_ITEMS[@]}" "select_items all with t"

# 3. safe_clean_contents (preserves directory, removes files; respects DRY_RUN)
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
touch "$TMP_DIR/file1.log" "$TMP_DIR/.hidden"
mkdir -p "$TMP_DIR/sub" && touch "$TMP_DIR/sub/nested"

DRY_RUN="true"
safe_clean_contents "$TMP_DIR" "tmp" >/dev/null
assert_eq "true" "$([[ -f "$TMP_DIR/file1.log" ]] && echo true || echo false)" "DRY_RUN keeps file"

DRY_RUN="false"
safe_clean_contents "$TMP_DIR" "tmp" >/dev/null
assert_eq "true" "$([[ -d "$TMP_DIR" ]] && echo true || echo false)" "safe_clean_contents keeps root dir"
assert_eq "0" "$(find "$TMP_DIR" -mindepth 1 | wc -l | tr -d ' ')" "safe_clean_contents empties dir"

# 4. CLI flags
"$ROOT_DIR/clean-mac.sh" --help >/dev/null && PASS=$((PASS + 1)) || FAIL=$((FAIL + 1))

echo "Tests passed: $PASS, failed: $FAIL"
(( FAIL == 0 ))
