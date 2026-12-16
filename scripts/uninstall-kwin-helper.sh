#!/usr/bin/env bash
# Disable KWin capture and remove the Cua KWin target helper (delegates to upstream).
# Usage: uninstall-kwin-helper.sh [--dry-run]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
. "$root/scripts/lib/common.sh"
load_versions
upstream="$root/kwin-helper/upstream/install.sh"
driver="${CUA_DRIVER:-$HOME/.local/bin/cua-driver}"
dry=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry=1 ;;
    --help|-h) sed -n '2,4p' "$0"; exit 0 ;;
    *) die "unknown argument: $arg (try --help)" ;;
  esac
done
[ -f "$upstream" ] || die "missing upstream helper installer: $upstream"
if [ "$dry" = 1 ]; then
  echo "would run: CUA_DRIVER=$driver $upstream --uninstall"
  echo "  (turns kwin-capture off, removes cua_kwin_target_helper.so from Qt6 plugin dirs)"
  exit 0
fi
CUA_DRIVER="$driver" exec bash "$upstream" --uninstall
