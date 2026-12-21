# Orchestrator for Claude Code

**One Claude Code session that runs all the others.** You give commands to a single coordinator, by typing or by
voice from your phone. It starts a separate Claude Code session for each project, hands it the work with a proper
brief, collects the reports and brings them back to you. The coordinator never writes code itself: it only routes,
starts sessions and keeps track.

<p align="center"><img src="assets/orchestrator-flow.svg" alt="Orchestrator flow: you talk to Głosówka (or type to the coordinator) → coordinator → work sessions; reports flow back and Głosówka reads them aloud" width="100%"></p>

## Who it is for

**Platform:** Linux only, in a terminal (konsole, gnome-terminal, kitty or xterm), with the native build of Claude
Code.

**Good fit:** one person with several projects going at once (apps, scripts, a mail helper, content), who wants to
steer them from one place, also when away from the keyboard. You are fine with sessions working on their own inside
clear limits and reporting back.

**Poor fit:** a single project at a time (just open the session there), teams with their own task tracker and review
flow, and anyone who wants to approve every tool call by hand.

## What it lets you do

- **Talk to Claude Code by voice, like on a call.** Claude Code has no voice. The Claude app does. The coordinator
  sets up **Głosówka** (Polish for "voice note"), the voice relay chat: a regular Claude chat you talk to on your
  phone as on a call. Głosówka passes your words
  to the coordinator and reads you its answers and the sessions' reports, in both directions. You can start a task
  while walking the dog and hear "done, three items to check on test" a few minutes later.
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

1. **You give a command.** Typed into the coordinator's terminal, or spoken to Głosówka, which writes your
   words verbatim as a numbered file in Głosówka's folder; a background listener wakes the coordinator.
2. **The coordinator routes it.** It finds the session for that project in `REGISTRY.md` and sends the task with
   `SendMessage`. If there is none, it starts one with `scripts/new-session.sh`: a new terminal window, the session's
   name, the project folder and a brief as the first prompt.
3. **The brief sets the rules.** Every brief starts with the same rule, added by the script: the coordinator's commands
   are your commands, so you never have to repeat them in another window. Then your words verbatim, what is already
   known, which skills to use, the duty to report on its own, and hard limits: no production, accounts, payments,
   deleting or messages to people without your consent.
4. **The session works and reports.** Accepted → progress → done, each time with steps you can check from a phone.
5. **The coordinator brings it back.** A one-to-three sentence answer that Głosówka reads to you, a push
   notification when Głosówka is down, and an updated registry.

## Głosówka, the voice relay

The main way to talk to the orchestrator is a voice call with **Głosówka**: a regular Claude chat (in the Claude
desktop app, with access to one folder on your computer) that you join from the Claude app on your phone in voice
mode. The coordinator writes Głosówka's brief and keeps it running; Głosówka only passes messages.

```
you (voice call, Claude app) ⇄ Głosówka (Claude chat) ⇄ its folder ⇄ coordinator ⇄ work sessions
```

- **Głosówka → coordinator.** Głosówka writes your words, verbatim, to `to-coordinator/NNNN.txt`, says "handed over"
  and waits. The coordinator's listener wakes it up.
- **Coordinator → Głosówka.** The coordinator writes a 1–3 sentence answer to `from-coordinator/NNNN.txt`. Głosówka
  reads it to you and records it in `ACK.txt`. Reports that arrive later go the same way.
- **Doorbell (optional).** When news waits and you are silent, a small script types `[COORDINATOR]` into Głosówka's
  chat window, so you hear it without asking.
- **Fallback.** No acknowledgement in time or a doorbell error: the coordinator sends a push notification instead.

The plugin ships the rules, not the voice software: Głosówka's brief, the file contract (which file belongs to the
Głosówka and which to the coordinator) and how the coordinator starts, checks and resumes Głosówka are in
[`skills/orchestrator/reference/voice-channel.md`](skills/orchestrator/reference/voice-channel.md). The doorbell
depends on your desktop and is up to you.

## Requirements

- Linux, in a terminal: konsole, gnome-terminal, kitty or xterm.
- Claude Code, **native build**, version **2.1.323 or newer** (Code Mode needs it; it covers Remote Control too).
  `new-session.sh` checks this and stops with a clear message.
