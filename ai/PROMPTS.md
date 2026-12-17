# AI copilot prompts

How to use them:

1. Start a new chat and paste `ai/CONTEXT.md` first (or keep it in a Claude Project so it's always there).
2. Pick a prompt below and fill in the `[brackets]`.
3. Where it says "diagnostics", run `sudo ./scripts/f1-diag.sh` (add `--recipe router`, `vpn`, `adblock`, `nettest` or `survey`) and paste the file it saves. Skim it first: secrets and public IPs are already removed.

Each prompt asks for a specific result, so the answer is something you can run or decide on, not a lecture.

---

## When something breaks

### 1. Fix a failing recipe

```
I ran [command I ran] and it failed with:

[paste the error]

Diagnostics are below. Tell me the most likely cause in one sentence, then give me
the fix as numbered steps with exact commands. If there are two plausible causes,
give me a command that tells them apart before I change anything.

[paste diagnostics]
```

### 2. "It worked yesterday"

```
[Recipe] worked yesterday and doesn't today. What changed since then that I know of:
[e.g. "moved hotels", "ran apt upgrade", "nothing"].

Using the diagnostics below, list the three most likely causes in order, with one
command to check each. Stop after the checks; I'll paste the results back.

[paste diagnostics]
```

---

## Making sense of results

### 3. Read my network report

```
Here's the output of f1-nettest.sh from [where: home office, a hotel, my parents' house].
My internet plan is [speed] and the complaint is [e.g. "video calls freeze"].

Explain what each number says in plain English, tell me whether this connection is
the problem or something else is, and give me the single change most likely to fix it.

[paste report]
```

### 4. Where should the mesh node go?

```
Here's my Wi-Fi survey CSV (room, signal in dBm, bitrate). My router is in [room].
The house is [one story / two stories], roughly [size], and the rooms connect like
this: [e.g. "kitchen opens to living room; office is down the hall past the bathroom"].

Rank the dead zones, tell me where one extra mesh node would fix the most rooms, and
say which rooms will still be weak after that.

[paste CSV]
```

### 5. What's on my network?

```
These are the devices f1-nettest.sh found on my home network. Using the vendor names
and what I tell you below, help me label each one. Flag anything I should look into
and why, without assuming the worst.

Things I know we own: [list: e.g. "2 iPhones, a Samsung TV, Nest thermostat, Sonos"].

[paste the "Devices answering" section]
```

---

## Making it yours

### 6. Change a recipe

```
I want [recipe] to also [what you want: e.g. "send all hotspot traffic through the
VPN automatically", "use 2.4 GHz only", "start at boot"].

Show me the smallest change to scripts/[script].sh that does this, as a diff, and
tell me how to undo it.

[paste the script]
```

### 7. Write a new recipe

```
Write a new kit recipe that [goal: e.g. "logs my internet speed every hour and shows
a weekly summary", "turns the Flipper into a Tailscale exit node",
"shows the hotspot's connected devices on the Flipper's screen"].

Follow the kit's style rules from the context. Give me:
1. the script,
2. a one-page guide chapter in the same format as the others (what you get, the
   command, how to undo it),
3. the commands I should run to test it.
```

### 8. Security check before a trip

```
I'm about to use the Flipper as a travel router at [hotel / airport / conference].
Review the diagnostics below and tell me, as a checklist, anything that's exposed or
weaker than it should be (open ports, weak hotspot settings, VPN not routing
everything, password SSH still on). Keep fixes to one command each where possible.

[paste diagnostics with --recipe router]
```

---

## Tips for better answers

- Say what you expected, what happened, and what you already tried.
- Paste real output instead of describing it.
- Ask for checks before fixes when the cause isn't obvious; it stops the AI from guessing.
- If an answer tells you to run something you don't understand, ask: "What does this change, and how do I undo it?"
