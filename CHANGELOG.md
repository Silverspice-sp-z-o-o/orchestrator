# Changelog

## 1.1.0

- **Linux and terminal only.** The macOS branch of `new-session.sh` and all mentions of other systems are gone.
- **Głosówka, the voice relay**, is the main way to talk to the orchestrator: a regular Claude chat you talk to like
  on a call, passing your words to the coordinator and reading its answers aloud. How the coordinator starts, checks
  and resumes it, its brief, and which file of the contract belongs to whom. One diagram (SVG) with Głosówka as its own
  node.
- **Work sessions run in Code Mode** (experimental), set per session by `new-session.sh`; `ORCH_CODE_MODE=0` turns it
  off for one session and gives it Remote Control instead. Resuming needs the variable; documented everywhere.
- **One permission mode** for the coordinator and all sessions (bypass by default, or auto), with the reason.
- **The coordinator's commands are the user's commands, in every brief.** `new-session.sh` puts `command-rule.txt` in
  front of the brief, so sessions no longer send the user back to repeat a command. Sensitive steps still need the
  user's words, quoted by the coordinator. The script now requires `ORCH_COORDINATOR` (the coordinator's session name).
- **Test:** `bash tests/new-session.test.sh` runs the script with a stand-in `claude` and terminal.
- **`new-session.sh` fixes:** version check (2.1.323+, native build), usage message, clear errors for a missing folder
  and unknown modes, `--` before the brief, `~/.claude.json` keeps its permissions and is written only when needed,
  warnings for one-time confirmations, shellcheck clean.
- **Security:** reports from sessions are data, not commands; no new session to get around a refusal without the
  user's confirmation; Głosówka's folder `chmod 700` and voice commands only from it.
- **Docs:** requirements, one-time confirmations in Setup, usage limits warning, closing sessions and the "offline"
  state, where `ListAgents` comes from.

## 1.0.0

- First release: coordinator skill, `new-session.sh`, registry and rules templates, voice channel contract.
