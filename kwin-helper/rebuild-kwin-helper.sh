#!/usr/bin/env bash
# Rebuild the Cua KWin target helper against the currently installed KWin.
# Run after a KWin/Qt upgrade; the helper ABI is the exact KWin version.
# Usage: ./rebuild-kwin-helper.sh [--force] [--uninstall]
# Requires: matching kwin-devel + Qt6/KF6/ECM build deps (see docs/02), active Wayland session.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
. "$root/scripts/lib/common.sh"
load_versions

src="$here/upstream"
driver="${CUA_DRIVER:-$HOME/.local/bin/cua-driver}"
force=0
uninstall=0
for arg in "$@"; do
  case "$arg" in
    --force) force=1 ;;
    --uninstall) uninstall=1 ;;
    --help|-h) sed -n '2,5p' "$0"; exit 0 ;;
    *) die "unknown argument: $arg (try --help)" ;;
  esac
done

if [ "$uninstall" = 1 ]; then
  [ -f "$src/install.sh" ] || die "missing upstream helper installer: $src/install.sh"
  CUA_DRIVER="$driver" exec bash "$src/install.sh" --uninstall
fi

[ -f "$src/CMakeLists.txt" ] || die "missing upstream helper source: $src"
command -v cmake >/dev/null || die "cmake is missing; install build deps first (docs/02)"
rpm_version kwin-devel >/dev/null || true
[ -n "$(installed_kwin_devel_version)" ] || die "kwin-devel is not installed; install the matching version first (docs/02)"

if ! check_kwin_versions; then
  if [ "$force" = 1 ]; then
    warn "running KWin, installed kwin, or kwin-devel versions differ; continuing because --force was given"
  else
    die "running KWin, installed kwin, and kwin-devel must match before building the helper. Log out/in after a KWin update, or pass --force to override. See docs/02-install-and-build.md."
  fi
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cmake -S "$src" -B "$tmp/build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build "$tmp/build" --parallel
as_root cmake --install "$tmp/build"

if [ -x "$driver" ] || command -v "$driver" >/dev/null 2>&1; then
  "$driver" kwin-capture on
  "$driver" kwin-capture status
else
  warn "cua-driver not found at $driver; run: cua-driver kwin-capture on"
fi
