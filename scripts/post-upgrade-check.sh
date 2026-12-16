#!/usr/bin/env bash
# Post-upgrade baseline checks for the Fedora KDE Cua Driver setup.
# Read-only except for starting a short-lived isolated CUA daemon to call health_report.
# It does NOT test foreground text delivery; see docs/05-verification.md (issue #9638).
# Usage: post-upgrade-check.sh [--strict] [--recording] [--allow-kwin-mismatch]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
. "$root/scripts/lib/common.sh"
load_versions

strict=0
recording=0
allow_kwin_mismatch=0
for arg in "$@"; do
  case "$arg" in
    --strict) strict=1 ;;
    --recording) recording=1 ;;
    --allow-kwin-mismatch) allow_kwin_mismatch=1 ;;
    --help|-h) sed -n '2,5p' "$0"; exit 0 ;;
    *) die "unknown argument: $arg (try --help)" ;;
  esac
done

CUA="${CUA_DRIVER_BIN:-$HOME/.local/bin/cua-driver}"
if [ ! -x "$CUA" ] && ! command -v "$CUA" >/dev/null 2>&1; then
  die "cua-driver not found at $CUA (set CUA_DRIVER_BIN)"
fi
for cmd in gdbus python3; do
  command -v "$cmd" >/dev/null 2>&1 || die "$cmd not found"
done

# shellcheck disable=SC1091
if [ -r /etc/os-release ]; then . /etc/os-release; echo "OS: ${PRETTY_NAME:-unknown}"; fi
echo "expected Cua: $CUA_VERSION ($CUA_RELEASE_TAG); expected DSH: $DSH_VERSION; expected helper protocol: $HELPER_PROTOCOL"
if ! check_kwin_versions; then
  if [ "$allow_kwin_mismatch" = 1 ]; then
    warn "running KWin and installed kwin/kwin-devel differ (allowed by --allow-kwin-mismatch)"
  else
    die "running KWin differs from the installed kwin/kwin-devel version. Log out/in after a KWin update, then rebuild the helper: kwin-helper/rebuild-kwin-helper.sh"
  fi
fi

VER_LINE="$("$CUA" --version 2>&1 | head -1)"
echo "Cua version: $VER_LINE"
ACTUAL="$(printf '%s\n' "$VER_LINE" | awk '{print $2}')"
if [ "$ACTUAL" != "$CUA_VERSION" ]; then
  if [ "$strict" = 1 ]; then
    die "Cua version $ACTUAL does not match versions.env $CUA_VERSION"
  else
    warn "Cua version $ACTUAL differs from versions.env $CUA_VERSION (use --strict to require it)"
  fi
fi

MANIFEST="$("$CUA" manifest 2>/dev/null)"
printf '%s' "$MANIFEST" | python3 -c '
import json,sys
d=json.load(sys.stdin)
f=d.get("features",{})
print("Cua manifest features:", json.dumps(f, sort_keys=True))
if not f.get("wayland_native") or not f.get("portal_input"):
    print("FAIL: Cua Driver lacks wayland_native/portal_input", file=sys.stderr); sys.exit(1)
if not f.get("portal_capture"):
    print("NOTE: this Cua build lacks portal_capture (recording will not work)")
'
if [ "$recording" = 1 ]; then
  printf '%s' "$MANIFEST" | python3 -c 'import json,sys; f=json.load(sys.stdin).get("features",{}); sys.exit(0 if f.get("portal_capture") else 1)' || die "--recording requires a portal-capture build (scripts/build-portal-driver.sh + scripts/install-portal-driver.sh)"
  FFMPEG="${FFMPEG_BIN:-$HOME/.local/bin/ffmpeg}"
  FFPROBE="${FFPROBE_BIN:-$HOME/.local/bin/ffprobe}"
  [ -x "$FFMPEG" ] || command -v ffmpeg >/dev/null 2>&1 || die "ffmpeg not found (scripts/install-ffmpeg-user.sh)"
  [ -x "$FFPROBE" ] || command -v ffprobe >/dev/null 2>&1 || die "ffprobe not found (scripts/install-ffmpeg-user.sh)"
  [ -x "$FFMPEG" ] || FFMPEG="$(command -v ffmpeg)"
  "$FFMPEG" -hide_banner -encoders 2>/dev/null | grep -qw libx264 || die "ffmpeg lacks libx264"
  echo "ffmpeg: $("$FFMPEG" -version 2>/dev/null | head -1)"
fi

STATUS="$("$CUA" kwin-capture status 2>&1 || true)"
printf '%s\n' "$STATUS"
printf '%s\n' "$STATUS" | grep -q 'kwin window capture: on' || die "KWin capture is off; run: cua-driver kwin-capture on"
printf '%s\n' "$STATUS" | grep -q "kwin helper: loaded (protocol $HELPER_PROTOCOL)" || die "KWin helper protocol $HELPER_PROTOCOL is not loaded; rebuild/install it (kwin-helper/rebuild-kwin-helper.sh) and run: cua-driver kwin-capture on"
PROTO="$(gdbus call --session --dest org.cua.KWinTarget --object-path /org/cua/KWinTarget --method org.cua.KWinTarget.GetVersion 2>&1 || true)"
echo "KWin helper GetVersion: $PROTO"
printf '%s\n' "$PROTO" | grep -q "uint32 $HELPER_PROTOCOL" || die "KWin helper did not report protocol $HELPER_PROTOCOL"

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
ENV_A11Y=()
if [ -n "$ACTUAL" ] && ! version_ge "$ACTUAL" "0.76.1"; then
  # Pre-#9624 Cua needs the advertise-mode override and an already-enabled AT-SPI switch.
  ENV_A11Y=(CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only)
fi
env CUA_DRIVER_RS_ENABLE_WAYLAND=1 "${ENV_A11Y[@]}" \
  "$CUA" serve --socket "$SOCK" >"$LOG" 2>&1 &
DAEMON_PID=$!
for _ in $(seq 1 80); do
  [ -S "$SOCK" ] && break
  kill -0 "$DAEMON_PID" 2>/dev/null || { tail -n 20 "$LOG" >&2; die "isolated cua-driver daemon exited before creating $SOCK"; }
  sleep 0.1
done
[ -S "$SOCK" ] || { tail -n 20 "$LOG" >&2; die "timed out waiting for isolated cua-driver daemon"; }

if ! "$CUA" call --socket "$SOCK" health_report '{}' >"$HEALTH" 2>>"$LOG"; then
  tail -n 20 "$LOG" >&2
  die "health_report call failed"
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
printf '%s\n' "$A11Y" | grep -qE '\(<true>,\)|\(true,\)' || die "org.a11y.Status.IsEnabled is not true (see docs/06-troubleshooting-and-rollback.md); Cua 0.76.1+ sets it automatically, older builds need the legacy workaround"

echo "PASS: baseline checks (helper protocol $HELPER_PROTOCOL, health_report ok, AT-SPI enabled)"
if [ "$recording" != 1 ]; then
  echo "NOTE: --recording was not passed; portal_capture/ffmpeg were not required."
fi
echo "NOTE: foreground text delivery is not tested here; run the readback test in docs/05-verification.md for issue #9638."
