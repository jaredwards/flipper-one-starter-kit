# Starter Kit for Flipper One (unofficial)

**Recreating every scene from the Flipper One trailer, one mission at a time, with the exact gear, commands and AI prompts to do it yourself.**

The Flipper One is a pocket Debian Linux computer built for networking: two Gigabit Ethernet ports, Wi-Fi, an M.2 slot for 5G, LoRa and SDR modules, and HDMI/DisplayPort out. This kit turns it into things you'll actually use: a travel router, a VPN back home, an ad blocker, a network tester, a Wi-Fi surveyor, and a live map of the planes overhead.

> Unofficial and community-made. Not affiliated with or endorsed by Flipper Devices Inc. "Flipper" is their trademark.

## The $450 challenge

I paid for my Flipper One on Kickstarter. The challenge: make the device pay for itself by sharing everything I learn.

**Scoreboard: $0 / $450.** When it hits $450, every supporters-first mission becomes free for everyone.

## What's free (everything here)

| Recipe | What it does | Script |
| --- | --- | --- |
| Day one | Updates, SSH keys, automatic security updates, backup | `scripts/f1-firstboot.sh` |
| Travel router | Hotel internet in, your own private Wi-Fi out | `scripts/f1-travel-router.sh` |
| VPN home | WireGuard tunnel back to your home network | `scripts/f1-wireguard-home.sh` |
| Ad blocking | AdGuard Home for everything behind the Flipper | `scripts/f1-adblock.sh` |
| Network tester | Speed, latency, DNS and the devices on your own network | `scripts/f1-nettest.sh` |
| Wi-Fi survey | Best channel, and dead zones room by room | `scripts/f1-wifi-survey.sh` |
| AI copilot | Context file, eight prompts, and a diagnostics bundle with secrets removed | `ai/`, `scripts/f1-diag.sh` |

Start with [`free/day-one-checklist.md`](free/day-one-checklist.md), then the full [`GUIDE.md`](GUIDE.md).

## Trailer missions

| Trailer scene | Mission | Status |
| --- | --- | --- |
| 2:13 Hiker hears a plane overhead | [Hear the planes overhead](missions/planes.md) · watch: [Short](https://youtube.com/shorts/PcHyojkEsoE) · [full video](https://www.youtube.com/watch?v=wgRTpwV8Hpg) | Free |
| 0:57 Wi-Fi scanner flags weak security | Audit your home Wi-Fi | Coming soon |
| 1:52 Helicopter crew radios a snowboarder | Texts with no cell signal (LoRa + Meshtastic) | Coming soon |
| 1:18 Hiker finds 5G where the phone had none | Signal where your phone has none | Coming soon |
| 3:11 Hotel TV becomes a media box | Hotel TV media box | Coming soon |
| 3:28 Home server with an SSD | Home IoT server | Coming soon |

New missions go to [sponsors](SPONSORS.md) first and unlock for everyone at $450.

## Scope

Every recipe works on networks and devices you own or are authorized to test. Radio missions receive only; transmitting on licensed bands needs a license.

## Status

Written against Flipper's published specs and tested on standard Debian. Every script gets tested on real hardware the week devices ship (est. July 2027). Issues and pull requests welcome.

## Gear links

Gear lists in each mission may include affiliate links. I earn a commission from those, at no extra cost to you, and say so next to every link.

## License

Scripts: MIT. Guides and prompts: CC BY 4.0.
