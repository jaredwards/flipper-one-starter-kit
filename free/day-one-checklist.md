# Flipper One: Day One Checklist

Free from the Starter Kit for Flipper One (unofficial). Fifteen minutes from unboxing to safe and useful.

## Before you power on

- [ ] Charge to full over USB-C (any 5–20V USB-PD charger works).
- [ ] Have your Wi-Fi password and a laptop on the same network.

## First boot

- [ ] Connect to Wi-Fi from the device menu.
- [ ] Update everything: `sudo apt update && sudo apt upgrade`
- [ ] Change the default password: `passwd`
- [ ] Give it a name you'll recognize on your network: `sudo hostnamectl set-hostname flipper`

## Lock it down

- [ ] Log in from your laptop with SSH: `ssh user@flipper.local`
- [ ] Add your laptop's SSH key, then turn off password logins.
- [ ] Turn on automatic security updates: `sudo apt install unattended-upgrades`

## Back it up

- [ ] Save a copy of your settings: `sudo tar -czf ~/backup-etc.tar.gz /etc`
- [ ] Copy that file to your laptop.

## Try one thing today

Pick one and you'll see what this device is for:

- [ ] **Travel router:** your own private Wi-Fi in any hotel.
- [ ] **Network report card:** plug into your router and see speed, latency and every device on your network.
- [ ] **Hear the planes overhead:** a live map of aircraft and the pilots' voices (needs an SDR radio).

The Starter Kit does each of these with one command, plus AI prompts for when something goes sideways.

*Not affiliated with Flipper Devices. "Flipper" is their trademark.*
