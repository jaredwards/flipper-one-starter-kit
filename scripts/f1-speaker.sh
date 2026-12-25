#!/usr/bin/env bash
# f1-speaker.sh: When does your smart speaker send something? Watch the Wi-Fi
# traffic coming out of YOUR OWN speaker and mark every burst.
#
#   sudo ./f1-speaker.sh watch <MAC> <CHANNEL> [MINUTES]   learn its quiet level, then mark every burst
#   ./f1-speaker.sh watch --file <log>                     read a saved log instead of the radio
#
# MAC: your speaker's Wi-Fi address (Alexa app > Devices > your Echo > settings > About).
# CHANNEL: the Wi-Fi channel your speaker uses (your router's page shows it).
#
# How it works: Wi-Fi hides what a device says, but not that it is talking, or
# how much. When a speaker hears its wake word it sends sound to its maker, and
# that shows up as a burst. Researchers used the same idea in "When Speakers
# Are All Ears" (PETS 2020), measuring traffic to spot speakers waking up.
#
# Receive only. The Wi-Fi card just listens. It never joins, sends, or decrypts
# anything, and it only keeps the time and size of packets from the one address
# you give it. Use it on a speaker you own.
#
# A burst means "it sent more than usual", not "it recorded you". Music,
# updates and timers make bursts too.
#
# Needs a Wi-Fi card that supports monitor mode. Your Wi-Fi drops while it runs.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

LEARN="${F1_LEARN:-60}"            # seconds of quiet to learn from
FLOOR="${F1_FLOOR:-24000}"         # never call fewer bytes than this (in 3 s) a burst
FACTOR="${F1_FACTOR:-4}"           # a burst is this many times the busiest quiet moment

detect() {  # stdin: seconds<TAB>bytes (one line per packet, in time order) -> report
  awk -F'\t' -v learn="$LEARN" -v floor="$FLOOR" -v factor="$FACTOR" '
    function clock(s) { return sprintf("%02d:%02d", int(s / 60), s % 60) }
    function step(  sum) {                     # one second is complete
      sum = b0 + b1 + b2
      if (sec < learn) { if (sum > quiet) quiet = sum }
      else {
        if (!limit) { limit = quiet * factor; if (limit < floor) limit = floor
          printf "Quiet level learned. Now talk, then say the wake word.\n\n%-7s %-9s %s\n", "TIME", "SENT", "" }
        if (sum >= limit) { if (!on) { on = 1; start = sec; total = b1 + b2 } total += b0; last = sec }
        else if (on && sec - last >= 3) close_burst()
      }
      b2 = b1; b1 = b0; b0 = 0; sec++; fflush() }
    function close_burst(  n, bar) {
      n = int(total / 20000) + 1; if (n > 20) n = 20; bar = ""; while (n--) bar = bar "#"
      printf "%-7s %-9s %s\n", clock(start), int(total / 1000) " KB", bar; bursts++; on = 0 }
    !seen { seen = 1; t0 = $1 }
    { while ($1 - t0 >= sec + 1) step(); b0 += $2 }
    END {
      if (!seen) { print "Heard nothing from that address. Check the MAC and the channel."; exit }
      step(); if (on) close_burst()
      if (!limit) { print "Stopped before the quiet level was learned."; exit }
      printf "\n%d burst%s. You can see when it sent something, not what.\n", bursts, bursts == 1 ? "" : "s" }'
}

cmd_watch() {
  if [ "${1:-}" = "--file" ]; then
    [ -r "${2:-}" ] || die "Can't read ${2:-(no file given)}"
    info "Reading saved log: $2"
  { grep -v '^#' "$2" || true; } | detect
    return
  fi
  local mac="${1:-}" ch="${2:-}" mins="${3:-10}" dev
  [[ "$mac" =~ ^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$ && "$ch" =~ ^[0-9]+$ && "$mins" =~ ^[0-9]+$ ]] \
    || die "Usage: sudo $0 watch <MAC> <CHANNEL> [MINUTES]"
  need_root "watch"; need_cmd iw; need_cmd tshark
  dev="$(wifi_iface)"; [ -n "$dev" ] || die "No Wi-Fi interface found."
  if command -v nmcli >/dev/null 2>&1; then nmcli device set "$dev" managed no || true; fi
  # shellcheck disable=SC2064
  trap "ip link set $dev down; iw dev $dev set type managed; ip link set $dev up; command -v nmcli >/dev/null 2>&1 && nmcli device set $dev managed yes" EXIT
  ip link set "$dev" down
  iw dev "$dev" set type monitor 2>/dev/null || die "This Wi-Fi card can't do monitor mode."
  ip link set "$dev" up
  iw dev "$dev" set channel "$ch" || die "Can't tune to channel $ch."
  info "Listening on channel $ch. Stay quiet for ${LEARN}s while it learns."
  # Beacon-free: data frames sent BY your speaker. Only time and size are read.
  { tshark -i "$dev" -a "duration:$((mins * 60))" -l -n -f "type data and wlan addr2 $mac" \
      -T fields -e frame.time_epoch -e frame.len 2>/dev/null || true; } | detect
}

case "${1:-}" in
  watch) shift; cmd_watch "$@" ;;
  *) sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
