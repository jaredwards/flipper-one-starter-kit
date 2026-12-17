#!/usr/bin/env bash
# Recipe 4: Ad blocking for everything behind the Flipper.
# Installs AdGuard Home and makes it the DNS server for devices on the
# travel-router network (recipe 2). Works best with the travel router on.
#
# Usage:
#   sudo ./f1-adblock.sh install     # installs AdGuard Home, wires it to the hotspot
#   sudo ./f1-adblock.sh uninstall
#   sudo ./f1-adblock.sh status
#
# After install, open http://<flipper-lan-ip>:3000 from a device on the
# hotspot to finish AdGuard Home's first-run setup (pick port 53 for DNS,
# bind to the LAN address shown below).

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
need_root "$@"
need_cmd curl

CMD="${1:-status}"
AGH_DIR=/opt/AdGuardHome
NM_DROPIN=/etc/NetworkManager/dnsmasq-shared.d/f1-adguard.conf
# NetworkManager's default address for shared (hotspot) networks:
LAN_IP="${F1_LAN_IP:-10.42.0.1}"

case "$CMD" in
  install)
    if [ ! -x "$AGH_DIR/AdGuardHome" ]; then
      info "Downloading AdGuard Home's official installer from GitHub"
      INSTALLER="$(mktemp)"
      curl -fsSL https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh -o "$INSTALLER"
      warn "About to run the AdGuard Home installer ($INSTALLER). You can read it first: less $INSTALLER"
      confirm "Run it now?" || die "Stopped before installing."
      sh "$INSTALLER" -v
      rm -f "$INSTALLER"
    else
      info "AdGuard Home already installed"
    fi
    # Hand DNS on the hotspot to AdGuard: turn off dnsmasq's own DNS, keep its
    # DHCP, and tell clients to use the Flipper's LAN address for DNS.
    mkdir -p "$(dirname "$NM_DROPIN")"
    printf 'port=0\ndhcp-option=option:dns-server,%s\n' "$LAN_IP" > "$NM_DROPIN"
    if grep -qE '^f1-(hotspot|lan-out)$' <<< "$(nmcli -t -f NAME con show --active)"; then
      for c in f1-hotspot f1-lan-out; do nmcli con up "$c" >/dev/null 2>&1 || true; done
      info "Hotspot restarted with AdGuard as its DNS"
    else
      warn "Travel router isn't on. Start it (recipe 2), and devices will get AdGuard DNS automatically."
    fi
    info "Finish setup at http://$LAN_IP:3000 (bind DNS to $LAN_IP, port 53)"
    ;;
  uninstall)
    [ -x "$AGH_DIR/AdGuardHome" ] && "$AGH_DIR/AdGuardHome" -s uninstall || true
    rm -rf "$AGH_DIR" "$NM_DROPIN"
    for c in f1-hotspot f1-lan-out; do nmcli con up "$c" >/dev/null 2>&1 || true; done
    info "AdGuard Home removed; hotspot DNS back to normal."
    ;;
  status)
    if [ -x "$AGH_DIR/AdGuardHome" ]; then "$AGH_DIR/AdGuardHome" -s status || true; else echo "Not installed."; fi
    ;;
  *) die "Command must be install, uninstall or status." ;;
esac
