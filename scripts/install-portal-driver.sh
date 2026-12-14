#!/usr/bin/env bash
# Install the portal-capture build beside the official Cua release and switch
# ~/.cua-driver/packages/current atomically, keeping the official directory
# untouched for rollback. Usage: install-portal-driver.sh <cua-driver-binary>
#        install-portal-driver.sh --rollback
set -euo pipefail

VERSION="0.73.7"
OFFICIAL_NAME="${VERSION}-x86_64-unknown-linux-gnu"
NEW_NAME="${VERSION}-x86_64-unknown-linux-gnu-portal-capture"
PKG="$HOME/.cua-driver/packages"
RELEASES="$PKG/releases"
OFFICIAL="$RELEASES/$OFFICIAL_NAME"
NEW="$RELEASES/$NEW_NAME"

switch_to() {
  local target="$1"
  ln -sfn "releases/$target" "$PKG/current.new"
  mv -Tf "$PKG/current.new" "$PKG/current"
}

if [ "${1:-}" = "--rollback" ]; then
  [ -d "$OFFICIAL" ] || { echo "official release dir missing: $OFFICIAL" >&2; exit 1; }
  switch_to "$OFFICIAL_NAME"
  echo "current -> $OFFICIAL_NAME"
  "$HOME/.local/bin/cua-driver" --version
  exit 0
fi

BIN="${1:-}"
if [ -z "$BIN" ] || [ ! -x "$BIN" ]; then
  echo "usage: $0 <cua-driver-binary> | --rollback" >&2
  exit 1
fi
if [ ! -d "$OFFICIAL" ]; then
  echo "official release dir missing: $OFFICIAL" >&2
  exit 1
fi
if ! "$BIN" manifest | python3 -c 'import json,sys; d=json.load(sys.stdin); f=d.get("features",{}); assert f.get("portal_capture") is True and f.get("portal_input") is True, f'; then
  echo "binary does not report portal_capture=true and portal_input=true" >&2
  exit 1
fi

install -d "$NEW"
install -m 0755 "$BIN" "$NEW/cua-driver"
[ -e "$OFFICIAL/cua-cursor-theme" ] && cp -a "$OFFICIAL/cua-cursor-theme" "$NEW/"
[ -e "$OFFICIAL/wayland-helper" ] && cp -a "$OFFICIAL/wayland-helper" "$NEW/"
cat > "$NEW/BUILD_INFO.txt" <<'EOF'
source_tag=cua-driver-rs-v0.73.7
source_commit=fb3fb6b9a05ac64c9a3775e226814aab2718a0c9
features=portal-input,portal-capture
built_from=local-rootless-podman-fedora45
build_script=scripts/build-portal-driver.sh
EOF
switch_to "$NEW_NAME"
echo "current -> $NEW_NAME"
"$HOME/.local/bin/cua-driver" --version
"$HOME/.local/bin/cua-driver" manifest | python3 -m json.tool | grep -A5 '"features"' || true
echo "Note: restart running cua-driver mcp/daemon processes to pick up this binary."

