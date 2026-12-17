# Starter Kit for Flipper One (unofficial)

**v0.5, December 2026.** Plain Bash on standard Debian tools, so every recipe runs today on a Raspberry Pi (Raspberry Pi OS) or a Debian/Ubuntu laptop, and moves to Flipper One unchanged. Written against Flipper's public specs; every recipe gets re-tested on a real Flipper One in the week devices arrive. Not affiliated with or endorsed by Flipper Devices Inc. "Flipper" is their trademark.

Six recipes that turn a Flipper One (or, today, a Raspberry Pi or Linux laptop) into something you use every week: a travel router, a VPN home, an ad blocker, a network tester and a Wi-Fi surveyor. Each recipe is one script you run, plus a page explaining what it does and how to undo it. Recipe 7 adds an AI copilot, so any AI assistant can troubleshoot, explain and extend the kit for you.

## Before you start

- **Use these only on networks you own or have permission to test.** Nothing here attacks, jams or captures other people's traffic, and it should stay that way.
- Every script needs `sudo`, explains what it's about to do, and has an `off`, `down`, `uninstall` or `--restore` path.
- Copy the `scripts` folder to the device (USB stick, `scp`, or `git clone`), then run `chmod +x scripts/*.sh`.
- **No Flipper One yet?** Each recipe has a "Run it today" line with the hardware it needs on a Pi or laptop.
- Logs go to `/var/log/f1-kit.log`. Settings the kit saves live in `/etc/f1-kit/`.

---

## Recipe 1: Day one

**Run it today:** any Debian, Ubuntu or Raspberry Pi OS machine.

**What you get:** an up-to-date device that only you can log in to, with automatic security updates and a backup you can roll back to.

```
sudo ./scripts/f1-firstboot.sh --hostname flipper --pubkey "ssh-ed25519 AAAA... you@laptop"
```

For `--pubkey`, paste your laptop's public key (on the laptop, `cat ~/.ssh/id_ed25519.pub` shows it). Once you've confirmed key login works, lock out password logins:

```
sudo ./scripts/f1-firstboot.sh --no-password-ssh
```

The script refuses to do this if no key is installed, so you can't lock yourself out.

**Undo:** `sudo ./scripts/f1-firstboot.sh --restore /root/f1-backup-<date>.tar.gz`, then reboot. Copy that backup file off the device.

---

## Recipe 2: Travel router

**Run it today:** a Raspberry Pi 4/5 or a laptop with Wi-Fi and Ethernet, running NetworkManager (Raspberry Pi OS Bookworm and Ubuntu use it by default). `wifi-in` mode needs a second Ethernet port; a USB Ethernet adapter works.

**What you get:** your laptop, phone and tablet all join *your* network with your password, wherever you are. The hotel sees one device instead of four, and recipes 3 and 4 protect everything behind it.

Two ways in, depending on what the hotel gives you:

| Hotel has | Mode | Command |
| --- | --- | --- |
| An Ethernet jack | `wired-in`: cable in, your Wi-Fi out | `sudo ./scripts/f1-travel-router.sh wired-in --ssid MyTravelNet --pass 'at least twelve chars'` |
| Only Wi-Fi | `wifi-in`: hotel Wi-Fi in, Ethernet port 2 out to your laptop | `sudo ./scripts/f1-travel-router.sh wifi-in --upstream "Hotel WiFi" --upstream-pass 'xyz'` |

The hotspot tries 5 GHz first and falls back to 2.4 GHz if the radio or your region won't allow it.

**Hotel sign-in pages:** in `wifi-in` mode, open any website on the laptop behind the Flipper and the sign-in page usually appears there. Some portals tie access to one device; if yours does, sign in once and the Flipper keeps the session.

**Undo:** `sudo ./scripts/f1-travel-router.sh off`. Check what's running with `status`.

> To test on day one: whether the Wi-Fi chip can be a client and a hotspot at the same time. If it can, a "Wi-Fi in, Wi-Fi out" mode gets added in v1.

---

## Recipe 3: VPN home

**Run it today:** any Debian, Ubuntu or Raspberry Pi OS machine.

**What you get:** an encrypted tunnel from wherever you are back to your house. On sketchy Wi-Fi, all your traffic goes home first. Your home devices (NAS, cameras, Home Assistant) become reachable as if you were on the couch.

You need a WireGuard server at home. Many routers have one built in; otherwise run one on any always-on machine. From its settings, note the public key, your home address or hostname, and the port.

```
sudo ./scripts/f1-wireguard-home.sh setup \
  --endpoint home.example.com:51820 \
  --server-pubkey 'SERVER_PUBLIC_KEY=' \
  --address 10.8.0.5/32 \
  --dns 192.168.1.1
```