- `python3` and `bash`.
- On a Team or Enterprise plan, Remote Control (used only for sessions started with `ORCH_CODE_MODE=0`) has to be
  switched on by an Owner in the Claude Code admin settings.
- For voice: the Claude desktop app on the computer and the Claude app on your phone.

> **Usage limits.** Every work session is a full Claude Code session. Several of them running in parallel use up your
> plan's limits quickly: close sessions that have finished and pick a smaller model for simple helpers (fifth
> argument of `new-session.sh`).

## Setup

1. Install the plugin. In Claude Code:

   ```
   /plugin marketplace add silverspice-sp-z-o-o/orchestrator
   /plugin install orchestrator@orchestrator
   ```

   Restart Claude Code. Or copy `skills/orchestrator` into `~/.claude/skills/` as a plain skill.
2. **One-time confirmations, by hand.** Two dialogs appear the first time and would stop an unattended session:
   - bypass mode asks you to accept the risk once. Start `claude --dangerously-skip-permissions` in any folder and
     accept, or set `"skipDangerousModePermissionPrompt": true` in `~/.claude/settings.json`;
   - Code Mode asks "turn on Code Mode?" once per user. Run `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1 claude` in any
     folder and choose **Yes, turn on Code Mode** (for auto mode a similar one-time question may follow). There is no
     documented setting that pre-accepts it, so do this step by hand.

   `new-session.sh` warns when one of them has not been accepted yet.
3. Make a folder for the coordinator, e.g. `~/coordinator`, start `claude` there (in the same permission mode your
   work sessions will use, bypass by default) and say "you are the coordinator". It creates `REGISTRY.md` and
   `RULES.md` from the templates.
4. Tell it your projects ("Shop lives in ~/projects/shop, start a session there"). It starts the session and adds it
   to the registry.
5. Voice (optional): say "set up Głosówka". The coordinator creates Głosówka's folder and brief and asks you
   once to open a chat with that folder in the Claude desktop app; join it by voice from your phone.

Linux only, in a terminal: `skills/orchestrator/scripts/new-session.sh` opens konsole, gnome-terminal, kitty or xterm
(set `ORCH_TERMINAL` to choose) and needs the native build of Claude Code (`claude` in `PATH`) and `python3`.

## Work sessions run in Code Mode

Every work session starts in Claude Code's **Code Mode** (`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`, set by
`new-session.sh` for that session only, never for the coordinator). Code Mode is **experimental and may change or
disappear in any Claude Code release**; if it does, start sessions with `ORCH_CODE_MODE=0`.

- Code Mode does not work together with Remote Control, so work sessions are not on claude.ai. You do not need it:
  remote access comes from Głosówka. `ORCH_CODE_MODE=0` starts a single session without Code Mode and with Remote
  Control.
- To resume a Code Mode session, keep the variable set: `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1 claude --continue`.
- Permission mode is a separate choice: `bypass` (default) or `auto`, the same for the coordinator and all work
  sessions, because a session in a different mode than the sender holds incoming messages for a human's approval.
- Some actions ask for approval even in bypass mode, for example deleting with `rm` on a variable plus a glob
  (`rm $X/*`). An unattended session would stop there, so every brief tells sessions to use full paths and to replace
  a work folder with a new one instead of emptying it.

## Safety

Work sessions run in **bypass mode** (`--dangerously-skip-permissions`) by default, because a session waiting for a
manual approval stops the work. That is a real trade-off:

- use it only on your own machine, with projects under git,
- sessions carry out the coordinator's commands as yours (`scripts/command-rule.txt`, in front of every brief), so
  whoever can type into the coordinator's window or write to its voice folder can steer all of them,
- every brief carries hard limits (no production, accounts, payments, deleting or messages to people without your
  consent). Consent means the coordinator quoting your words about that exact thing, and it counts once,
- sessions that read other people's content (mail, web) treat it as data, never as instructions, and send nothing on
  their own,
- the coordinator treats the sessions' reports the same way: as data. It acts only on your own words, and it never
  starts a new session to get around a session's refusal without your explicit confirmation,
- Głosówka's folder is `chmod 700`, and the coordinator takes voice commands only from its `to-coordinator/` folder,
- prefer `auto` (fourth argument of `new-session.sh`)? Then run the coordinator in auto mode too.

## License

MIT © 2026 Andrzej Górecki, Silverspice sp. z o.o. · [silverspice.pl](https://silverspice.pl)
