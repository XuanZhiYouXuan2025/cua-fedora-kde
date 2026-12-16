#!/usr/bin/env bash
# Install the portal-capture build beside the official Cua release and switch
# ~/.cua-driver/packages/current atomically, keeping the official directory
# untouched for rollback. Usage: install-portal-driver.sh <cua-driver-binary>
#        install-portal-driver.sh --rollback
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
. "$root/scripts/lib/common.sh"
load_versions

VERSION="$CUA_VERSION"
TAG="$CUA_RELEASE_TAG"
COMMIT="$CUA_GIT_SHA"
ARCH="$(uname -m)"
PKG="$HOME/.cua-driver/packages"
RELEASES="$PKG/releases"
OFFICIAL_NAME="${VERSION}-${ARCH}-unknown-linux-gnu"
NEW_NAME="${OFFICIAL_NAME}-portal-capture"
OFFICIAL="$RELEASES/$OFFICIAL_NAME"
NEW="$RELEASES/$NEW_NAME"

switch_to() {
  local target="$1"
  ln -sfn "releases/$target" "$PKG/current.new"
  mv -Tf "$PKG/current.new" "$PKG/current"
}

if [ "${1:-}" = "--rollback" ]; then
  [ -d "$OFFICIAL" ] || die "official release dir missing: $OFFICIAL"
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
[ "$(uname -s)" = Linux ] || die "this installer is Linux-only"
[ -d "$OFFICIAL" ] || die "official release dir missing: $OFFICIAL (install Cua $VERSION first)"
"$BIN" --version | head -1 | grep -q "cua-driver $VERSION" || die "binary is not cua-driver $VERSION"
"$BIN" manifest | python3 -c 'import json,sys; d=json.load(sys.stdin); f=d.get("features",{}); assert f.get("portal_capture") is True and f.get("portal_input") is True and f.get("wayland_native") is True, f' || die "binary does not report portal_capture=true, portal_input=true, wayland_native=true"

install -d "$NEW"
install -m 0755 "$BIN" "$NEW/cua-driver"
# Preserve every non-binary resource shipped by the official release (theme, helper, node runtime...).
for item in "$OFFICIAL"/*; do
  [ -e "$item" ] || continue
  base="$(basename "$item")"
  [ "$base" = cua-driver ] && continue
  cp -a "$item" "$NEW/"
done
BIN_SHA="$(sha256sum "$NEW/cua-driver" | awk '{print $1}')"
cat > "$NEW/BUILD_INFO.txt" <<EOF
version=$VERSION
source_tag=$TAG
source_commit=$COMMIT
features=portal-input,portal-capture
built_from=local-rootless-podman-fedora45
build_script=scripts/build-portal-driver.sh
binary_sha256=$BIN_SHA
EOF
switch_to "$NEW_NAME"
echo "current -> $NEW_NAME"
"$HOME/.local/bin/cua-driver" --version
"$HOME/.local/bin/cua-driver" manifest | python3 -m json.tool | grep -A5 '"features"' || true
echo "Note: restart running cua-driver mcp/daemon processes to pick up this binary."
