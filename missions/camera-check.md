# Mission: Is there a camera in this room?

Check a hotel room or rental for hidden Wi-Fi cameras in about a minute. Runs today on any Linux laptop or Raspberry Pi with Wi-Fi, and on Flipper One when it ships.

## Why this works

Cheap hidden cameras are tiny Wi-Fi boards. To send video anywhere, they have to talk, and talking means radio. Many also broadcast their own setup hotspot with a tell-tale name (`MV…`, `IPC…`, `SmartLife-…`, `ESP_…`), or use chips from a handful of makers.

`f1-camfinder.sh` only **listens**. The Wi-Fi scan is passive: no probe requests, no joining, no pairing, nothing sent to any device.

## 1. The free checks (no radio needed)

```
./scripts/f1-camfinder.sh tips
```

- Lights off, then look around through your phone's **front** camera. Night-vision cameras glow with infrared that your eyes can't see; many phones show it as a purple-white dot.
- Sweep a flashlight across smoke detectors, clocks, chargers and vents. A lens throws back a small, sharp point of light.

## 2. Listen

```
sudo apt install ieee-data         # optional: shows the maker behind each MAC address
sudo ./scripts/f1-camfinder.sh scan 20
```

Stand in the middle of the room. After about 20 seconds you get a list of anything camera-like, strongest signal first:

- **HIGH:** a camera-style or setup-hotspot name, or a known camera maker.
- **MED:** an IoT chip maker (Espressif, Tuya…). These are also in smart plugs and bulbs, so look, don't panic.

Stronger than about -50 dBm usually means it's in the same room.

## 3. Walk it down

```
sudo ./scripts/f1-camfinder.sh find 24:0a:c4:9f:13:52
```

Walk slowly. Each pass prints a signal bar and beeps once per block. More beeps = closer. "warmer" and "colder" compare against the last pass.

## Try it without a radio

```
./scripts/f1-camfinder.sh scan --file scripts/samples/camfinder-sample.iw
```

That reads a sample scan (invented networks) so you can see the output format.

## Found something?

Don't touch it. Take a photo, leave the room, and report it to the platform and local police. Airbnb has banned indoor cameras in listings since 2024.

## Ask your AI

Paste the `scan` output into any AI assistant with [`ai/CONTEXT.md`](../ai/CONTEXT.md) and ask: *"Which of these are likely cameras, which are likely smart plugs or TVs, and what should I check first?"*

---

**Keep going:** the free [Command Cheat Sheet](https://flipperkit.gumroad.com/l/cheat-sheet) fits on one page. The [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) puts this mission and six more in one printable guide.
