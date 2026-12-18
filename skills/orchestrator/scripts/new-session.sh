#!/usr/bin/env bash
# Starts a Claude Code work session in its own terminal window.
# Usage: new-session.sh "<Name>" "<folder>" "<brief>" [mode: bypass|auto] [model]
# Marks the folder as trusted in ~/.claude.json and runs claude with --name and --remote-control.
# Terminal: $ORCH_TERMINAL (konsole, gnome-terminal, kitty, xterm) or the first one found; Terminal.app on macOS.
set -euo pipefail
NAME="$1"; DIR="$(cd "$2" && pwd)"; BRIEF="$3"; MODE="${4:-bypass}"; MODEL="${5:-}"
CLAUDE_BIN="$(command -v claude)" || { echo "claude not found in PATH" >&2; exit 1; }
python3 - "$DIR" <<'PY'
import json, os, sys
p = os.path.expanduser('~/.claude.json')
d = json.load(open(p)) if os.path.exists(p) else {}
d.setdefault('projects', {}).setdefault(sys.argv[1], {})['hasTrustDialogAccepted'] = True
t = p + '.tmp-orchestrator'; json.dump(d, open(t, 'w'), indent=2, ensure_ascii=False); os.replace(t, p)
PY
ARGS=(--name "$NAME" --remote-control "$NAME")
if [ "$MODE" = bypass ]; then ARGS+=(--dangerously-skip-permissions); else ARGS+=(--permission-mode auto); fi
[ -n "$MODEL" ] && ARGS+=(--model "$MODEL")
CMD=("$CLAUDE_BIN" "${ARGS[@]}" "$BRIEF")
if [ "$(uname)" = Darwin ]; then
  Q="cd $(printf '%q' "$DIR") && $(printf '%q ' "${CMD[@]}")"
  Q="${Q//\\/\\\\}"; Q="${Q//\"/\\\"}"
  osascript -e "tell application \"Terminal\" to do script \"$Q\"" >/dev/null
  echo "Session \"$NAME\" starting in $DIR (mode $MODE)."; exit 0
fi
TERM_APP="${ORCH_TERMINAL:-}"
if [ -z "$TERM_APP" ]; then
  for t in konsole gnome-terminal kitty xterm; do command -v "$t" >/dev/null && { TERM_APP="$t"; break; }; done
fi
case "$TERM_APP" in
  konsole) setsid konsole --workdir "$DIR" -p tabtitle="$NAME" -e "${CMD[@]}" >/dev/null 2>&1 & ;;
  gnome-terminal) setsid gnome-terminal --working-directory="$DIR" --title="$NAME" -- "${CMD[@]}" >/dev/null 2>&1 & ;;
  kitty) setsid kitty --directory "$DIR" --title "$NAME" "${CMD[@]}" >/dev/null 2>&1 & ;;
  xterm) (cd "$DIR" && setsid xterm -T "$NAME" -e "${CMD[@]}" >/dev/null 2>&1 &) ;;
  *) echo "No supported terminal found; set ORCH_TERMINAL" >&2; exit 1 ;;
esac
echo "Session \"$NAME\" starting in $DIR (mode $MODE)."
