# Mission: Are camera glasses near you?

Smart glasses with cameras are everywhere now, and the only warning is a tiny light that can be covered. But to stay in touch with their phone app, the glasses keep talking over Bluetooth. This mission listens for that and tells you which makers are close. Runs today on any Linux laptop or Raspberry Pi with Bluetooth, and on Flipper One when it ships.

## Why this works

Every Bluetooth Low Energy advert can carry a **manufacturer data** field. It starts with a company ID that the Bluetooth SIG assigns to each maker. Smart glasses advertise with their maker's ID, so you don't need the device's name (which often changes or is hidden). The idea and the ID list come from the open-source [Nearby Glasses](https://github.com/yjeanrenaud/yj_nearbyglasses) app by Yves Jeanrenaud.

| Company ID | Maker |
| --- | --- |
| 0x01AB | Meta Platforms |
| 0x058E | Meta Platforms Technologies |
| 0x0D53 | Luxottica (makes Ray-Ban Meta) |
| 0x03C2 | Snap (Spectacles) |

`f1-glasses.sh` only **listens**. The scan is passive: no scan requests, no pairing, no connecting, nothing sent to any device.

## 1. Try it on the sample first

```
./scripts/f1-glasses.sh scan --file scripts/samples/glasses-sample.btmon
```

## 2. Listen for real

```
sudo apt install bluez               # btmon + hcitool
sudo ./scripts/f1-glasses.sh scan 20
```

You get every glasses-maker advert heard, strongest first. **NEAR = YES** means stronger than -75 dBm, roughly 3 to 10 meters indoors.

## 3. Leave it watching

```
sudo ./scripts/f1-glasses.sh watch 30
```

It beeps once each time a new glasses-maker advert shows up nearby. Handy in a cafe, a meeting, or a gym.

## Know the limits

- A match means a device from that maker is close, **not** that anyone is filming. The same IDs show up on VR headsets and other gear from those makers. If nobody nearby has a headset, glasses are the likely answer.
- Bluetooth addresses rotate every few minutes for privacy, so one pair can show up twice.
- Glasses that are switched off, or out of their case and not paired yet, can stay quiet.
- Change the list with `F1_GLASSES_IDS="427:Meta,962:Snap" sudo ./scripts/f1-glasses.sh scan`, and the range with `F1_NEAR_DBM=-65`.

## If you're worried

Don't confront anyone or touch their device. Ask politely, move away, or tell staff. Many venues, courts and gyms now ban camera glasses.

## Ask the AI

Paste the scan output and `ai/CONTEXT.md` into any AI assistant and ask: "Which of these are most likely camera glasses, and which could be headsets or other gear?"

---

**Keep going:** the free [Command Cheat Sheet](https://flipperkit.gumroad.com/l/cheat-sheet) fits on one page. The [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) puts this mission and six more in one printable guide.
