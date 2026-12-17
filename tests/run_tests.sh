#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SLICE="$ROOT_DIR/bin/logslice"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

fail() {
  printf 'test failure: %s\n' "$1" >&2
  exit 1
}

LOG="$TMP_DIR/app.log"
cat > "$LOG" <<'LOG'
2025-03-01T10:59:59Z boot
2025-03-01T11:00:00Z start
2025-03-01T11:30:00Z middle
2025-03-01T12:00:00Z end
2025-03-01T12:00:01Z after
LOG

out="$("$SLICE" --file "$LOG" --from 2025-03-01T11:00:00Z --to 2025-03-01T12:00:00Z)"
expected="2025-03-01T11:00:00Z start
2025-03-01T11:30:00Z middle"
[[ "$out" == "$expected" ]] || fail "half-open window should include start and exclude end"

out="$("$SLICE" --file "$LOG" --from 2025-03-01T11:00:00Z --to 2025-03-01T12:00:00Z --inclusive)"
expected="2025-03-01T11:00:00Z start
2025-03-01T11:30:00Z middle
2025-03-01T12:00:00Z end"
[[ "$out" == "$expected" ]] || fail "inclusive window should include end"

err="$("$SLICE" --file "$LOG" --from 2025-03-01T11:00:00Z --to 2025-03-01T12:00:00Z --stats 2>&1 >/dev/null)"
[[ "$err" == *"matched 2 of 5 lines"* ]] || fail "stats should count matched and total lines"

CONFIG="$ROOT_DIR/config/logslice.toml"
out="$("$SLICE" --config "$CONFIG" --file "$LOG")"
expected="2025-03-01T11:00:00Z start
2025-03-01T11:30:00Z middle
2025-03-01T12:00:00Z end"
[[ "$out" == "$expected" ]] || fail "config defaults should include inclusive end"

out="$("$SLICE" --config "$CONFIG" --file "$LOG" --from 2025-03-01T11:30:00Z)"
expected="2025-03-01T11:30:00Z middle
2025-03-01T12:00:00Z end"
[[ "$out" == "$expected" ]] || fail "explicit flags should override config"

if "$SLICE" --file "$LOG" --from 2025-03-01T13:00:00Z --to 2025-03-01T12:00:00Z >/dev/null 2>&1; then
  fail "reversed window should exit nonzero"
fi

printf 'all tests passed\n'
