#!/bin/sh
# Puts every tools/*.json into the program: Blood cannot read a file at build time.
#   tools/embed.sh          writes cli/builtin_tools.blood
#   tools/embed.sh --check  fails when that file is behind
set -eu
cd "$(dirname "$0")/.."
make_it() {
  echo '/// Made by tools/embed.sh from tools/*.json. Change those, not this.'
  echo 'namespace taarof'
  echo
  echo "pub const BUILTIN_TOOLS: [str; $(ls tools/*.json | wc -l | tr -d ' ')] = ["
  for f in tools/*.json; do printf '    r##"%s"##,\n' "$(cat "$f")"; done
  echo ']'
}
if [ "${1:-}" = --check ]; then make_it | cmp -s - cli/builtin_tools.blood || { echo "run tools/embed.sh" >&2; exit 1; }
else make_it > cli/builtin_tools.blood; fi
