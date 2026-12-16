#!/usr/bin/env bash
# Build Cua Driver with portal-input + portal-capture in a rootless Fedora 45 container.
# No host packages or Rust toolchain are changed.
# Requirements on host: podman, git; ~20 GB free for build cache.
# Source is fetched with a blobless sparse clone of the three required lib/
# directories (a full-repo tarball is ~hundreds of MB and slow).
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
command -v git >/dev/null || die "git is required"

remote_sha="$(git ls-remote "https://github.com/trycua/cua.git" "refs/tags/$TAG" "refs/tags/$TAG^{}" 2>/dev/null | awk 'END {print $1}')"
[ -n "$remote_sha" ] || die "cannot resolve upstream tag $TAG"
[ "$remote_sha" = "$COMMIT" ] || die "upstream tag $TAG resolves to $remote_sha, expected $COMMIT (fix versions.env or CUA_GIT_SHA)"
info "verified tag $TAG -> $COMMIT"

if [ ! -f "$SRC/libs/cua-driver/rust/Cargo.toml" ]; then
  rm -rf "$SRC"
  echo "sparse-cloning $TAG (libs/cua-driver, libs/cua, libs/images)..."
  git clone --depth 1 --filter=blob:none --no-checkout --branch "$TAG" \
    https://github.com/trycua/cua.git "$SRC"
  git -C "$SRC" sparse-checkout init --cone
  git -C "$SRC" sparse-checkout set libs/cua-driver libs/cua libs/images
  git -C "$SRC" checkout --quiet
  [ "$(git -C "$SRC" rev-parse HEAD)" = "$COMMIT" ] || die "checked-out commit does not match $COMMIT"
  [ -f "$SRC/libs/cua-driver/rust/Cargo.toml" ] || die "sparse checkout is missing libs/cua-driver/rust/Cargo.toml"
fi
mkdir -p "$TARGET" "$BASE/cargo-home"

PROXY_ARGS=()
for v in http_proxy https_proxy HTTP_PROXY HTTPS_PROXY; do
  if [ -n "${!v:-}" ]; then PROXY_ARGS+=(-e "$v=${!v}"); fi
done

podman run --rm --network=host --security-opt label=disable \
  "${PROXY_ARGS[@]}" \
  -e CUA_DNF_MIRROR_BASE -e CUA_CARGO_REGISTRY \
  -e CARGO_NET_RETRY=10 -e CARGO_HTTP_TIMEOUT=120 -e CARGO_HTTP_MULTIPLEXING=false \
  -e CARGO_TARGET_DIR=/build/target -e CARGO_HOME=/build/cargo-home \
  -e CUA_DRIVER_GIT_SHA="$COMMIT" \
  -v "$SRC:/src/cua:ro" -v "$BASE:/build" \
  -w /src/cua/libs/cua-driver/rust "$IMAGE" bash -lc '
    set -euo pipefail
    # Use a fast Fedora 45/x86_64 mirror; metalink downloads were too slow.
    MIRROR="${CUA_DNF_MIRROR_BASE:-https://mirrors.tuna.tsinghua.edu.cn/fedora}"
    rm -f /usr/share/dnf5/repos.d/*.repo
    cat > /usr/share/dnf5/repos.d/fedora-mirror.repo <<EOF
[fedora]
name=Fedora 45 - x86_64
baseurl=${MIRROR}/releases/45/Everything/x86_64/os/
gpgcheck=1
gpgkey=file:///usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-x86_64
repo_gpgcheck=0
metadata_expire=0

[updates]
name=Fedora 45 - x86_64 - Updates
baseurl=${MIRROR}/updates/45/Everything/x86_64/
gpgcheck=1
gpgkey=file:///usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-x86_64
repo_gpgcheck=0
metadata_expire=0
EOF
    dnf -y install --setopt=install_weak_deps=False --setopt=tsflags=nodocs \
      git gcc gcc-c++ make pkgconf-pkg-config pkgconf clang \
      rust cargo pipewire-devel wayland-devel libxkbcommon-devel \
      libX11-devel libXi-devel libXtst-devel libXext-devel ca-certificates curl
    # Speed up crates.io in this environment; override with CUA_CARGO_REGISTRY.
    REGISTRY="${CUA_CARGO_REGISTRY:-sparse+https://rsproxy.cn/index/}"
    mkdir -p /build/cargo-home
    cat > /build/cargo-home/config.toml <<EOF
[source.crates-io]
replace-with = "rsproxy-sparse"
[source.rsproxy-sparse]
registry = "$REGISTRY"
EOF
    rm -f /build/cargo-home/CACHEDIR.TAG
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
