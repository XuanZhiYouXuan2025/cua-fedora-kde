#!/usr/bin/env bash
# Build Cua Driver with portal-input + portal-capture in a rootless Fedora 45 container.
# No host packages or Rust toolchain are changed.
# Requirements on host: podman, curl, tar; ~20 GB free for build cache.
# Network: set http_proxy/https_proxy/HTTP_PROXY/HTTPS_PROXY as needed; the
# container uses --network=host so a proxy on 127.0.0.1 is reachable.
# Versions come from versions.env (environment variables can override them).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
. "$root/scripts/lib/common.sh"
load_versions

VERSION="${CUA_VERSION}"
TAG="${CUA_RELEASE_TAG}"
COMMIT="${CUA_GIT_SHA}"
IMAGE="${CUA_BUILD_IMAGE:-registry.fedoraproject.org/fedora:45}"
# Per-version cache so upgrading never reuses another release's source/target.
BASE="${CUA_BUILD_DIR:-$HOME/.cache/cua-portal-build/$VERSION}"
SRC="$BASE/src"
TARGET="$BASE/target"

command -v podman >/dev/null || die "podman is required"
command -v curl >/dev/null || die "curl is required"

if command -v git >/dev/null 2>&1; then
  remote_sha="$(git ls-remote "https://github.com/trycua/cua.git" "refs/tags/$TAG" "refs/tags/$TAG^{}" 2>/dev/null | awk 'END {print $1}')"
  [ -n "$remote_sha" ] || die "cannot resolve upstream tag $TAG"
  [ "$remote_sha" = "$COMMIT" ] || die "upstream tag $TAG resolves to $remote_sha, expected $COMMIT (fix versions.env or CUA_GIT_SHA)"
  info "verified tag $TAG -> $COMMIT"
else
  warn "git not found; skipping tag-to-commit verification for $TAG"
fi

if [ ! -f "$SRC/libs/cua-driver/rust/Cargo.toml" ]; then
  mkdir -p "$SRC"
  TAR="$BASE/cua-${TAG}.tar.gz"
  if [ ! -f "$TAR" ]; then
    echo "downloading $TAG source tarball..."
    curl -fL --http1.1 --retry 5 --retry-all-errors -o "$TAR" \
      "https://codeload.github.com/trycua/cua/tar.gz/refs/tags/$TAG"
  fi
  tar -xzf "$TAR" -C "$SRC" --strip-components=1 \
    "cua-${TAG}/libs/cua-driver" "cua-${TAG}/libs/cua" "cua-${TAG}/libs/images"
fi
mkdir -p "$TARGET" "$BASE/cargo-home"

PROXY_ARGS=()
for v in http_proxy https_proxy HTTP_PROXY HTTPS_PROXY; do
  if [ -n "${!v:-}" ]; then PROXY_ARGS+=(-e "$v=${!v}"); fi
done

podman run --rm --network=host --security-opt label=disable \
  "${PROXY_ARGS[@]}" \
  -e CARGO_NET_RETRY=10 -e CARGO_HTTP_TIMEOUT=120 -e CARGO_HTTP_MULTIPLEXING=false \
  -e CARGO_TARGET_DIR=/build/target -e CARGO_HOME=/build/cargo-home \
  -e CUA_DRIVER_GIT_SHA="$COMMIT" \
  -v "$SRC:/src/cua:ro" -v "$BASE:/build" \
  -w /src/cua/libs/cua-driver/rust "$IMAGE" bash -lc '
    set -euo pipefail
    dnf -y install --setopt=install_weak_deps=False \
      git gcc gcc-c++ make pkgconf-pkg-config pkgconf clang \
      rust cargo pipewire-devel wayland-devel libxkbcommon-devel \
      libX11-devel libXi-devel libXtst-devel libXext-devel ca-certificates curl
    cargo build --locked --release -p cua-driver \
      --features cua-driver/portal-input,cua-driver/portal-capture
  '

BIN="$TARGET/release/cua-driver"
[ -x "$BIN" ] || die "build did not produce $BIN"
"$BIN" --version | head -1 | grep -q "cua-driver $VERSION" || die "built binary is not version $VERSION"
"$BIN" manifest | python3 -c 'import json,sys; d=json.load(sys.stdin); f=d.get("features",{}); assert f.get("portal_capture") is True and f.get("portal_input") is True and f.get("wayland_native") is True, f' || die "built binary lacks portal_capture/portal_input/wayland_native"
echo "built: $BIN"
ls -lh "$BIN"
sha256sum "$BIN"
