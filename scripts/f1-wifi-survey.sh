#!/usr/bin/env bash
# Recipe 6: Wi-Fi survey of your own home.
# Two modes:
#   channels  Lists nearby networks by channel so you can pick the least
#             crowded channel for your own router.
#   rooms     Walk room to room; at each stop it logs how strong YOUR Wi-Fi
#             is there. Ends with a ranked list of weak spots (good for
#             deciding where a mesh node or extender should go).
#
# Usage:
#   sudo ./f1-wifi-survey.sh channels
#   sudo ./f1-wifi-survey.sh rooms        # saves survey-<time>.csv in the current folder
#
# Passive only: it reads beacons any phone can see. It does not join,
# disrupt or capture traffic from other networks.

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
need_root "$@"
need_cmd iw

WIFI="$(wifi_iface)"
[ -n "$WIFI" ] || die "No Wi-Fi interface found."
MODE="${1:-channels}"

scan() {
  # Prints: channel<TAB>signal_dBm<TAB>ssid
  iw dev "$WIFI" scan 2>/dev/null | awk '
    /^BSS / {if (ssid!="" || ch!="") print ch "\t" sig "\t" ssid; ssid=""; ch=""; sig=""}
    /signal:/ {sig=$2}
    /SSID:/ {sub(/^[ \t]*SSID: ?/, ""); ssid=$0}
    /DS Parameter set: channel/ {ch=$NF}
    /primary channel:/ {ch=$NF}
    END {if (ssid!="" || ch!="") print ch "\t" sig "\t" ssid}'
}

case "$MODE" in
  channels)
    info "Scanning (takes a few seconds)..."
    DATA="$(scan)"
    echo
    printf '%-8s %-9s %s\n' "Channel" "Networks" "Strongest nearby (dBm)"
    echo "$DATA" | awk -F'\t' '$1!="" {n[$1]++; if (!($1 in best) || $2>best[$1]) best[$1]=$2}
      END {for (c in n) printf "%-8s %-9s %s\n", c, n[c], best[c]}' | sort -n
    echo
    echo "Tip: on 2.4 GHz use 1, 6 or 11, whichever has the fewest strong neighbours."
    echo "On 5 GHz, pick a channel with no network stronger than about -70 dBm."
    ;;
  rooms)
    MY_SSID="$(iw dev "$WIFI" link | awk -F': ' '/SSID/ {print $2}')"
    [ -n "$MY_SSID" ] || die "Connect the Flipper to your home Wi-Fi first."
    OUT="survey-$(date +%Y%m%d-%H%M%S).csv"
    echo "room,signal_dbm,tx_bitrate" > "$OUT"
    info "Surveying '$MY_SSID'. Type a room name at each stop; press Enter on an empty line to finish."
    while true; do
      read -r -p "Room name: " ROOM
      [ -z "$ROOM" ] && break
      SUM=0; N=0
      for _ in 1 2 3 4 5; do
        S="$(iw dev "$WIFI" link | awk '/signal:/ {print $2}')"
        [ -n "$S" ] && SUM=$((SUM + S)) && N=$((N + 1))
        sleep 1
      done
      [ "$N" -gt 0 ] || { warn "Lost the connection here: that's a dead zone."; echo "\"$ROOM\",-100,0" >> "$OUT"; continue; }
      AVG=$((SUM / N))
      RATE="$(iw dev "$WIFI" link | awk '/tx bitrate:/ {print $3}')"
      echo "\"$ROOM\",$AVG,${RATE:-0}" >> "$OUT"
      if   [ "$AVG" -ge -60 ]; then Q="great"
      elif [ "$AVG" -ge -70 ]; then Q="fine"
      elif [ "$AVG" -ge -80 ]; then Q="weak"
      else Q="dead zone"; fi
      echo "  $ROOM: $AVG dBm ($Q)"
    done
    echo
    echo "Weakest rooms first:"
    tail -n +2 "$OUT" | sort -t, -k2,2n | head -5 | awk -F, '{printf "  %-20s %s dBm\n", $1, $2}'
    info "Saved $OUT"
    ;;
  *) die "Mode must be channels or rooms." ;;
esac
