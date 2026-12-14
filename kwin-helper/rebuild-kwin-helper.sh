#!/usr/bin/env bash
# Rebuild the Cua KWin target helper against the currently installed KWin.
# Run after a KWin/Qt upgrade; the helper ABI is the exact KWin version.
# Usage: ./rebuild-kwin-helper.sh
# Requires: matching kwin-devel + Qt6/KF6/ECM build deps (see README), active Wayland session.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
src="$here/upstream"
driver="${CUA_DRIVER:-$HOME/.local/bin/cua-driver}"

if [ ! -f "$src/CMakeLists.txt" ]; then
  echo "missing upstream helper source: $src" >&2
  exit 1
fi
if ! command -v cmake >/dev/null || ! rpm -q kwin-devel >/dev/null 2>&1; then
  echo "missing build tools; install matching kwin-devel and deps first (docs/02)" >&2
  exit 1
fi

echo "running KWin: $(kwin_wayland --version 2>/dev/null || echo unknown)"
echo "installed kwin-devel: $(rpm -q kwin-devel)"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cmake -S "$src" -B "$tmp/build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build "$tmp/build" --parallel
if [ "$(id -u)" = 0 ]; then
  cmake --install "$tmp/build"
elif command -v pkexec >/dev/null && [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
  pkexec cmake --install "$tmp/build"
else
  sudo cmake --install "$tmp/build"
fi
"$driver" kwin-capture on
"$driver" kwin-capture status

