#!/usr/bin/env bash
# f1-glasses.sh: Are there camera glasses near you? Listen for the Bluetooth
# adverts that smart glasses send out, and flag the makers behind them.
#
#   sudo ./f1-glasses.sh scan [SECONDS]        listen, then list any glasses-maker adverts, strongest first
#   sudo ./f1-glasses.sh watch [MINUTES]       keep listening; beep when a new one shows up
#   ./f1-glasses.sh scan --file <btmon-log>    read a saved 'btmon' log instead of the radio
#   ./f1-glasses.sh ids                        print the company IDs it looks for
#
# How it works: every Bluetooth Low Energy advert can carry a "manufacturer
# data" field that starts with a company ID assigned by the Bluetooth SIG.
# Smart glasses keep advertising to stay in touch with their phone app, and
# their adverts carry their maker's ID. Idea and ID list from the open-source
# Nearby Glasses app by Yves Jeanrenaud (github.com/yjeanrenaud/yj_nearbyglasses).
#
# Listen only. The scan is passive: the radio only receives adverts that every
# phone nearby already hears. It never sends a scan request, never pairs or
# connects, and nothing is saved unless you redirect the output yourself.
#
# A match means "a device from this maker is near", not "someone is filming
# you". The same IDs are on VR headsets and other gear from those makers.
#
# Runs today on a Raspberry Pi or Linux laptop with Bluetooth, and on Flipper
# One (Debian, MediaTek Wi-Fi + Bluetooth) when it ships.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

# Bluetooth SIG company IDs (decimal = what btmon prints) -> label.
# Override or extend with F1_GLASSES_IDS="427:Meta,1422:Meta Tech,..."
DEFAULT_IDS="427:Meta Platforms,1422:Meta Platforms Technologies,3411:Luxottica (Ray-Ban Meta),962:Snap (Spectacles)"
IDS="${F1_GLASSES_IDS:-$DEFAULT_IDS}"
NEAR_DBM="${F1_NEAR_DBM:--75}"   # roughly 3-10 m indoors, 10-15 m outside

label_of() {  # label_of <decimal id> -> label or empty
  tr ',' '\n' <<< "$IDS" | awk -F: -v id="$1" '$1==id {print $2; exit}'
}

parse_btmon() {  # stdin: btmon text -> mac<TAB>rssi<TAB>company_id   (one line per advert with a company ID)
  awk '
    /Advertising Report/ { mac=""; co=""; rssi="" }
    /^[ \t]+Address: / && mac=="" { mac=$2 }
    /^[ \t]+Company: / { if (match($0, /\(([0-9]+)\)[ \t]*$/)) co=substr($0, RSTART+1, RLENGTH-2) }
    /^[ \t]+RSSI: / { rssi=$2; if (mac!="" && co!="") print mac "\t" rssi "\t" co; mac=""; co="" }'
}

listen() {  # listen <seconds> -> btmon text, while a passive LE scan runs
  need_root "scan"
  need_cmd btmon bluez
  command -v hcitool >/dev/null 2>&1 || die "Needs 'hcitool' for a passive scan (Debian/Ubuntu: sudo apt install bluez; on newer releases also bluez-deprecated if packaged)."
  local hci="${F1_HCI:-hci0}" mon scan
  hciconfig "$hci" up 2>/dev/null || true
  btmon -i "$hci" 2>/dev/null & mon=$!
  hcitool -i "$hci" lescan --passive --duplicates >/dev/null 2>&1 & scan=$!
  sleep "$1"
  kill "$scan" "$mon" 2>/dev/null || true
  wait "$scan" "$mon" 2>/dev/null || true
}

report() {  # stdin: mac<TAB>rssi<TAB>id -> ranked table of glasses-maker adverts
  local rows=() mac rssi id lab
  while IFS=$'\t' read -r mac rssi id; do
    lab="$(label_of "$id")"; [ -n "$lab" ] || continue
    rows+=("$rssi"$'\t'"$mac"$'\t'"$lab")
  done
  echo
  if [ "${#rows[@]}" -eq 0 ]; then
    info "No glasses-maker adverts heard."
    return 0
  fi
  printf '%-7s %-17s %-6s %s\n' "dBm" "ADDRESS" "NEAR?" "MAKER"
  # Strongest reading per address, strongest first.
  printf '%s\n' "${rows[@]}" | sort -t$'\t' -k1,1nr | awk -F'\t' '!seen[$2]++' | \
    while IFS=$'\t' read -r rssi mac lab; do
      near="no"; [ "$rssi" -ge "$NEAR_DBM" ] && near="YES"
      printf '%-7s %-17s %-6s %s\n' "$rssi" "$mac" "$near" "$lab"
    done
  echo
  echo "NEAR = stronger than $NEAR_DBM dBm: about 3-10 m indoors."
  echo "Addresses change every few minutes on purpose, so one pair can show up twice."
  echo "A match means a device from that maker is close by, not that anyone is recording."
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
    info "Reading saved log: $file"
    parse_btmon < "$file" | report
    return
  fi
  info "Listening for ${secs}s (Bluetooth adverts, passive)."
  listen "$secs" | parse_btmon | report
}

cmd_watch() {
  local mins="${1:-10}" end seen="" mac rssi id lab
  end=$((SECONDS + mins * 60))
  info "Watching for $mins min. Beeps when a glasses-maker advert shows up. Ctrl-C to stop."
  while [ "$SECONDS" -lt "$end" ]; do
    while IFS=$'\t' read -r mac rssi id; do
      lab="$(label_of "$id")"; [ -n "$lab" ] || continue
      [ "$rssi" -ge "$NEAR_DBM" ] || continue
      case " $seen " in *" $mac "*) continue ;; esac
      seen="$seen $mac"
      printf '%s  %-7s %-17s %s\n' "$(date +%H:%M:%S)" "$rssi" "$mac" "$lab"
      printf '\a'
    done < <(listen 8 | parse_btmon)
  done
}

cmd_ids() {
  echo "Company IDs this script flags (Bluetooth SIG assigned numbers):"
  tr ',' '\n' <<< "$IDS" | while IFS=: read -r id lab; do
    printf '  0x%04X  %-5s %s\n' "$id" "$id" "$lab"
  done
  echo "Add your own: F1_GLASSES_IDS=\"427:Meta,9999:Other\" sudo $0 scan"
}

case "${1:-}" in
  scan) shift; cmd_scan "$@" ;;
  watch) shift; cmd_watch "$@" ;;
  ids) cmd_ids ;;
  *) sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