The script prints the Flipper's public key. Add it as a peer on your home server, then:

```
sudo ./scripts/f1-wireguard-home.sh up
```

Want only home devices through the tunnel and everything else direct? Add `--split 192.168.1.0/24` (your home subnet) at setup.

**Undo:** `sudo ./scripts/f1-wireguard-home.sh down`.

---

## Recipe 4: Ad blocking for everything behind it

**Run it today:** the same Pi or laptop running recipe 2.

**What you get:** fewer ads and trackers on every device on the travel-router network, with no app on each device.

```
sudo ./scripts/f1-adblock.sh install
```

This downloads the official AdGuard Home installer from GitHub, shows you where it saved it, and asks before running it. Then it makes AdGuard the DNS server for the hotspot. Finish setup in a browser on a device connected to the hotspot at `http://10.42.0.1:3000`. When it asks, bind DNS to `10.42.0.1`, port 53.

If a site breaks, open the AdGuard dashboard, find the blocked request in the Query Log, and allow it.

**Undo:** `sudo ./scripts/f1-adblock.sh uninstall`.

---

## Recipe 5: Network tester

**Run it today:** anything with an Ethernet port.

**What you get:** a report card for any wired connection, in plain English, in about 30 seconds. Good for "is it my Wi-Fi or my internet?" arguments at home.

```
sudo ./scripts/f1-nettest.sh --save
```

| Line | What it tells you | Worry if |
| --- | --- | --- |
| Link speed | What the cable and port negotiated | 100 Mb/s on a gigabit network: bad cable or port |
| Gateway ping | How fast your router answers | Over 10 ms wired, or any loss |
| Internet ping and jitter | Your connection's latency and steadiness | Jitter over 30 ms hurts video calls |
| DNS lookup | How fast names turn into addresses | Over 100 ms: try a different DNS server |
| Download | Rough download speed | Well below your plan's speed when wired |
| Devices | Everything answering on your local network | Anything you don't recognize |

The device list only runs on private home or office address ranges and only shows devices on your own subnet. `--no-scan` skips it.

---

## Recipe 6: Wi-Fi survey

**Run it today:** anything with Wi-Fi (a Pi's built-in Wi-Fi works).

**What you get:** a map, in numbers, of where your Wi-Fi is strong and where it dies, plus which channel your router should use.

Find the least crowded channel:

```
sudo ./scripts/f1-wifi-survey.sh channels
```

Find dead zones: connect the Flipper to your home Wi-Fi, then walk room to room:

```
sudo ./scripts/f1-wifi-survey.sh rooms
```

Type a room name at each stop. It takes five readings and grades the spot:

| Signal | Grade |
| --- | --- |
| -60 dBm or better | Great |
| -61 to -70 dBm | Fine |
| -71 to -80 dBm | Weak |
| Below -80 dBm | Dead zone |

It ends with your five weakest rooms and saves a CSV. The weakest room next to a decent one is usually where a mesh node belongs.

The survey is passive: it only reads the network names and signal strengths any phone can see.

---

## Recipe 7: Your AI copilot

**Run it today:** any Debian, Ubuntu or Raspberry Pi OS machine.

**What you get:** an AI assistant (Claude, ChatGPT or similar) that already knows your device and this kit, so it fixes problems and writes new recipes in the same style instead of guessing.

Three pieces, in the `ai/` folder and `scripts/`:

| Piece | What it does |
| --- | --- |
| `ai/CONTEXT.md` | Paste at the start of a chat, or keep in a Claude Project. Describes the device, how the kit is laid out, and safety rules the assistant follows |
| `scripts/f1-diag.sh` | Collects what the assistant needs (interfaces, routes, connections, errors, kit logs) and strips out passwords, private keys, MAC addresses and public IPs |
| `ai/PROMPTS.md` | Eight ready prompts: fix a failing recipe, "it worked yesterday", read a network report, place a mesh node, label devices on your network, change a recipe, write a new recipe, and a pre-trip security check |

A typical session:

```
sudo ./scripts/f1-diag.sh --recipe router
```

Open the saved file and skim it. Then start a chat with `ai/CONTEXT.md`, paste prompt 1 from `ai/PROMPTS.md` with your error, and paste the diagnostics under it.

The context file tells the assistant to stick to networks you own, give an undo for every change, and explain each `sudo` command before you run it. If an answer skips any of that, ask for it.

---

## Updates and help

Everything here is free and updated on GitHub, including fixes once Flipper OS ships. Found a bug, or ran a recipe on your Pi or laptop? Open an issue with what you ran and the output of `cat /var/log/f1-kit.log`.
