#!/bin/bash
# Sets taarof up in a home of its own, then asks real shells what they would run. Needs build/taarof.
# It leaves its folder in /private/tmp for you to look at. With --remove it also tries `taarof init --remove` there.
set -u
here=$(cd "$(dirname "$0")/.." && pwd); all=$(mktemp -d /private/tmp/taarof-init.XXXXXX) || exit 1
export HOME="$all/home" TAAROF_HOME="$all/state"; unset CLAUDE_CONFIG_DIR XDG_CONFIG_HOME CLAUDE_ENV_FILE TAAROF_RUN
mkdir -p "$HOME/.claude" "$HOME/.config/opencode" "$HOME/dotfiles" "$all/bin" "$all/venv/bin"; mkdir -m 700 "$TAAROF_HOME"
cp "$here/build/taarof" "$all/bin/"
for p in go pytest; do printf '#!/bin/sh\necho "real %s run=${TAAROF_RUN:+yes}"\n' $p > "$all/bin/$p"; chmod +x "$all/bin/$p"; done
sed 's/real/venv/' "$all/bin/pytest" > "$all/venv/bin/pytest"; chmod +x "$all/venv/bin/pytest"
echo '{"model": "x", "hooks": {"PreToolUse": [{"matcher": "Bash"}]}}' > "$HOME/dotfiles/settings.json"
ln -s "$HOME/dotfiles/settings.json" "$HOME/.claude/settings.json"; echo 'export MINE=1' > "$HOME/.zshrc"; echo "export PATH=\"$all/bin:\$PATH\"" > "$HOME/.zshenv"
export PATH="$all/bin:/usr/bin:/bin"

bad=0; check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got '$2', want '$3'"; bad=1; fi; }
sum() { (cd "$HOME" && find . -type f -print0 | sort -z | xargs -0 shasum | shasum); }
start=$(sum)

taarof init --yes --terminal --dry-run > /dev/null; check "a dry run changes nothing" "$(sum)" "$start"
taarof init < /dev/null > /dev/null; check "without a person and without --yes it does nothing" "$? $(sum)" "2 $start"
# A session that an app started with a settings folder of its own, as T3 Code does.
# A program of Apple's would not show its environment.
mkdir -p "$HOME/app/claude"; printf '#include <unistd.h>\nint main(void) { pause(); }\n' | cc -x c - -o "$all/bin/claude"
CLAUDE_CONFIG_DIR="$HOME/app/claude" claude & session=$!; sleep 0.2
taarof init --yes > /dev/null; check "init answers well" "$?" 0
kill $session; wait $session 2> /dev/null
check "a session's own settings folder gets the hook too" "$(grep -c ' hook claude' "$HOME/app/claude/settings.json")" 1
check "settings behind a link stay behind it" "$(readlink "$HOME/.claude/settings.json")" "$HOME/dotfiles/settings.json"
check "the terminal is left alone unless asked" "$(cat "$HOME/.zshrc")" "export MINE=1"
taarof init --yes --terminal > /dev/null; once=$(sum); taarof init --yes > /dev/null; check "twice is the same as once" "$(sum)" "$once"

hook=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["hooks"]["SessionStart"][0]["hooks"][0]["command"])' "$HOME/.claude/settings.json")
export CLAUDE_ENV_FILE="$all/env.sh"; echo 'export OTHER=1' > "$CLAUDE_ENV_FILE"
sh -c "$hook" < /dev/null; sh -c "$hook" < /dev/null
check "the hook adds its lines once and keeps others" "$(grep -c '^export' "$CLAUDE_ENV_FILE")" 2
for shell in bash zsh; do
  run() { $shell -c ". '$CLAUDE_ENV_FILE'; $1" 2>&1; }
  check "$shell: go test is caught" "$(run 'go test ./...')" "real go run=yes"
  check "$shell: go version passes" "$(run 'go version')" "real go run="
  check "$shell: pytest in an active environment is caught" "$(run "PATH=$all/venv/bin:\$PATH; pytest -q")" "venv pytest run=yes"
  check "$shell: off is off" "$(run 'TAAROF_OFF=1 go test ./...')" "real go run="
  check "$shell: a missing program stays missing" "$(run 'command -v pnpm; echo $?')" 1
done
check "an agent that starts zsh -c is caught too" "$(ZDOTDIR="$HOME" zsh -c 'go test ./...' 2> /dev/null)" "real go run=yes"
check "a new terminal catches it" "$(ZDOTDIR="$HOME" zsh -ic 'go test ./...' 2> /dev/null)" "real go run=yes"

node=$(PATH="$PATH:/opt/homebrew/bin:/usr/local/bin" command -v node)
if [ -n "$node" ]; then
  cat > "$all/p.mjs" <<J
const p = (await import('$HOME/.config/opencode/plugins/taarof.js')).default
let f; await p.setup({ shell: { hook: (n, g) => { f = g } } }); const e = { env: { PATH: '/x' } }; f(e); f(e)
const o = { env: {} }; await (await p.server())['shell.env']({}, o); console.log(e.env.PATH.split(':').length, o.env.PATH.startsWith('$TAAROF_HOME'))
J
  check "the OpenCode plugin puts the links first, once" "$("$node" "$all/p.mjs" 2> /dev/null)" "2 true"
fi

if [ "${1:-}" = --remove ]; then
  taarof init --remove > /dev/null; check "remove answers well" "$?" 0
  check "our files are gone" "$(ls "$TAAROF_HOME" 2> /dev/null; find "$HOME" -name '*taarof*')" ""
  check "the session's hook is gone too, with nobody running" "$(grep -c ' hook claude' "$HOME/app/claude/settings.json")" 0
  check "the start file is as before" "$(cat "$HOME/.zshrc")" "export MINE=1"
fi
echo "looked at in $all"
exit $bad
