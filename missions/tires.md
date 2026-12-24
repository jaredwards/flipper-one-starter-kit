# Mission: Hear your own car's tire sensors

Most cars sold in the US since the 2008 model year have a tire-pressure sensor (TPMS) inside each wheel. While you drive, each one radios its pressure, temperature and a **fixed ID** every minute or so, unencrypted. (Some models work out tire pressure from wheel speed instead and have no radio sensors, so they'll stay silent here.) In 2026, IMDEA Networks researchers collected over six million of these messages from more than 20,000 cars in ten weeks, with $100 radios, from more than 50 meters away ([Help Net Security, Mar 2026](https://www.helpnetsecurity.com/2026/03/03/tires-sensor-car-tracking-research/)).

This mission lets you hear **your own** car's sensors: your real tire pressures on a laptop, and a look at what your car broadcasts to anyone listening. Runs today on a Raspberry Pi or Linux laptop with an RTL-SDR (about $30-40), and on Flipper One with its planned SDR module (24-1700 MHz).

## 1. Try the sample

```
sudo apt install rtl-433 python3
./scripts/f1-tires.sh file scripts/samples/tires-sample.json
```

The sample is decoded from real public test captures in the [rtl_433_tests](https://github.com/merbanan/rtl_433_tests) project.

## 2. Find your sensors

Plug in the RTL-SDR, stand next to your car, and run:

```
./scripts/f1-tires.sh mine          # US: 315 MHz
./scripts/f1-tires.sh mine eu       # Europe: 433.92 MHz
```

Then roll the car a few meters (or have someone drive it past you). Sensors sleep when parked and wake up when the wheels turn. Your four sensors are the strongest IDs with the most repeats.

## 3. Listen longer

```
./scripts/f1-tires.sh listen 10
```

## Rules

- Receive only. An RTL-SDR can't transmit, and this never sends anything.
- Your own car. Don't log or follow other people's IDs.

---

**Keep going:** the free [Command Cheat Sheet](https://flipperkit.gumroad.com/l/cheat-sheet) fits on one page. The [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) puts this mission and six more in one printable guide.
