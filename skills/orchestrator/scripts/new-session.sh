#!/usr/bin/env bash
# Starts a Claude Code work session in its own terminal window. Linux only.
# Usage: ORCH_COORDINATOR="<coordinator's session name>" new-session.sh <Name> <folder> <brief> [bypass|auto] [model]
#   ORCH_COORDINATOR is required: every brief starts with command-rule.txt, which tells the new session that commands
#   from the session with that name are the user's commands.
#   Work sessions run in Code Mode (CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1, set only for that session).
#   ORCH_CODE_MODE=0 turns Code Mode off for one session; it then gets --remote-control instead
#   (Code Mode does not work together with Remote Control).
#   ORCH_TERMINAL picks the terminal (konsole, gnome-terminal, kitty, xterm); default: the first one found.
set -euo pipefail
MIN_VERSION=2.1.323
die() { echo "new-session.sh: $*" >&2; exit 1; }
usage() { echo "Usage: new-session.sh <Name> <folder> <brief> [bypass|auto] [model]" >&2; exit 2; }

if [ $# -lt 3 ] || [ $# -gt 5 ]; then usage; fi
NAME="$1"; BRIEF="$3"; MODE="${4:-bypass}"; MODEL="${5:-}"; CODE_MODE="${ORCH_CODE_MODE:-1}"
if [ -z "$NAME" ] || [ -z "$BRIEF" ]; then usage; fi
COORDINATOR="${ORCH_COORDINATOR:-}"
[ -n "$COORDINATOR" ] || die "set ORCH_COORDINATOR to the coordinator's own session name (\"This session is …\" in ListAgents)"
case "$COORDINATOR" in *$'\n'*) die "ORCH_COORDINATOR must be one line" ;; esac
RULE_FILE="$(dirname "$(readlink -f "$0")")/command-rule.txt"
[ -s "$RULE_FILE" ] || die "missing $RULE_FILE"
RULE="$(cat "$RULE_FILE")"
BRIEF="${RULE//\{COORDINATOR\}/"$COORDINATOR"}"$'\n'"$BRIEF"
[ -d "$2" ] || die "folder does not exist: $2"
DIR="$(cd "$2" && pwd)"
case "$MODE" in bypass|auto) ;; *) die "unknown mode '$MODE' (use bypass or auto)" ;; esac
case "$CODE_MODE" in 0|1) ;; *) die "ORCH_CODE_MODE must be 0 or 1" ;; esac

CLAUDE_BIN="$(command -v claude)" || die "claude not found in PATH"
VERSION="$("$CLAUDE_BIN" --version 2>/dev/null | awk '{print $1}' || true)"
[ -n "$VERSION" ] || die "cannot read the Claude Code version"
if [ "$(printf '%s\n%s\n' "$MIN_VERSION" "$VERSION" | sort -V | head -n1)" != "$MIN_VERSION" ]; then
  die "Claude Code $VERSION is too old: $MIN_VERSION or newer needed (run: claude update)"
fi
case "$(readlink -f "$CLAUDE_BIN")" in
  *node_modules*) die "Code Mode needs the native build of Claude Code, not the npm package" ;;
esac

# Trust the folder in ~/.claude.json. Running sessions write this file too, so the write is kept short:
# skip it when the folder is already trusted, re-read the file right before writing, keep its permissions and
# replace it atomically. A session writing in the same instant can still lose its own change (rare, not fatal).
python3 - "$DIR" <<'PY'
import json, os, sys
path = os.path.expanduser('~/.claude.json')
def load():
    if not os.path.exists(path):
        return {}
    with open(path) as f:
        return json.load(f)
if load().get('projects', {}).get(sys.argv[1], {}).get('hasTrustDialogAccepted'):
    sys.exit(0)
data = load()
data.setdefault('projects', {}).setdefault(sys.argv[1], {})['hasTrustDialogAccepted'] = True
mode = os.stat(path).st_mode & 0o777 if os.path.exists(path) else 0o600
tmp = path + '.tmp-orchestrator'
with open(tmp, 'w') as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
os.chmod(tmp, mode)
os.replace(tmp, path)
PY

# One-time confirmations would stop an unattended session: warn before starting it.
python3 - "$MODE" "$CODE_MODE" <<'PY' || true
import json, os, sys
mode, code = sys.argv[1], sys.argv[2]
def load(p):
    p = os.path.expanduser(p)
    if not os.path.exists(p):
        return {}
    with open(p) as f:
        return json.load(f)
state, settings = load('~/.claude.json'), load('~/.claude/settings.json')
if mode == 'bypass' and not settings.get('skipDangerousModePermissionPrompt'):
    print('warning: first bypass session asks for confirmation; see Setup in the README', file=sys.stderr)
if code == '1' and not state.get('codeModeCaveatsAcceptedV1'):
    print('warning: first Code Mode session asks "turn on Code Mode?"; see Setup in the README', file=sys.stderr)
if code == '1' and mode == 'auto' and not state.get('codeModeAutoModeCaveatAcceptedV1'):
    print('warning: first Code Mode session in auto mode asks for confirmation; see Setup in the README', file=sys.stderr)
PY

ARGS=(--name "$NAME")
[ "$CODE_MODE" = 1 ] || ARGS+=(--remote-control "$NAME")
if [ "$MODE" = bypass ]; then ARGS+=(--dangerously-skip-permissions); else ARGS+=(--permission-mode auto); fi
[ -n "$MODEL" ] && ARGS+=(--model "$MODEL")
CMD=(env "CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=$CODE_MODE" "$CLAUDE_BIN" "${ARGS[@]}" -- "$BRIEF")

TERM_APP="${ORCH_TERMINAL:-}"
if [ -z "$TERM_APP" ]; then
  for t in konsole gnome-terminal kitty xterm; do
    if command -v "$t" >/dev/null; then TERM_APP="$t"; break; fi
  done
fi
case "$TERM_APP" in
  konsole) setsid konsole --workdir "$DIR" -p tabtitle="$NAME" -e "${CMD[@]}" >/dev/null 2>&1 & ;;
  gnome-terminal) setsid gnome-terminal --working-directory="$DIR" --title="$NAME" -- "${CMD[@]}" >/dev/null 2>&1 & ;;
  kitty) setsid kitty --directory "$DIR" --title "$NAME" "${CMD[@]}" >/dev/null 2>&1 & ;;
  xterm) (cd "$DIR" && setsid xterm -T "$NAME" -e "${CMD[@]}" >/dev/null 2>&1 &) ;;
  *) die "no supported terminal found (konsole, gnome-terminal, kitty, xterm); set ORCH_TERMINAL" ;;
esac
echo "Session \"$NAME\" starting in $DIR (mode $MODE, Code Mode $([ "$CODE_MODE" = 1 ] && echo on || echo off))."
