#!/usr/bin/env bash
# Shared helpers for the Starter Kit for Flipper One (unofficial).
# Sourced by the other scripts; not meant to be run directly.

set -euo pipefail

KIT_NAME="f1-kit"
KIT_DIR="/etc/${KIT_NAME}"
KIT_LOG="/var/log/${KIT_NAME}.log"

c_reset=$'\033[0m'; c_green=$'\033[32m'; c_yellow=$'\033[33m'; c_red=$'\033[31m'

info()  { printf '%s[ok]%s %s\n'   "$c_green"  "$c_reset" "$*"; log "INFO $*"; }
warn()  { printf '%s[!!]%s %s\n'   "$c_yellow" "$c_reset" "$*" >&2; log "WARN $*"; }
die()   { printf '%s[xx]%s %s\n'   "$c_red"    "$c_reset" "$*" >&2; log "FAIL $*"; exit 1; }
log()   { [ -w "$(dirname "$KIT_LOG")" ] && printf '%s %s\n' "$(date -Is)" "$*" >> "$KIT_LOG" || true; }

need_root() {
  [ "$(id -u)" -eq 0 ] || die "Run this with sudo: sudo $0 $*"
}

need_cmd() {
  # need_cmd <command> [debian-package]
  local cmd="$1" pkg="${2:-$1}"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    info "Installing $pkg"
    DEBIAN_FRONTEND=noninteractive apt-get install -y "$pkg" >/dev/null
  fi
}

confirm() {
  # confirm "Question?"  -> returns 0 on yes. Set F1_YES=1 to skip prompts.
  [ "${F1_YES:-0}" = "1" ] && return 0
  local reply
  read -r -p "$1 [y/N] " reply
  [[ "$reply" =~ ^[Yy]$ ]]
}

wifi_iface() {
  # First wireless interface name (e.g. wlan0), or empty.
  { iw dev 2>/dev/null || true; } | awk '/Interface/ {print $2; exit}'
}

eth_ifaces() {
  # Wired interfaces, one per line (Flipper One has two Gigabit ports).
  for d in /sys/class/net/*; do
    local n; n="$(basename "$d")"
    [ -d "$d/wireless" ] && continue
    [ "$n" = "lo" ] && continue
    [ -e "$d/device" ] || continue
    echo "$n"
  done
}

is_private_cidr() {
  # True if the CIDR is in RFC 1918 private space. Used to keep scans on
  # the owner's own network only.
  local ip="${1%/*}"
  [[ "$ip" =~ ^10\. ]] || [[ "$ip" =~ ^192\.168\. ]] || \
  [[ "$ip" =~ ^172\.(1[6-9]|2[0-9]|3[0-1])\. ]]
}

save_config() {
  # save_config <name> <content>
  mkdir -p "$KIT_DIR"
  printf '%s\n' "$2" > "$KIT_DIR/$1"
  chmod 600 "$KIT_DIR/$1"
}
