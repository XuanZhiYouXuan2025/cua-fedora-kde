#!/usr/bin/env bash
# Install a user-level static FFmpeg GPL build (with libx264) to ~/.local/bin.
# This keeps the host package set unchanged. Verified URL/checksums from
# 2026-12-14; the 'latest' asset contents can change, so the checksum is pinned.
set -euo pipefail

URL='https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/download/latest/ffmpeg-n9.1-latest-linux64-gpl-9.1.tar.xz'
SHA256='ca6f9cd1c5e1be3dd9ca00e53dc9094e24124b1dfa4333911008f637542b3cf1'
DEST="${FFMPEG_DEST:-$HOME/.local/bin}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$DEST"
curl -fL --http1.1 --retry 5 --retry-all-errors -o "$tmp/ffmpeg.tar.xz" "$URL"
echo "$SHA256  $tmp/ffmpeg.tar.xz" | sha256sum -c -
tar -xJf "$tmp/ffmpeg.tar.xz" -C "$tmp" --strip-components=1
"$tmp/bin/ffmpeg" -hide_banner -encoders | grep -qw libx264 || { echo 'ffmpeg build lacks libx264' >&2; exit 1; }
install -m 0755 "$tmp/bin/ffmpeg" "$DEST/ffmpeg"
install -m 0755 "$tmp/bin/ffprobe" "$DEST/ffprobe"
echo "installed: $DEST/ffmpeg and $DEST/ffprobe"
"$DEST/ffmpeg" -version | head -1

