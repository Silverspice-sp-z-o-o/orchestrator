#!/usr/bin/env bash
# Runs new-session.sh with a stand-in claude and terminal in a temporary HOME; no real session is started.
# Usage: bash tests/new-session.test.sh
set -uo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"; SCRIPT="$REPO/skills/orchestrator/scripts/new-session.sh"
TMP="$(mktemp -d)"; mkdir "$TMP/bin" "$TMP/home" "$TMP/project"; FAILED=0
cat > "$TMP/bin/claude" <<'SH'
#!/usr/bin/env bash
[ -z "${FAKE_FAIL:-}" ] || exit 1
echo "${FAKE_VERSION-2.1.400} (Claude Code)"
SH
cat > "$TMP/bin/xterm" <<'SH'
#!/usr/bin/env bash
printf '%s\0' "$@" > "$FAKE_OUT.part" && mv "$FAKE_OUT.part" "$FAKE_OUT"
SH
chmod +x "$TMP/bin/claude" "$TMP/bin/xterm"

check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; echo "     expected: $3"; echo "     got:      $2"; FAILED=1; fi; }
contains() { case "$2" in *"$3"*) echo "ok   $1" ;; *) echo "FAIL $1"; echo "     missing: $3"; FAILED=1 ;; esac; }
# run <case> <env assignments…> -- <arguments…>: sets CODE and MSG, the terminal's arguments land in ARGV
run() {
  local out="$TMP/$1.argv" vars=(); shift
  while [ "$1" != -- ]; do vars+=("$1"); shift; done; shift
  MSG="$(env -u ORCH_COORDINATOR -u ORCH_CODE_MODE PATH="$TMP/bin:$PATH" HOME="$TMP/home" ORCH_TERMINAL=xterm FAKE_OUT="$out" "${vars[@]}" bash "$SCRIPT" "$@" 2>&1)"; CODE=$?
  ARGV=()
  if [ "$CODE" = 0 ]; then for _ in $(seq 50); do [ -s "$out" ] && break; sleep 0.1; done; mapfile -d '' ARGV < "$out"; fi
}

NAME_C='Coordinator & "main" {x} \1'
run ok ORCH_COORDINATOR="$NAME_C" -- Shop "$TMP/project" $'Fix the cart.\nKeep $HOME as it is.'
check "starts" "$CODE" 0
BRIEF="${ARGV[-1]:-}"
contains "rule comes first" "${BRIEF%%$'\n'*}" "WHO GIVES YOU COMMANDS"
contains "coordinator's name goes in unchanged" "$BRIEF" "the session \"$NAME_C\", started"
check "no placeholder left" "$(grep -c '{COORDINATOR}' <<<"$BRIEF")" 0
contains "task follows the rule unchanged" "$BRIEF" $'YOUR TASK:\nFix the cart.\nKeep $HOME as it is.'
contains "Code Mode on, bypass" "${ARGV[*]:0:9}" "CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1"
contains "bypass flag" "${ARGV[*]}" "--dangerously-skip-permissions -- WHO GIVES"

run noname -- Shop "$TMP/project" task
check "no coordinator name: stops" "$CODE" 1; contains "and says what to set" "$MSG" "set ORCH_COORDINATOR"
run twolines ORCH_COORDINATOR=$'A\nB' -- Shop "$TMP/project" task
check "two-line name: stops" "$CODE" 1
run emptybrief ORCH_COORDINATOR=C -- Shop "$TMP/project" ""
check "empty brief: usage" "$CODE" 2
run nofolder ORCH_COORDINATOR=C -- Shop "$TMP/none" task
check "missing folder: stops" "$CODE" 1
run old ORCH_COORDINATOR=C FAKE_VERSION=2.1.100 -- Shop "$TMP/project" task
check "old Claude Code: stops" "$CODE" 1; contains "and says so" "$MSG" "too old"
run broken ORCH_COORDINATOR=C FAKE_FAIL=1 -- Shop "$TMP/project" task
check "claude --version fails: stops" "$CODE" 1; contains "with a message" "$MSG" "cannot read the Claude Code version"

mkdir "$TMP/copy"; cp "$SCRIPT" "$TMP/copy/"; SCRIPT="$TMP/copy/new-session.sh"
run norule ORCH_COORDINATOR=C -- Shop "$TMP/project" task
check "rule file missing: stops" "$CODE" 1; contains "and names it" "$MSG" "command-rule.txt"

if [ "$FAILED" = 0 ]; then rm -rf -- "${TMP:?}"; echo "all passed"; else echo "FAILED (files in $TMP)"; fi
exit "$FAILED"
