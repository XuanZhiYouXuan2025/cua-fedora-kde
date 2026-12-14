#!/usr/bin/env bash
# Build Cua Driver 0.73.7 with portal-input + portal-capture in a rootless
# Fedora 45 container. No host packages or Rust toolchain are changed.
# Requirements on host: podman 6.x, curl, tar; ~20 GB free for build cache.
# Network: set http_proxy/https_proxy/HTTP_PROXY/HTTPS_PROXY as needed; the
# container uses --network=host so a proxy on 127.0.0.1 is reachable.
set -euo pipefail

VERSION="${CUA_VERSION:-0.73.7}"
TAG="cua-driver-rs-v${VERSION}"
COMMIT="${CUA_DRIVER_GIT_SHA:-fb3fb6b9a05ac64c9a3775e226814aab2718a0c9}"
IMAGE="${CUA_BUILD_IMAGE:-registry.fedoraproject.org/fedora:45}"
BASE="${CUA_BUILD_DIR:-$HOME/.cache/cua-portal-build}"
SRC="$BASE/src"
TARGET="$BASE/target"

if ! command -v podman >/dev/null; then
  echo "podman is required" >&2; exit 1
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

echo "built: $TARGET/release/cua-driver"
ls -lh "$TARGET/release/cua-driver"
echo "verify features with: $TARGET/release/cua-driver manifest"
