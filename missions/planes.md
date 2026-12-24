# Mission: Hear the planes overhead

**Watch it first:** [the 75-second Short](https://youtube.com/shorts/PcHyojkEsoE) or [the 5-minute full video](https://www.youtube.com/watch?v=wgRTpwV8Hpg) (AI voice, real flight data from adsb.lol).

**What you get:** a live map of every aircraft around you, and the actual voices of pilots and control towers as they pass overhead. No subscription, no internet. The planes are broadcasting it; you're just listening.

**Run it today:** a Raspberry Pi or any Debian/Ubuntu laptop plus an RTL-SDR USB radio (about $40). No Flipper One needed yet; the same script moves over when yours arrives.

This is the showpiece. It's the one that makes people say "wait, it can do *that*?"

---

## The radio you need

The Flipper One's built-in SDR (the Wi-Fi chip trick) only reaches 2.4 / 5 / 6 GHz, so it **cannot** hear aircraft. You need one of these:

| Option | Cost | Notes |
| --- | --- | --- |
| RTL-SDR v4 dongle in the USB-A port | ~$40 | Works day one, before any module ships. The easiest start. |
| Flipper One SDR module | Part of the $539 bundle | Planned 24–1700 MHz, covers both bands below. Ships with the device. |

Plus antennas:

- **For the map:** a 1090 MHz ADS-B antenna (~$25). A plain whip works; a tuned one sees much farther.
- **For the voice:** any airband or scanner whip that covers 118–137 MHz.

---

## Part 1: The map (what's flying)

Aircraft constantly broadcast their position, altitude and ID on 1090 MHz. This is ADS-B, and it's unencrypted on purpose so planes can see each other.

```
sudo ./scripts/f1-planes.sh map
```

Then open `http://localhost:8080` on the Flipper or any device on its network. Set your location so the map centers on you:

```
sudo F1_LAT=30.33 F1_LON=-97.72 ./scripts/f1-planes.sh map
```

You'll see live planes, their altitude, speed and flight number. Click one to follow it.

## Part 2: The voice (who's talking)

Air traffic control and pilots talk on AM frequencies between 118 and 137 MHz. Point the script at a frequency and listen:

```
sudo ./scripts/f1-planes.sh listen 124.350M
```

Don't know your local frequencies? That's what the AI prompt below is for. Or sweep the common ones and let it stop on whoever's talking:

```
sudo ./scripts/f1-planes.sh scan
```

The magic moment: watch a plane cross the map, find the frequency it's on, and hear the same plane check in with the tower.

---

## The AI prompts

Paste `ai/CONTEXT.md` first, then:

**Find your frequencies**
```
I'm at [city / nearest airport code]. Give me the ATC voice frequencies I'm most
likely to hear overhead — tower, approach, departure, ground, and ATIS — as a table
I can feed to f1-planes.sh. Note which one is the recorded weather (ATIS), since
that one is always transmitting and is the best test that my setup works.
```

**Decode what you heard**
```
I heard this over the tower frequency near [airport]: "[what you heard]". Translate
the pilot/controller shorthand into plain English, and tell me what was happening.
```

**Fix a weak map**
```
My ADS-B map only shows planes within a few miles, or none at all. My antenna is
[what you have], placed [where]. Give me the three most likely fixes in order, and
how to test each.
```

---

## Scope

This mission only ever **receives**. ADS-B is a broadcast every airliner sends deliberately, and aviation voice is a public radio service — listening is passive and, in the US, legal. The script has no transmit path at all. (If you ever want to *transmit* on aviation or amateur bands, that needs a license — a different project.)

---

**Keep going:** the free [Command Cheat Sheet](https://flipperkit.gumroad.com/l/cheat-sheet) fits on one page. The [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) puts this mission and six more in one printable guide.
