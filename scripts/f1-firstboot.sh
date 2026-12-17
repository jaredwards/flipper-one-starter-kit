#!/usr/bin/env bash
# Recipe 1: Day one hardening and backup.
# - Updates packages
# - Sets a hostname
# - Installs your SSH public key and (optionally) turns off password logins
# - Turns on automatic security updates
# - Takes a backup of /etc you can restore later
#
# Usage: sudo ./f1-firstboot.sh [--hostname NAME] [--pubkey "ssh-ed25519 AAAA..."] [--no-password-ssh]
#        sudo ./f1-firstboot.sh --restore /root/f1-backup-YYYYmmdd-HHMMSS.tar.gz

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
need_root "$@"

HOSTNAME_NEW=""; PUBKEY=""; NO_PW_SSH=0; RESTORE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --hostname) HOSTNAME_NEW="$2"; shift 2 ;;
    --pubkey) PUBKEY="$2"; shift 2 ;;
    --no-password-ssh) NO_PW_SSH=1; shift ;;
    --restore) RESTORE="$2"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
done

if [ -n "$RESTORE" ]; then
  [ -f "$RESTORE" ] || die "No such backup: $RESTORE"
  confirm "Restore /etc from $RESTORE? This overwrites current settings." || exit 0
  tar -xzf "$RESTORE" -C /
  info "Restored. Reboot to apply: sudo reboot"
  exit 0
fi

info "Updating packages (this can take a few minutes)"
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get -y upgrade >/dev/null

if [ -n "$HOSTNAME_NEW" ]; then
  hostnamectl set-hostname "$HOSTNAME_NEW"
  info "Hostname set to $HOSTNAME_NEW"
fi

TARGET_USER="${SUDO_USER:-root}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
if [ -n "$PUBKEY" ]; then
  install -d -m 700 -o "$TARGET_USER" -g "$TARGET_USER" "$TARGET_HOME/.ssh"
  touch "$TARGET_HOME/.ssh/authorized_keys"
  grep -qxF "$PUBKEY" "$TARGET_HOME/.ssh/authorized_keys" || echo "$PUBKEY" >> "$TARGET_HOME/.ssh/authorized_keys"
  chown "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.ssh/authorized_keys"
  chmod 600 "$TARGET_HOME/.ssh/authorized_keys"
  info "SSH key installed for $TARGET_USER"
fi

if [ "$NO_PW_SSH" = "1" ]; then
  [ -s "$TARGET_HOME/.ssh/authorized_keys" ] || die "Refusing to turn off password SSH with no key installed (you'd lock yourself out)."
  mkdir -p /etc/ssh/sshd_config.d
  printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\n' > /etc/ssh/sshd_config.d/10-f1-kit.conf
  systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
  info "Password SSH logins turned off (key only)"
fi

need_cmd unattended-upgrade unattended-upgrades
dpkg-reconfigure -f noninteractive unattended-upgrades >/dev/null 2>&1 || true
info "Automatic security updates on"

BACKUP="/root/f1-backup-$(date +%Y%m%d-%H%M%S).tar.gz"
tar -czf "$BACKUP" -C / etc 2>/dev/null
info "Backup of /etc saved to $BACKUP (copy it off the device too)"

if grep -q ' P ' <<< "$(passwd -S "$TARGET_USER" 2>/dev/null)"; then
  warn "Reminder: if you're still on the default password, change it now with: passwd"
fi
info "Day one done."
