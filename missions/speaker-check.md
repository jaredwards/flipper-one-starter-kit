# Mission: When does your speaker send something?

A smart speaker waits for its name. Sometimes it thinks it heard it when nobody said it. You can't see that moment, but it leaves a mark in the air: a burst of Wi-Fi. This mission marks every burst from **your own** speaker. Runs on a Linux laptop or Raspberry Pi with a Wi-Fi card that supports monitor mode, and on Flipper One when it ships (its [Wi-Fi chip supports monitor mode](https://docs.flipper.net/one/hardware/wifi-bluetooth)).

**New:** the detection is checked against a sample log, not yet against a real speaker. If you run it, open an issue and say how it went.

## Why this works

Wi-Fi hides what a device says. It doesn't hide that the device is talking, or how much. When a speaker hears its wake word, it sends sound to its maker, and its traffic jumps.

Researchers used the same idea in [When Speakers Are All Ears](https://moniotrlab.khoury.northeastern.edu/publications/smart-speakers-study-pets20/) (PETS 2020). They played 134 hours of TV shows near speakers and watched for mistaken wake-ups. Some shows woke a speaker close to once an hour. They found **no** evidence that speakers record all the time.

`f1-speaker.sh` only **listens**. It never joins, sends, or unlocks anything, and it reads just the time and size of packets from the one address you type in.

## 1. Try it on the sample first

```
./scripts/f1-speaker.sh watch --file scripts/samples/speaker-sample.tsv
```

The sample is invented. You should see two bursts.

## 2. Find your speaker's address and channel

- **Address:** in the Alexa app, open your Echo's settings, then **About**, and copy the MAC address.
- **Channel:** your router's page shows it. If the router has 2.4 and 5 GHz, check which one the speaker is on.

## 3. Watch it

```
sudo apt install iw tshark
sudo ./scripts/f1-speaker.sh watch AA:BB:CC:DD:EE:FF 6 10
```

Sit near the speaker. Stay quiet for the first minute while it learns the normal level. Then:

1. Talk normally. Nothing should show up.
2. Say the wake word and ask for the time. You should see a burst.
3. Turn on a TV show, leave the room, and count the bursts you didn't ask for.

Your Wi-Fi drops while it runs and comes back when it stops.

## Know the limits

- A burst means it sent **more than usual**. It isn't proof that it recorded you. Music, updates, timers and routines make bursts too.
- You see when, never what. The words are encrypted.
- To check a burst, compare its time with your voice history in the Alexa app.
- Newer routers can send faster than an older card can hear, so it may miss some. Moving closer to the speaker helps.
- Too many or too few bursts? Change `F1_FACTOR` (default 4) or `F1_FLOOR` (default 24000 bytes).

## Ask the AI

Paste the output and `ai/CONTEXT.md` into any AI assistant and ask: "Which of these bursts line up with what I was doing?"

---

**Keep going:** the free [Command Cheat Sheet](https://flipperkit.gumroad.com/l/cheat-sheet) fits on one page. The [Field Pack](https://flipperkit.gumroad.com/l/field-pack) ($9) puts seven missions in one printable guide.
