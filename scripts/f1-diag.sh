#!/usr/bin/env bash
# Recipe 7 helper: diagnostics bundle for your AI copilot.
# Gathers what an AI assistant needs to troubleshoot the kit, removes secrets,
# and saves it as one text file you can paste or attach into a chat.
#
# Usage: sudo ./f1-diag.sh [--recipe NAME] [--keep-macs] [--keep-public-ips]
#   --recipe   adds extra detail for one recipe: router, vpn, adblock, nettest, survey
#
# Removed automatically: Wi-Fi passwords, WireGuard private and preshared
# keys, any "password=" or "secret=" value, MAC addresses and public IP
# addresses (private 10.x / 192.168.x / 172.16-31.x addresses are kept, since
# they're needed to troubleshoot). Read the file before you share it anyway.

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
need_root "$@"
need_cmd perl

RECIPE=""; KEEP_MACS=0; KEEP_PUB=0
while [ $# -gt 0 ]; do
  case "$1" in
    --recipe) RECIPE="$2"; shift 2 ;;
    --keep-macs) KEEP_MACS=1; shift ;;
    --keep-public-ips) KEEP_PUB=1; shift ;;
    *) die "Unknown option: $1" ;;
  esac
done

OUT="/root/f1-diag-$(date +%Y%m%d-%H%M%S).txt"

section() { printf '\n### %s\n```\n' "$1"; }
endsec()  { printf '```\n'; }
run()     { section "$1"; shift; "$@" 2>&1 | head -n 120 || true; endsec; }

collect() {
  echo "# Flipper One diagnostics (Starter Kit, unofficial)"
  echo "Generated: $(date -Is)"
  run "OS" cat /etc/os-release
  run "Kernel" uname -a
  run "Uptime and load" uptime
  run "Disk" df -h /
  run "Interfaces" ip -br addr
  run "Routes" ip route
  if command -v nmcli >/dev/null 2>&1; then
    run "NetworkManager devices" nmcli dev status
    run "Active connections" nmcli -f NAME,TYPE,DEVICE,STATE con show --active
  fi
  command -v iw >/dev/null 2>&1 && run "Wireless" iw dev
  run "Failed services" systemctl --failed --no-pager
  run "Errors this boot (last 60)" journalctl -p err -b --no-pager -n 60
  if [ -d "$KIT_DIR" ]; then
    for f in "$KIT_DIR"/*; do [ -f "$f" ] && run "Kit setting: $(basename "$f")" cat "$f"; done
  fi
  [ -f "$KIT_LOG" ] && run "Kit log (last 80 lines)" tail -n 80 "$KIT_LOG"

  case "$RECIPE" in
    router)
      run "Hotspot connection" nmcli con show f1-hotspot
      run "Upstream connection" nmcli con show f1-upstream
      run "NAT rules" nft list ruleset ;;
    vpn)
      run "WireGuard status" wg show
      [ -f /etc/wireguard/f1home.conf ] && run "WireGuard config" cat /etc/wireguard/f1home.conf
      run "Route to 1.1.1.1" ip route get 1.1.1.1 ;;
    adblock)
      run "AdGuard Home status" /opt/AdGuardHome/AdGuardHome -s status
      run "DNS listeners" ss -lunp 'sport = :53'
      [ -f /etc/NetworkManager/dnsmasq-shared.d/f1-adguard.conf ] && \
        run "Hotspot DNS hand-off" cat /etc/NetworkManager/dnsmasq-shared.d/f1-adguard.conf ;;
    nettest)
      LATEST="$(find /var/log/f1-kit -name 'nettest-*.txt' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -n 1 | cut -d' ' -f2-)"
      [ -n "$LATEST" ] && run "Latest network report" cat "$LATEST" ;;
    survey)
      run "Current Wi-Fi link" iw dev "$(wifi_iface)" link ;;
    "") ;;
    *) warn "Unknown recipe '$RECIPE' (use router, vpn, adblock, nettest or survey)" ;;
  esac
}

redact() {
  KEEP_MACS="$KEEP_MACS" KEEP_PUB="$KEEP_PUB" perl -pe '
    # Secrets: key = value, key: value, key=value
    s/((?:psk|password|passphrase|secret|private\s*key|preshared\s*key|wifi-sec\.psk|token)\s*[:=]\s*)\S+/${1}[REDACTED]/ig;
    # MAC addresses
    s/\b(?:[0-9a-f]{2}[:-]){5}[0-9a-f]{2}\b/xx:xx:xx:xx:xx:xx/ig unless $ENV{KEEP_MACS};
    # Public IPv4 addresses (keep private, loopback, link-local, CGNAT and 0/255 masks)
    unless ($ENV{KEEP_PUB}) {
      s{\b(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})\b}{
        my ($a,$b)=($1,$2);
        ($a==10 || $a==127 || $a==0 || $a==255 || ($a==192&&$b==168) || ($a==172&&$b>=16&&$b<=31)
          || ($a==169&&$b==254) || ($a==100&&$b>=64&&$b<=127)) ? "$1.$2.$3.$4" : "[public-ip]"
      }ge;
    }
  '
}

collect | redact > "$OUT"
chmod 600 "$OUT"
info "Saved $OUT ($(wc -l < "$OUT") lines). Read it, then paste it after one of the prompts in ai/PROMPTS.md."
