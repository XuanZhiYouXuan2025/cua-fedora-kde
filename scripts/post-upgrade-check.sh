#!/usr/bin/env bash
# Post-upgrade baseline checks for the Fedora KDE Cua Driver setup.
# Read-only except for starting a short-lived isolated CUA daemon to call health_report.
# It does NOT test foreground text delivery; see docs/05-verification.md (issue #9638).
set -euo pipefail

CUA="${CUA_DRIVER_BIN:-$HOME/.local/bin/cua-driver}"
if ! command -v "$CUA" >/dev/null 2>&1 && [ ! -x "$CUA" ]; then
  echo "FAIL: cua-driver not found at $CUA (set CUA_DRIVER_BIN)" >&2
  exit 1
fi
for cmd in gdbus python3; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "FAIL: $cmd not found" >&2; exit 1; }
done

fail() { echo "FAIL: $*" >&2; exit 1; }

echo "Cua version: $("$CUA" --version 2>&1)"
STATUS="$("$CUA" kwin-capture status 2>&1 || true)"
printf '%s\n' "$STATUS"
printf '%s\n' "$STATUS" | grep -q 'kwin window capture: on' || fail "KWin capture is off; run: cua-driver kwin-capture on"
printf '%s\n' "$STATUS" | grep -q 'kwin helper: loaded (protocol 2)' || fail "KWin helper protocol 2 is not loaded; rebuild/install it (kwin-helper/rebuild-kwin-helper.sh) and run: cua-driver kwin-capture on"
PROTO="$(gdbus call --session --dest org.cua.KWinTarget --object-path /org/cua/KWinTarget --method org.cua.KWinTarget.GetVersion 2>&1 || true)"
echo "KWin helper GetVersion: $PROTO"
printf '%s\n' "$PROTO" | grep -q 'uint32 2' || fail "KWin helper did not report protocol 2"

SOCK="${XDG_RUNTIME_DIR:-/tmp}/cua-post-upgrade-$$.sock"
LOG="$(mktemp)"
HEALTH="$(mktemp)"
DAEMON_PID=""
cleanup() {
  if [ -n "$DAEMON_PID" ]; then
    kill "$DAEMON_PID" 2>/dev/null || true
    wait "$DAEMON_PID" 2>/dev/null || true
  fi
  rm -f "$SOCK" "$LOG" "$HEALTH"
}
trap cleanup EXIT
rm -f "$SOCK"
CUA_DRIVER_RS_ENABLE_WAYLAND=1 CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only \
  "$CUA" serve --socket "$SOCK" >"$LOG" 2>&1 &
DAEMON_PID=$!
for _ in $(seq 1 80); do
  [ -S "$SOCK" ] && break
  kill -0 "$DAEMON_PID" 2>/dev/null || { tail -n 20 "$LOG" >&2; fail "isolated cua-driver daemon exited before creating $SOCK"; }
  sleep 0.1
done
[ -S "$SOCK" ] || { tail -n 20 "$LOG" >&2; fail "timed out waiting for isolated cua-driver daemon"; }

if ! "$CUA" call --socket "$SOCK" health_report '{}' >"$HEALTH" 2>>"$LOG"; then
  tail -n 20 "$LOG" >&2
  fail "health_report call failed"
fi
python3 - "$HEALTH" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
overall = data.get("overall") or data.get("status") or ""
print(f"health_report overall: {overall}")
if overall != "ok":
    for check in data.get("checks", []):
        if check.get("status") == "fail":
            print(f"  fail: {check.get('name')}: {check.get('message')}", file=sys.stderr)
    sys.exit(1)
PY

A11Y="$(gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus \
  --method org.freedesktop.DBus.Properties.Get org.a11y.Status IsEnabled 2>&1 || true)"
echo "AT-SPI IsEnabled: $A11Y"
printf '%s\n' "$A11Y" | grep -qE '\(<true>,\)|\(true,\)' || fail "org.a11y.Status.IsEnabled is not true (see docs/06-troubleshooting-and-rollback.md)"

echo "PASS: baseline checks (helper protocol 2, health_report ok, AT-SPI enabled)"
echo "NOTE: foreground text delivery is not tested here; run the readback test in docs/05-verification.md for issue #9638."
