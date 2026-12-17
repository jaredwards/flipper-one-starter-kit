#!/usr/bin/env bash
# Recipe 3: VPN home.
# Makes a WireGuard tunnel from the Flipper back to your home network, so you
# browse as if you were at home and can reach your home devices.
# You need a WireGuard server at home (many routers have one built in, or run
# one on a home server) and its public key, address and port.
#
# Usage:
#   sudo ./f1-wireguard-home.sh setup --endpoint home.example.com:51820 \
#        --server-pubkey 'BASE64KEY=' --address 10.8.0.5/32 [--dns 192.168.1.1] [--split 192.168.1.0/24]
#   sudo ./f1-wireguard-home.sh up | down | status
#
# --split routes only your home subnet through the tunnel; without it, all
# traffic goes home (best on untrusted hotel Wi-Fi).
# After setup, add the printed public key as a peer on your home server.

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
need_root "$@"
need_cmd wg wireguard-tools

CMD="${1:-status}"; shift || true
CONF=/etc/wireguard/f1home.conf

case "$CMD" in
  setup)
    ENDPOINT=""; SPUB=""; ADDR=""; DNS=""; SPLIT=""
    while [ $# -gt 0 ]; do
      case "$1" in
        --endpoint) ENDPOINT="$2"; shift 2 ;;
        --server-pubkey) SPUB="$2"; shift 2 ;;
        --address) ADDR="$2"; shift 2 ;;
        --dns) DNS="$2"; shift 2 ;;
        --split) SPLIT="$2"; shift 2 ;;
        *) die "Unknown option: $1" ;;
      esac
    done
    [ -n "$ENDPOINT" ] && [ -n "$SPUB" ] && [ -n "$ADDR" ] || die "Need --endpoint, --server-pubkey and --address."
    # wg-quick needs resolvconf to set DNS; skip it when systemd-resolved provides one.
    if [ -n "$DNS" ] && ! command -v resolvconf >/dev/null 2>&1; then need_cmd resolvconf openresolv; fi
    umask 077
    mkdir -p /etc/wireguard
    if [ ! -f /etc/wireguard/f1home.key ]; then
      wg genkey > /etc/wireguard/f1home.key
    fi
    PRIV="$(cat /etc/wireguard/f1home.key)"
    PUB="$(wg pubkey < /etc/wireguard/f1home.key)"
    ALLOWED="${SPLIT:-0.0.0.0/0}"
    {
      echo "[Interface]"
      echo "PrivateKey = $PRIV"
      echo "Address = $ADDR"
      [ -n "$DNS" ] && echo "DNS = $DNS"
      echo
      echo "[Peer]"
      echo "PublicKey = $SPUB"
      echo "Endpoint = $ENDPOINT"
      echo "AllowedIPs = $ALLOWED"
      echo "PersistentKeepalive = 25"
    } > "$CONF"
    chmod 600 "$CONF"
    info "Config written to $CONF"
    echo
    echo "Add this peer on your home WireGuard server:"
    echo "  PublicKey  = $PUB"
    echo "  AllowedIPs = ${ADDR%/*}/32"
    echo
    info "Then run: sudo $0 up"
    ;;
  up)
    [ -f "$CONF" ] || die "Run setup first."
    wg-quick up f1home && systemctl enable wg-quick@f1home >/dev/null 2>&1 || true
    info "Tunnel up and set to start at boot."
    ;;
  down)
    wg-quick down f1home || true
    systemctl disable wg-quick@f1home >/dev/null 2>&1 || true
    info "Tunnel down."
    ;;
  status)
    wg show f1home 2>/dev/null || echo "Tunnel is not running."
    ;;
  *) die "Command must be setup, up, down or status." ;;
esac
