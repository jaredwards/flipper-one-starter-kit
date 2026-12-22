#!/usr/bin/env bash
# f1-tires.sh: Hear your own car's tire sensors. Most cars sold in the US since
# 2008 have a tire-pressure sensor in each wheel that radios its pressure,
# temperature and a fixed ID. This listens with a $30-40 RTL-SDR and shows them.
#
#   ./f1-tires.sh listen [MINUTES] [us|eu]   listen live (315 MHz US / 433.92 MHz EU)
#   ./f1-tires.sh mine                       stand by YOUR car, then roll it a few meters:
#                                            the 4 strongest IDs that repeat are probably yours
#   ./f1-tires.sh file <capture.cu8|.json>   decode a saved capture instead of the radio
#
# Receive only: an RTL-SDR can't transmit. Sensors wake up when the wheels
# turn, so park-and-wait hears little; a short roll (or a drive) wakes them.
# Use it for your own car. Nothing is saved unless you redirect the output.
#
# Runs today on a Raspberry Pi or Linux laptop + RTL-SDR (sudo apt install
# rtl-433 python3), and on Flipper One with its planned SDR module (24-1700 MHz).
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

table() {  # stdin: rtl_433 JSON lines -> TPMS table, one row per sensor ID (latest reading)
  python3 -c '
import sys, json
rows = {}
for line in sys.stdin:
    try: m = json.loads(line)
    except ValueError: continue
    if m.get("type") != "TPMS": continue
    k = (m.get("model", "?"), str(m.get("id", "?")))
    r = rows.setdefault(k, {"n": 0})
    r["n"] += 1
    for f in ("pressure_PSI", "pressure_kPa", "temperature_C", "rssi"):
        if f in m: r[f] = m[f]
if not rows:
    print("No tire sensors heard. Roll the car a few meters to wake them."); sys.exit()
print("%-9s%-11s%6s%7s%6s" % ("MAKER", "SENSOR ID", "PSI", "TEMP", "SEEN"))
for (model, sid), r in sorted(rows.items(), key=lambda kv: -kv[1]["n"]):
    psi = r.get("pressure_PSI") or (r["pressure_kPa"] / 6.895 if "pressure_kPa" in r else None)
    t = r.get("temperature_C")
    print("%-9s%-11s%6s%7s%6d" % (model[:8], sid[:10], "%.1f" % psi if psi else "-", "%.0fC" % t if t is not None else "-", r["n"]))
print()
print("IDs never change, and they are sent in the clear.")
'
}

freq_for() { [ "${1:-us}" = "eu" ] && echo 433.92M || echo 315M; }

cmd_listen() {
  local mins="${1:-5}" f; f="$(freq_for "${2:-us}")"
  need_cmd rtl_433 rtl-433; need_cmd python3
  info "Listening on $f for $mins min. Receive only. Ctrl-C to stop early."
  timeout "$((mins * 60))" rtl_433 -f "$f" -M level -F json 2>/dev/null | tee /dev/stderr | table || true
}

cmd_mine() {
  info "Stand next to your car. Start this, then roll the car a few meters (or have someone drive it past)."
  info "Your 4 sensors should be the strongest IDs with the most repeats."
  cmd_listen 2 "${1:-us}"
}

cmd_file() {
  local f="${1:-}"; [ -r "$f" ] || die "Usage: $0 file <capture.cu8|readings.json>"
  info "Decoding saved capture: $(basename "$f")"
  case "$f" in
    *.json) table < "$f" ;;
    *) need_cmd rtl_433 rtl-433; rtl_433 -F json -r "$f" 2>/dev/null | table ;;
  esac
}

case "${1:-}" in
  listen) shift; cmd_listen "$@" ;;
  mine) shift; cmd_mine "$@" ;;
  file) shift; cmd_file "$@" ;;
  *) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
