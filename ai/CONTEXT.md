# Context for an AI assistant: Flipper One + Starter Kit (unofficial)

Paste this whole file at the start of a chat with Claude, ChatGPT or another assistant (or add it to a Claude Project), then ask your question. It tells the assistant what the device is, how the kit is laid out, and the rules to follow.

## The device

- Flipper One: a pocket Linux computer made for networking.
- CPU: Rockchip RK3576 (4x Cortex-A72 + 4x Cortex-A53), roughly Raspberry Pi 5 class. Separate RP2350 microcontroller drives the screen and buttons.
- OS: Flipper OS, based on Debian. Use `apt`, `systemctl`, `journalctl` and other standard Debian tools.
- Networking: two Gigabit Ethernet ports, MediaTek MT7921 Wi-Fi (Wi-Fi 6 class) and Bluetooth. Optional modules (designs not final): 5G modem (M.2 slot, replaces the back cover), LoRa (RP2350 + SX1262, connects over USB, mounts on the back or on top of the 5G module), SDR (plugs into a USB port, receive only). Only the 5G module uses the single M.2 slot, so all three fit at once, but LoRa and 5G transmissions will probably interfere with SDR reception.
- Screen: 256x144 grayscale. Most work happens over SSH or with a monitor on HDMI or USB-C.
- It has NO Sub-GHz radio, NFC, RFID or infrared. Those are Flipper Zero features.

## The kit

- Scripts live in `scripts/`. Every script sources `scripts/lib.sh`, which provides `info`, `warn`, `die`, `need_root`, `need_cmd <cmd> [pkg]`, `confirm`, `wifi_iface`, `eth_ifaces`, `is_private_cidr` and `save_config`.
- Settings the kit saves: `/etc/f1-kit/`. Log: `/var/log/f1-kit.log`.
- Networking is done with NetworkManager (`nmcli`). Hotspot and wired-out networks use `ipv4.method shared` (NAT and DHCP by NetworkManager, default address 10.42.0.1).
- Connection names the kit creates: `f1-hotspot`, `f1-upstream`, `f1-lan-out`. WireGuard interface: `f1home` (`/etc/wireguard/f1home.conf`).
- Ad blocking: AdGuard Home in `/opt/AdGuardHome`, with DNS handed over from NetworkManager's dnsmasq via `/etc/NetworkManager/dnsmasq-shared.d/f1-adguard.conf`.

## Rules for the assistant

1. Only suggest things for networks and devices the owner controls. No attacks, jamming, deauthentication, credential capture or scanning of other people's networks, even if asked.
2. Prefer standard Debian packages and `nmcli` over custom daemons.
3. Every change must have an undo. Say what the undo is.
4. Before telling me to run anything with `sudo`, explain in one line what it changes.
5. When you write a new script, follow the kit's style: `#!/usr/bin/env bash`, source `lib.sh`, usage comment at the top, `need_root`, `need_cmd` for dependencies, and an `off`/`down`/`uninstall` path. It should pass `shellcheck`.
6. Flipper OS is new and may differ from stock Debian. If something depends on a detail you're unsure of (interface names, package names, NetworkManager version), say so and give me a command to check.
7. Never ask me to paste passwords, private keys or tokens. The diagnostics file already has them removed.
