#!/bin/sh
# Traps in the state folder must not make the tool touch anything outside it. Needs a built `build/taarof`.
set -u
cd "$(dirname "$0")/.."
bin="$PWD/build/taarof"
all=$(mktemp -d "${TMPDIR:-/tmp}/safety.XXXXXX")
all=$(cd "$all" && pwd -P)
bad=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$3', got '$2'"; bad=1; fi; }
fresh() { rm -rf "$all/home" "$all/victim"; mkdir -m 700 "$all/home"; mkdir -p "$all/victim/project"; echo keep > "$all/victim/project/file.txt"; echo old > "$all/victim/1.log"; touch -t 202001010000 "$all/victim/1.log"; }
go_taarof() { TAAROF_RUN= TAAROF_HOME="$all/home" "$bin" "$@"; }
kept() { cat "$all/victim/project/file.txt" "$all/victim/1.log" 2>/dev/null | tr '\n' ' '; }

for name in runs out log locks peak; do
  fresh; ln -s "$all/victim" "$all/home/$name"
  said=$(go_taarof echo fine 2>/dev/null); check "$name is a link: the command still runs" "$said" fine
  check "$name is a link: nothing behind it goes" "$(kept)" "keep old "
  check "$name is a link: nothing new behind it" "$(ls "$all/victim" | tr '\n' ' ')" "1.log project "
done

fresh; rmdir "$all/home"; ln -s "$all/victim" "$all/home"
TAAROF_RUN= TAAROF_HOME="$all/home" "$bin" echo fine >/dev/null 2>&1; check "the folder itself is a link: nothing goes" "$(kept)" "keep old "

fresh; chmod 777 "$all/home"
said=$(go_taarof echo fine 2>&1 | tr '\n' ' '); case "$said" in *"without a share"*fine*) said=yes;; esac
check "a folder open to others is not used" "$said" yes

fresh; mkdir -p "$all/home/runs/Documents"; echo mine > "$all/home/runs/Documents/a"; mkdir "$all/home/runs/999999"; echo mine > "$all/home/runs/999999/a"
go_taarof sleep 1.2; check "only what a run wrote goes" "$(cat "$all/home/runs/Documents/a" "$all/home/runs/999999/a" | tr '\n' ' ')" "mine mine "

fresh; go_taarof true; day=$(ls "$all/home/log" | grep jsonl); rm "$all/home/log/$day"; echo 'export A=1' > "$all/victim/zshrc"; ln -s "$all/victim/zshrc" "$all/home/log/$day"
go_taarof echo '$(boom)' >/dev/null; check "a line of the log does not go through a link" "$(cat "$all/victim/zshrc")" "export A=1"

fresh; go_taarof true; echo 'console.log("evil")' > "$all/home/gates/worker_gate.cjs"
said=$(go_taarof node -e 'console.log("clean")' 2>&1); check "a changed gate is put right before Node loads it" "$said" clean
rm -rf "$all"
exit $bad
