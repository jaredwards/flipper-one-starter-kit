#!/usr/bin/env bash
# Recipe 2: Travel router.
# Takes hotel/cafe internet in on one side and gives your devices a private
# network on the other. NetworkManager does NAT and DHCP for you.
#
# Modes:
#   wired-in   Hotel Ethernet into port 1  ->  your own Wi-Fi hotspot out
#   wifi-in    Hotel Wi-Fi in              ->  Ethernet port 2 out (to a laptop or switch)
#
# Usage:
#   sudo ./f1-travel-router.sh wired-in --ssid MyTravelNet --pass 'long passphrase'
#   sudo ./f1-travel-router.sh wifi-in  --upstream "Hotel WiFi" [--upstream-pass 'xyz']
#   sudo ./f1-travel-router.sh off
#   sudo ./f1-travel-router.sh status
#
# Captive portals (hotel sign-in pages): in wifi-in mode, open any web page on
# the laptop behind the Flipper and the portal usually appears there.

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
need_root "$@"
need_cmd nmcli network-manager
need_cmd iw

MODE="${1:-}"; shift || true
SSID=""; PASS=""; UP_SSID=""; UP_PASS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --ssid) SSID="$2"; shift 2 ;;
    --pass) PASS="$2"; shift 2 ;;
    --upstream) UP_SSID="$2"; shift 2 ;;
    --upstream-pass) UP_PASS="$2"; shift 2 ;;
    *) die "Unknown option: $1" ;;
  esac
done

WIFI="$(wifi_iface)"
mapfile -t ETH < <(eth_ifaces)

off() {
  for c in f1-hotspot f1-lan-out f1-upstream; do
    if grep -qx "$c" <<< "$(nmcli -t -f NAME con show)"; then
      nmcli con delete "$c" >/dev/null && info "Removed $c"
    fi
  done
  return 0
}

case "$MODE" in
  wired-in)
    [ -n "$WIFI" ] || die "No Wi-Fi interface found."
    [ "${#ETH[@]}" -ge 1 ] || die "No Ethernet port found."
    [ -n "$SSID" ] && [ "${#PASS}" -ge 12 ] || die "Give --ssid and a --pass of at least 12 characters."
    off
    nmcli dev set "${ETH[0]}" managed yes
    nmcli dev connect "${ETH[0]}" >/dev/null || warn "Port ${ETH[0]} has no link yet; plug in the hotel cable."
    nmcli con add type wifi ifname "$WIFI" con-name f1-hotspot autoconnect yes ssid "$SSID" \
      802-11-wireless.mode ap 802-11-wireless.band a \
      wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$PASS" \
      ipv4.method shared ipv6.method disabled >/dev/null
    if ! nmcli con up f1-hotspot >/dev/null 2>&1; then
      warn "5 GHz hotspot didn't start (some regions or chips limit 5 GHz AP mode). Falling back to 2.4 GHz."
      nmcli con modify f1-hotspot 802-11-wireless.band bg
      nmcli con up f1-hotspot >/dev/null
    fi
    save_config travel-router "mode=wired-in ssid=$SSID wan=${ETH[0]} lan=$WIFI"
    info "Hotspot '$SSID' is up on $WIFI. Internet comes in on ${ETH[0]}."
    ;;
  wifi-in)
    [ -n "$WIFI" ] || die "No Wi-Fi interface found."
    [ "${#ETH[@]}" -ge 2 ] || die "Need two Ethernet ports; found ${#ETH[@]}."
    [ -n "$UP_SSID" ] || die "Give --upstream \"Network name\"."
    off
    if [ -n "$UP_PASS" ]; then
      nmcli dev wifi connect "$UP_SSID" password "$UP_PASS" ifname "$WIFI" name f1-upstream >/dev/null
    else
      nmcli dev wifi connect "$UP_SSID" ifname "$WIFI" name f1-upstream >/dev/null
    fi
    LAN="${ETH[1]}"
    nmcli con add type ethernet ifname "$LAN" con-name f1-lan-out autoconnect yes \
      ipv4.method shared ipv6.method disabled >/dev/null
    nmcli con up f1-lan-out >/dev/null || warn "Nothing plugged into $LAN yet."
    save_config travel-router "mode=wifi-in upstream=$UP_SSID wan=$WIFI lan=$LAN"
    info "Connected to '$UP_SSID'. Plug your laptop into $LAN."
    ;;
  off)
    off; info "Travel router off."
    ;;
  status|"")
    nmcli -f NAME,DEVICE,STATE con show --active
    ;;
  *) die "Mode must be wired-in, wifi-in, off or status." ;;
esac
