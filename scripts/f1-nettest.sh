#!/usr/bin/env bash
# Recipe 5: Network tester.
# Plug the Flipper into a wall jack or router port and get a plain-English
# report card: link speed, gateway latency, internet latency and jitter,
# DNS speed, download speed, and the devices on YOUR local network.
#
# Usage: sudo ./f1-nettest.sh [--iface eth0] [--no-scan] [--save]
#   --save writes the report to /var/log/f1-kit/nettest-<time>.txt
#
# The device list only runs on private (home/office) address ranges and only
# lists devices that answer on your own subnet. Only use it on networks you
# own or have permission to test.

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
need_root "$@"
need_cmd ip iproute2
need_cmd ping iputils-ping
need_cmd dig dnsutils
need_cmd curl
need_cmd arp-scan

IFACE=""; SCAN=1; SAVE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --iface) IFACE="$2"; shift 2 ;;
    --no-scan) SCAN=0; shift ;;
    --save) SAVE=1; shift ;;
    *) die "Unknown option: $1" ;;
  esac
done

[ -n "$IFACE" ] || IFACE="$(ip route show default | awk '{print $5; exit}')"
[ -n "$IFACE" ] || die "No default route. Is the cable plugged in?"
GW="$(ip route show default dev "$IFACE" | awk '{print $3; exit}')"
CIDR="$(ip -4 -o addr show dev "$IFACE" | awk '{print $4; exit}')"

report() {
  echo "=== Network report: $(date '+%Y-%m-%d %H:%M') ==="
  echo "Interface:  $IFACE  ($CIDR)"
  if [ -r "/sys/class/net/$IFACE/speed" ]; then
    SPEED="$(cat "/sys/class/net/$IFACE/speed" 2>/dev/null || echo '?')"
    echo "Link speed: ${SPEED} Mb/s"
    [ "$SPEED" = "100" ] && echo "  -> Only 100 Mb/s: check the cable (needs Cat5e or better) or the port."
  fi
  echo "Gateway:    $GW"

  ping_stats() {
    # ping_stats <host> -> "loss% avg_ms jitter_ms"
    ping -c 20 -i 0.2 -W 2 "$1" 2>/dev/null | awk -F'[/ ]' '
      /packet loss/ {for(i=1;i<=NF;i++) if($i ~ /%/) loss=$i}
      /rtt|round-trip/ {avg=$(NF-3); mdev=$(NF-1)}
      END {printf "%s %s %s", loss, avg, mdev}'
  }
  read -r gl ga gj <<< "$(ping_stats "$GW")"
  read -r il ia ij <<< "$(ping_stats 1.1.1.1)"
  echo "Gateway ping:  ${ga:-?} ms avg, ${gj:-?} ms jitter, ${gl:-?} loss"
  echo "Internet ping: ${ia:-?} ms avg, ${ij:-?} ms jitter, ${il:-?} loss"
  if [ -n "${ga:-}" ] && awk "BEGIN{exit !(${ga} > 10)}"; then
    echo "  -> Gateway over 10 ms on a wired link is unusual: router may be overloaded."
  fi

  DNS_MS="$(dig +stats example.com 2>/dev/null | awk '/Query time/ {print $4}')"
  echo "DNS lookup:    ${DNS_MS:-?} ms (your current DNS server)"

  BYTES=25000000
  BPS="$(curl -s -o /dev/null -w '%{speed_download}' "https://speed.cloudflare.com/__down?bytes=$BYTES" || echo 0)"
  MBPS="$(awk "BEGIN{printf \"%.0f\", $BPS*8/1000000}")"
  echo "Download:      ~${MBPS} Mb/s (25 MB test file)"

  if [ "$SCAN" = "1" ]; then
    if is_private_cidr "$CIDR"; then
      echo
      echo "Devices answering on $CIDR:"
      arp-scan --interface="$IFACE" --localnet --quiet --ignoredups 2>/dev/null \
        | awk '/^[0-9]+\./ {printf "  %-16s %-18s %s\n", $1, $2, substr($0, index($0,$3))}'
    else
      echo
      echo "Skipping device list: $CIDR is not a private home/office range."
    fi
  fi
}

if [ "$SAVE" = "1" ]; then
  mkdir -p /var/log/f1-kit
  OUT="/var/log/f1-kit/nettest-$(date +%Y%m%d-%H%M%S).txt"
  report | tee "$OUT"
  info "Saved to $OUT"
else
  report
fi
