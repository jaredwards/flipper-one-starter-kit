#!/usr/bin/env bash
# f1-camfinder.sh: Is there a camera in this room? Listen for the Wi-Fi and
# Bluetooth signals that cheap hidden cameras give off, then walk the room
# with a beep that speeds up as you get closer.
#
#   sudo ./f1-camfinder.sh scan [SECONDS]      listen, then list anything camera-like, strongest first
#   sudo ./f1-camfinder.sh find <MAC> [MIN]    hot/cold: beeps faster as that signal gets stronger
#   ./f1-camfinder.sh scan --file <iw-output>  read a saved 'iw dev wlan0 scan' dump instead of the radio
#   ./f1-camfinder.sh tips                     the free checks that need no radio at all
#
# Listen only. The Wi-Fi scan is passive (no probe requests): the radio only
# receives beacons that every phone nearby can already see. Nothing joins,
# pairs, logs in, or sends anything to any device. Nothing is saved unless you
# redirect the output yourself.
#
# Runs today on a Raspberry Pi or Linux laptop with Wi-Fi (Bluetooth optional),
# and on Flipper One (Debian, MediaTek Wi-Fi + Bluetooth) when it ships.
# Install 'ieee-data' (sudo apt install ieee-data) to see maker names.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

# Network and device names that camera apps and camera chips use when they
# broadcast their own setup hotspot or advert (case-insensitive).
NAME_RE='cam|ipc|esp_|esp32|espressif|mv[0-9]{6,}|smartlife|smart_life|tapo_cam|ezviz|hdwifi|lookcam|v380|yi-|wyze|arlo|blink|spy|dvr|nvr'
# Makers whose chips or products show up in cheap Wi-Fi cameras. A match is a
# reason to look closer, not proof: the same chips sit in smart plugs and bulbs.
MAKER_HIGH='hikvision|dahua|foscam|reolink|wyze|arlo|ezviz|amcrest|wansview|uniview|xiongmai|hangzhou xiongmai'
MAKER_MED='espressif|tuya|beken|realtek semiconductor'
OUI_DB="${F1_OUI_DB:-/usr/share/ieee-data/oui.txt}"

maker_of() {  # maker_of <mac> -> vendor name or empty
  local p; p="$(tr -d ':-' <<< "${1:0:8}" | tr '[:lower:]' '[:upper:]')"
  [ -r "$OUI_DB" ] || return 0
  awk -v p="$p" '$1==p && /\(base 16\)/ {sub(/^[^)]*\)[ \t]*/, ""); print; exit}' "$OUI_DB"
}

grade() {  # grade <name> <maker> -> "HIGH|reason", "MED|reason" or ""
  local name="$1" maker="$2"
  if [ -n "$maker" ] && grep -Eiq "$MAKER_HIGH" <<< "$maker"; then echo "HIGH|camera maker: $maker"; return; fi
  if grep -Eiq "$NAME_RE" <<< "$name"; then echo "HIGH|camera or setup-hotspot name"; return; fi
  if [ -n "$maker" ] && grep -Eiq "$MAKER_MED" <<< "$maker"; then echo "MED|IoT chip maker: $maker"; return; fi
}

parse_iw() {  # stdin: 'iw dev X scan' output -> mac<TAB>signal<TAB>ssid
  awk '
    /^BSS /{ if (b) print b "\t" s "\t" n; b=substr($2,1,17); s=""; n="" }
    /signal:/{ s=int($2) }
    /^[ \t]*SSID:/{ sub(/^[ \t]*SSID: ?/,""); n=$0 }
    END{ if (b) print b "\t" s "\t" n }'
}

wifi_listen() {  # wifi_listen <seconds> -> raw iw output, repeated passive scans
  local dev end; dev="$(wifi_iface)"
  [ -n "$dev" ] || die "No Wi-Fi interface found."
  end=$((SECONDS + $1))
  while [ "$SECONDS" -lt "$end" ]; do iw dev "$dev" scan passive 2>/dev/null || true; done
}

ble_listen() {  # ble_listen <seconds> -> mac<TAB>signal<TAB>name
  command -v bluetoothctl >/dev/null 2>&1 || return 0
  bluetoothctl --timeout "$1" scan on >/dev/null 2>&1 || true
  bluetoothctl devices 2>/dev/null | while read -r _ mac name; do
    local rssi; rssi="$(bluetoothctl info "$mac" 2>/dev/null | awk '/RSSI:/{print $2; exit}')"
    printf '%s\t%s\t%s\n' "$mac" "${rssi:-}" "$name"
  done
}

