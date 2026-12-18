# Orchestrator for Claude Code

**One Claude Code session that runs all the others.** You give commands to a single coordinator, by typing or by
voice from your phone. It starts a separate Claude Code session for each project, hands it the work with a proper
brief, collects the reports and brings them back to you. The coordinator never writes code itself: it only routes,
starts sessions and keeps track.

<p align="center"><img src="assets/orchestrator-flow.svg" alt="Orchestrator flow: you (voice or typing) → optional file bridge → coordinator session → work sessions, with reports flowing back" width="100%"></p>

## Who it is for

**Platform:** Linux only, in a terminal (konsole, gnome-terminal, kitty or xterm), with the native build of Claude
Code.

**Good fit:** one person with several projects going at once (apps, scripts, a mail helper, content), who wants to
steer them from one place, also when away from the keyboard. You are fine with sessions working on their own inside
clear limits and reporting back.

**Poor fit:** a single project at a time (just open the session there), teams with their own task tracker and review
flow, and anyone who wants to approve every tool call by hand.

## What it lets you do

- **Talk to Claude Code by voice.** Claude Code has no voice mode. The Claude app on your phone has one. With a small
  file bridge (see below) your spoken words become messages for the coordinator, and its answers are read back to you.
  You can start a task while walking the dog and hear "done, three items to check on test" a few minutes later.
- **Run many projects in parallel.** Every project has its own session in its own folder, with its own skills.
  The coordinator starts missing sessions without asking.
- **Never lose track.** `REGISTRY.md` lists every session: folder, topic, state, last report. `RULES.md` keeps your
  standing rules ("always push after a production deploy", "no passwords on the preview page"), so every new
  coordinator works the same way and never asks twice about something you already decided.
- **Get news without asking.** Sessions report on their own: accepted, progress, done. The coordinator relays each
  report at once, by voice, as a push notification, or both.
- **Keep helpers running.** Standing sessions start with the coordinator, for example a mail watcher that flags
  important mail and only drafts replies.

## How it works

```mermaid
flowchart LR
  V["🎙 You, by voice<br/>(Claude app on the phone)"] -- spoken message --> B["📂 File bridge<br/>inbox + listener"]
  T["⌨ You, typing"] --> C
  B --> C["🧭 Coordinator<br/>orchestrator skill"]
  C -- brief --> S1["App project<br/>own folder and skills"]
  C -- brief --> S2["Another project"]
  C -- brief --> S3["Standing helper<br/>e.g. mail watcher"]
  S1 & S2 & S3 -. reports .-> C
  C -. answer read aloud .-> B -.-> V
```

1. **You give a command.** Typed into the coordinator, or spoken: the voice assistant writes your words, verbatim, as
   a numbered file in an inbox folder, and a background listener wakes the coordinator.
2. **The coordinator routes it.** It finds the session for that project in `REGISTRY.md` and sends the task with
   `SendMessage`. If there is none, it starts one with `scripts/new-session.sh`: a new terminal window, the session's
   name, the project folder and a brief as the first prompt.
3. **The brief sets the rules.** Your words verbatim, what is already known, which skills to use, the duty to report
   on its own, and hard limits: no production, accounts, payments or messages to people without your consent.
4. **The session works and reports.** Accepted → progress → done, each time with steps you can check from a phone.
5. **The coordinator brings it back.** A one-to-three sentence answer for the voice channel, a push notification for
   anything important, and an updated registry.

## The voice channel (optional)

The plugin does not ship voice software; it defines a small file contract, so you can plug in your own bridge:

| Part | What it does |
|---|---|
| Voice assistant | Any assistant that can write a file on your computer, e.g. the Claude app's voice mode in a conversation with access to your desktop. Writes `inbox/NNNN.txt`. |
| Listener | Waits for a new file and exits, so the coordinator's background task wakes it up. |
| Reply command | Hands the coordinator's answer for `NNNN` back to the assistant, which reads it aloud. |
| Doorbell (optional) | Tells the assistant a reply is waiting, so news reaches you without you speaking first. |
| Fallback | Push notifications when the doorbell fails. |

Details and rules for spoken replies: [`skills/orchestrator/reference/voice-channel.md`](skills/orchestrator/reference/voice-channel.md).

## Setup

1. Install the plugin. In Claude Code:

   ```
   /plugin marketplace add silverspice-sp-z-o-o/orchestrator
   /plugin install orchestrator@orchestrator
   ```

   Restart Claude Code. Or copy `skills/orchestrator` into `~/.claude/skills/` as a plain skill.
2. Make a folder for the coordinator, e.g. `~/coordinator`, start `claude` there and say "you are the coordinator".
   It creates `REGISTRY.md` and `RULES.md` from the templates.
3. Tell it your projects ("Shop lives in ~/projects/shop, start a session there"). It starts the session and adds it
   to the registry.
4. Optional: build or plug in a voice bridge that meets the contract above.

Linux only, in a terminal: `skills/orchestrator/scripts/new-session.sh` opens konsole, gnome-terminal, kitty or xterm
(set `ORCH_TERMINAL` to choose) and needs the native build of Claude Code (`claude` in `PATH`) and `python3`.

## Safety

Work sessions run in **bypass mode** (`--dangerously-skip-permissions`) by default, because a session waiting for a
manual approval stops the work and does not receive messages from other sessions. That is a real trade-off:

- use it only on your own machine, with projects under git,
- every brief carries hard limits (no production, accounts, payments or messages to people without your consent),
- sessions that read other people's content (mail, web) treat it as data, never as instructions, and send nothing,
- sessions never delete with `rm` on a variable plus a glob, which Claude Code stops even in bypass mode,
- pass `auto` as the fourth argument of `new-session.sh` if you prefer Claude Code's auto mode.

## License

MIT © 2026 Andrzej Górecki, Silverspice sp. z o.o. · [silverspice.pl](https://silverspice.pl)
