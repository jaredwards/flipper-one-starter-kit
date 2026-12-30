# Starter Kit for Flipper One (unofficial)

**Real projects for Flipper One that you can run today on a Raspberry Pi or a Linux laptop.** The gear, the commands and the AI prompts to build each one yourself.

The Flipper One is a pocket Debian Linux computer built for networking: two Gigabit Ethernet ports, Wi-Fi, an M.2 slot for a 5G modem or SSD, LoRa and SDR modules that connect over USB, and HDMI/DisplayPort out. Every recipe here is plain Bash on standard Debian, so it already runs on a Raspberry Pi (Raspberry Pi OS) or any Debian/Ubuntu laptop. When your Flipper One arrives, the same commands move over unchanged.

**New to Flipper One?** Read the [plain-English guide](https://jaredwards.github.io/flipper-one-starter-kit/): price and release date, how it differs from the Zero, specs and modules.

**Already have a Flipper Zero?** These projects cover things it can't do on its own, like mapping the planes overhead or finding your best Wi-Fi channel. They run on a Pi or laptop, not on the Zero itself. [How the two compare](https://jaredwards.github.io/flipper-one-starter-kit/flipper-one-vs-flipper-zero.html).

> Unofficial and community-made. Not affiliated with or endorsed by Flipper Devices Inc. "Flipper" is their trademark.

**Free here:** seven recipes and five missions, with scripts. **Want seven missions in one printable guide?** The [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) adds LoRa texting, the Wi-Fi report card and license-plate camera spotting.

## Run it today

```
git clone https://github.com/jaredwards/flipper-one-starter-kit
cd flipper-one-starter-kit && chmod +x scripts/*.sh
sudo ./scripts/f1-nettest.sh --no-scan     # a plain-English report card for your connection
```

That works on any Debian, Ubuntu or Raspberry Pi OS machine with an Ethernet port. Then pick a recipe below. The "Runs today on" column says what hardware it needs.

## What's free (everything here)

| Recipe | What it does | Script | Runs today on |
| --- | --- | --- | --- |
| Day one | Updates, SSH keys, automatic security updates, backup | `scripts/f1-firstboot.sh` | Any Debian/Ubuntu/Pi |
| Travel router | Hotel internet in, your own private Wi-Fi out | `scripts/f1-travel-router.sh` | Pi 4/5 or laptop with Wi-Fi + Ethernet (`wifi-in` mode needs a second Ethernet port, e.g. a USB adapter) |
| VPN home | WireGuard tunnel back to your home network | `scripts/f1-wireguard-home.sh` | Any Debian/Ubuntu/Pi |
| Ad blocking | AdGuard Home for everything behind the Flipper | `scripts/f1-adblock.sh` | Any box running the travel router |
| Network tester | Speed, latency, DNS and the devices on your own network | `scripts/f1-nettest.sh` | Anything with Ethernet |
| Wi-Fi survey | Best channel, and dead zones room by room | `scripts/f1-wifi-survey.sh` | Anything with Wi-Fi |
| AI copilot | Context file, eight prompts, and a diagnostics bundle with secrets removed | `ai/`, `scripts/f1-diag.sh` | Any Debian/Ubuntu/Pi |
| Planes overhead | Live map of the aircraft around you | `scripts/f1-planes.sh` | Pi or laptop + an RTL-SDR USB radio (about $30-40) |
| Camera check | Is there a hidden Wi-Fi camera in this room? Listen-only scan plus a hot/cold beeper | `scripts/f1-camfinder.sh` | Any laptop or Pi with Wi-Fi |
| Glasses check | Are there camera glasses near you? Flags the Bluetooth adverts smart glasses send. Listen only | `scripts/f1-glasses.sh` | Any laptop or Pi with Bluetooth |
| Tire sensors | Hear your own car's tire-pressure sensors: pressure, temperature and the ID they broadcast. Receive only | `scripts/f1-tires.sh` | Pi or laptop + an RTL-SDR (about $30-40) |

Start with [`free/day-one-checklist.md`](free/day-one-checklist.md), then the full [`GUIDE.md`](GUIDE.md).

Want it on one printable page? Grab the free [Command Cheat Sheet](https://flipperkit.gumroad.com/l/cheat-sheet).

## Missions

| Mission | What you get | Status |
| --- | --- | --- |
| [Hear the planes overhead](missions/planes.md) | A live map of the aircraft around you, plus pilot and tower voices. Watch: [Short](https://youtube.com/shorts/PcHyojkEsoE) · [full video](https://www.youtube.com/watch?v=wgRTpwV8Hpg) | Free |
| [Is there a camera in this room?](missions/camera-check.md) | Check a hotel room or rental for hidden Wi-Fi cameras in about a minute. Listen only | Free |
| [Are camera glasses near you?](missions/glasses-check.md) | Hear the Bluetooth adverts that smart glasses send, and see which makers are close. Listen only | Free |
| [When does your speaker send something?](missions/speaker-check.md) | See the moment your own smart speaker sends a burst of Wi-Fi. It shows when, not what. Listen only | Free |
| [Hear your own car's tire sensors](missions/tires.md) | Your real tire pressures on a laptop, and the fixed ID your car sends to anyone listening. Receive only | Free |
| Texts with no cell signal | The network your phone can't see: off-grid texting with your own LoRa radios and Meshtastic. Runs today on a Pi or laptop | In the [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) |
| Audit your home Wi-Fi | Find weak security settings, like WPS, on your own network. Runs today on any Linux box with Wi-Fi | In the [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) |
| Watch the Watchers | Spot the license-plate cameras around you from their Bluetooth and Wi-Fi, and map them. Detect only. Runs today on a $10 ESP32 or a Linux laptop | In the [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) |
| Signal where your phone has none | A 5G hotspot with a better modem and antenna | Coming soon |
| Hotel TV media box | Your own media and streaming on any HDMI screen | Coming soon |
| Home IoT server | Home Assistant on an external SSD | Coming soon |

The [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) has seven missions in one download: a printable guide, cheat sheets, AI prompts and every script.

Want to leave a tip instead? See [how to support the kit](SPONSORS.md).

## The $450 challenge

The challenge: make the Flipper One pay for itself by sharing everything I learn.

**Scoreboard: $0 / $450.** When it hits $450, every mission becomes free for everyone.

## Scope

Every recipe works on networks and devices you own or are authorized to test. Radio missions receive only, with one exception: texting between your own LoRa radios at their stock, license-free settings. Transmitting on licensed bands needs a license.

## Status

Plain Bash on standard Debian tools, written against Flipper's published specs. Every script passes `shellcheck` and has been run on Ubuntu 24.04. Tell us what happens on your Pi or laptop: issues and pull requests welcome. Each recipe gets re-tested on Flipper One hardware the week devices ship.

## Gear links

Start with [GEAR.md](GEAR.md): what to grab before your Flipper One arrives, and what to skip.

Gear lists may include affiliate links. As an Amazon Associate I earn from qualifying purchases, at no extra cost to you, and every page with links says so at the top.

## License

Scripts: MIT. Guides and prompts: CC BY 4.0.
