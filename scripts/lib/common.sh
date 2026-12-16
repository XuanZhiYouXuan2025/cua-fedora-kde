#!/usr/bin/env bash
# Shared helpers for the cua-fedora-kde scripts (source this file).
# shellcheck shell=bash
set -euo pipefail

repo_root() {
  cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd
}

# Load versions.env once; explicit environment variables win.
load_versions() {
  local root
  root="$(repo_root)"
  # shellcheck disable=SC1091
  if [ -f "$root/versions.env" ]; then
    set -a
    # shellcheck disable=SC1091
    . "$root/versions.env"
    set +a
  fi
  : "${CUA_VERSION:?versions.env missing CUA_VERSION}"
  : "${CUA_GIT_SHA:?versions.env missing CUA_GIT_SHA}"
  : "${CUA_RELEASE_TAG:?versions.env missing CUA_RELEASE_TAG}"
  : "${DSH_VERSION:?versions.env missing DSH_VERSION}"
  : "${DSH_CUA_PROVIDER_VERSION:?versions.env missing DSH_CUA_PROVIDER_VERSION}"
  : "${BUNDLE_VERSION:?versions.env missing BUNDLE_VERSION}"
  : "${HELPER_PROTOCOL:?versions.env missing HELPER_PROTOCOL}"
}

die() { echo "FAIL: $*" >&2; exit 1; }
warn() { echo "WARN: $*" >&2; }
info() { echo "INFO: $*"; }

# RPM package version (without release), or empty when rpm/package is absent.
rpm_version() {
  command -v rpm >/dev/null 2>&1 || { printf ''; return 0; }
  rpm -q --qf '%{VERSION}' "$1" 2>/dev/null || true
}

running_kwin_version() {
  kwin_wayland --version 2>/dev/null | awk 'NR==1 {print $2}' || true
}

installed_kwin_version() { rpm_version kwin; }
installed_kwin_devel_version() { rpm_version kwin-devel; }

print_kwin_versions() {
  echo "KWin running: $(running_kwin_version || true)"
  echo "KWin package: $(installed_kwin_version || true)"
  echo "kwin-devel:    $(installed_kwin_devel_version || true)"
}

# Fail when running KWin and the build headers/package disagree. This is the
# usual cause of a silently unloaded helper after a dnf upgrade.
check_kwin_versions() {
  local running installed devel
  running="$(running_kwin_version)"
  installed="$(installed_kwin_version)"
  devel="$(installed_kwin_devel_version)"
  print_kwin_versions
  if [ -z "$running" ]; then
    warn "cannot read the running KWin version (kwin_wayland --version)"
    return 0
  fi
  if [ -n "$installed" ] && [ "$running" != "$installed" ]; then
    return 1
  fi
  if [ -n "$devel" ] && [ "$running" != "$devel" ]; then
    return 1
  fi
  return 0
}

# Run a privileged command via pkexec when a graphical user session exists,
# otherwise sudo. Callers only use this for installer commands.
as_root() {
  if [ "$(id -u)" = 0 ]; then
    "$@"
  elif command -v pkexec >/dev/null 2>&1 && [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
    pkexec "$@"
  else
    sudo "$@"
  fi
}

# True when version $1 >= version $2 (numeric dot components).
version_ge() {
  [ "$1" = "$2" ] && return 0
  local IFS=.
  local -a a=($1) b=($2)
  local n=${#a[@]}; [ ${#b[@]} -gt $n ] && n=${#b[@]}
  local i=0
  while [ "$i" -lt "$n" ]; do
    local x=${a[$i]:-0} y=${b[$i]:-0}
    if [ "$x" -gt "$y" ] 2>/dev/null; then return 0; fi
    if [ "$x" -lt "$y" ] 2>/dev/null; then return 1; fi
    i=$((i+1))
  done
  return 0
}