report() {  # stdin: kind<TAB>mac<TAB>signal<TAB>name -> ranked table of flagged devices
  local rows=() kind mac sig name maker g
  while IFS=$'\t' read -r kind mac sig name; do
    [ -n "$mac" ] || continue
    maker="$(maker_of "$mac")"
    g="$(grade "$name" "$maker")"
    [ -n "$g" ] || continue
    rows+=("${sig:--100}"$'\t'"${g%%|*}"$'\t'"$kind"$'\t'"$mac"$'\t'"${name:-(hidden name)}"$'\t'"${g#*|}")
  done
  echo
  if [ "${#rows[@]}" -eq 0 ]; then
    info "Nothing camera-like heard. Still do the free checks: $0 tips"
    return 0
  fi
  printf '%-6s %-5s %-5s %-17s %-24s %s\n' "dBm" "LEVEL" "TYPE" "MAC" "NAME" "WHY"
  printf '%s\n' "${rows[@]}" | sort -t$'\t' -k1,1nr | awk -F'\t' '!seen[$4]++' | \
    while IFS=$'\t' read -r sig lvl kind mac name why; do
      printf '%-6s %-5s %-5s %-17s %-24.24s %s\n' "$sig" "$lvl" "$kind" "$mac" "$name" "$why"
    done
  echo
  echo "Strongest first: closer than -50 dBm usually means the same room."
  echo "Next: sudo $0 find <MAC>   and walk the room until the beeps are fastest."
}

cmd_scan() {
  local secs=20 file=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --file) file="$2"; shift 2 ;;
      *) secs="$1"; shift ;;
    esac
  done
  if [ -n "$file" ]; then
    [ -r "$file" ] || die "Can't read $file"
    info "Reading saved scan: $file"
    parse_iw < "$file" | sed 's/^/wifi\t/' | report
    return
  fi
  need_root "scan"; need_cmd iw
  info "Listening for ${secs}s (Wi-Fi passive, then Bluetooth adverts). Stand in the middle of the room."
  {
    wifi_listen "$secs" | parse_iw | sed 's/^/wifi\t/'
    ble_listen "$((secs / 2 + 5))" | sed 's/^/ble\t/'
  } | report
}

cmd_find() {
  local target="${1:-}" mins="${2:-5}" dev end last="" s bar n
  [ -n "$target" ] || die "Usage: sudo $0 find <MAC> [MINUTES]  (take the MAC from 'scan')"
  need_root "find"; need_cmd iw
  dev="$(wifi_iface)"; [ -n "$dev" ] || die "No Wi-Fi interface found."
  target="$(tr '[:upper:]' '[:lower:]' <<< "$target")"
  info "Tracking $target for $mins min. Walk slowly; it updates every scan. Ctrl-C to stop."
  end=$((SECONDS + mins * 60))
  while [ "$SECONDS" -lt "$end" ]; do
    s="$(iw dev "$dev" scan passive 2>/dev/null | parse_iw | awk -F'\t' -v t="$target" 'tolower($1)==t {print $2; exit}')"
    if [ -z "$s" ]; then printf '  %-8s %s\n' "--" "not heard this pass"; continue; fi
    # -90 dBm (far) .. -30 dBm (on top of it) -> 1..12 blocks and beeps
    n=$(( (s + 90) / 5 )); [ "$n" -lt 1 ] && n=1; [ "$n" -gt 12 ] && n=12
    bar="$(printf '%*s' "$n" '' | tr ' ' '#')"
    hint=""; [ -n "$last" ] && { [ "$s" -gt "$last" ] && hint="warmer"; [ "$s" -lt "$last" ] && hint="colder"; }
    printf '  %-8s %-12s %s\n' "$s dBm" "$bar" "$hint"
    for _ in $(seq 1 "$n"); do printf '\a'; sleep 0.08; done
    last="$s"
  done
}

cmd_tips() {
  cat <<'EOF'
Free checks, no radio needed:
  1. Lights off, then look around the room through your phone's FRONT camera.
     Night-vision cameras glow with infrared your eyes can't see; many phones show it.
  2. Shine a flashlight across smoke detectors, clocks, chargers and vents.
     A camera lens reflects a small, sharp point of light back at you.
  3. Look at anything pointed at the bed or shower that doesn't need to be there.
Found one? Don't touch it. Take a photo, leave, and report it to the host platform and local police.
EOF
}

case "${1:-}" in
  scan) shift; cmd_scan "$@" ;;
  find) shift; cmd_find "$@" ;;
  tips) cmd_tips ;;
  *) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
