#!/usr/bin/env bash
# Showcase mission: Hear the planes overhead.
# Recreates the trailer scene — a live map of aircraft around you, and the
# pilots' voices as they fly over.
#
# Two things, from one radio:
#   map       Live map of nearby aircraft (ADS-B, 1090 MHz) in your browser
#   listen    Tune an air-traffic voice frequency (AM airband, 118-137 MHz)
#   scan      Sweep common airband frequencies and stop on activity
#   off       Stop the map service
#   status    What's running and whether a radio is detected
#
# Radio you need (the built-in Wi-Fi-chip SDR only reaches 2.4/5/6 GHz, so it
# CANNOT do 1090 MHz or airband — you need one of these):
#   - An RTL-SDR dongle in the USB-A port (24-1766 MHz, ~$40), or
#   - The Flipper One SDR module (planned 24-1700 MHz) once it ships.
# Plus an antenna: a 1090 MHz ADS-B antenna for the map, a scanner/airband
# whip for voice.
#
# Scope: receiving these signals is passive. ADS-B is an unencrypted broadcast
# every airliner sends on purpose, and aviation voice is a public broadcast.
# This only ever listens. It never transmits.

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
need_root "$@"

CMD="${1:-status}"; shift || true

have_radio() {
  command -v rtl_test >/dev/null 2>&1 && timeout 3 rtl_test -t >/dev/null 2>&1
}

case "$CMD" in
  map)
    need_cmd rtl_test rtl-sdr
    need_cmd readsb readsb 2>/dev/null || need_cmd dump1090-fa dump1090-fa 2>/dev/null || \
      warn "No ADS-B decoder packaged here. Install readsb or dump1090-fa, then re-run."
    have_radio || die "No SDR radio found. Plug in the RTL-SDR dongle (or SDR module) and its 1090 MHz antenna."
    LAT="${F1_LAT:-}"; LON="${F1_LON:-}"
    if command -v readsb >/dev/null 2>&1; then
      ARGS=(--device-type rtlsdr --net --net-heartbeat 60 --write-json /run/readsb --quiet)
      [ -n "$LAT" ] && [ -n "$LON" ] && ARGS+=(--lat "$LAT" --lon "$LON")
      mkdir -p /run/readsb
      pkill -f 'readsb ' 2>/dev/null || true
      readsb "${ARGS[@]}" >/dev/null 2>&1 &
      info "Decoding ADS-B. Map JSON in /run/readsb."
    else
      pkill -f dump1090 2>/dev/null || true
      dump1090-fa --net --quiet >/dev/null 2>&1 &
      info "Decoding ADS-B with dump1090-fa."
    fi
    save_config planes "mode=map decoder=readsb"
    echo
    info "Open the map at http://localhost:8080 (install tar1090 for the nice view)."
    info "Set F1_LAT and F1_LON to center the map on you."
    ;;
  listen)
    need_cmd rtl_fm rtl-sdr
    need_cmd play sox
    have_radio || die "No SDR radio found. Plug in the dongle and an airband antenna."
    FREQ="${1:-}"
    [ -n "$FREQ" ] || die "Give a frequency, e.g. $0 listen 124.350M  (ask the AI prompt for your airport's frequencies)."
    info "Listening on $FREQ (AM). Press Ctrl-C to stop."
    # AM demodulation, airband. Squelch keeps it quiet between transmissions.
    rtl_fm -M am -f "$FREQ" -s 12k -g 40 -l 30 2>/dev/null | play -q -r 12k -t raw -e s -b 16 -c 1 - 2>/dev/null
    ;;
  scan)
    need_cmd rtl_fm rtl-sdr
    need_cmd play sox
    have_radio || die "No SDR radio found."
    # A few frequencies common to many towers; the AI prompt finds yours.
    read -r -a FREQS <<< "${F1_AIRBAND_FREQS:-118.100M 119.100M 120.900M 121.500M 124.350M 127.350M}"
    FARGS=()
    for f in "${FREQS[@]}"; do FARGS+=(-f "$f"); done
    info "Scanning ${FREQS[*]} (stops on activity; Ctrl-C to move on)."
    rtl_fm -M am "${FARGS[@]}" -s 12k -g 40 -l 30 2>/dev/null | play -q -r 12k -t raw -e s -b 16 -c 1 - 2>/dev/null
    ;;
  off)
    pkill -f 'readsb ' 2>/dev/null || true
    pkill -f dump1090 2>/dev/null || true
    info "ADS-B map stopped."
    ;;
  status)
    if have_radio; then info "SDR radio detected."; else warn "No SDR radio detected."; fi
    pgrep -f 'readsb |dump1090' >/dev/null && echo "ADS-B map: running (http://localhost:8080)" || echo "ADS-B map: stopped"
    ;;
  *) die "Command must be map, listen, scan, off or status." ;;
esac
