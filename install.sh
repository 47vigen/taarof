#!/bin/sh
# Builds this checkout, puts it in ~/.local/bin and sets the Mac up. For everybody else there is Homebrew.
#   ./install.sh [HOST] [--terminal]     HOST is another Mac, over ssh. It needs no Blood, and gets no panel
# To take it out: `taarof init --remove`, then delete ~/.local/bin/taarof and taarof-panel.
set -eu
cd "$(dirname "$0")"
host=; case "${1:-}" in "" | --*) ;; *) host=$1; shift ;; esac
archive=$(packaging/package.sh)
new=${archive%.tar.gz}

# Runs on the Mac that gets it. `mv` replaces the file in one step, so running commands keep the old one.
put='cd "$HOME/.local/bin"
if [ -e taarof ] && ! grep -aq "share of this Mac that grows and shrinks" taarof; then
  rm -f .taarof.new; echo "$PWD/taarof is another program, so nothing was installed" >&2; exit 1
fi
mv .taarof.new taarof
if [ -e .taarof-panel.new ]; then mv .taarof-panel.new taarof-panel; fi'

if [ -n "$host" ]; then
  ssh "$host" 'mkdir -p .local/bin'
  scp -q "$new/taarof" "$host:.local/bin/.taarof.new"
  # A login shell, so that `init` sees the programs that person has.
  ssh "$host" "$put; exec zsh -lc 'PATH=\"\$HOME/.local/bin:\$PATH\" taarof init --yes $*'"
else
  mkdir -p "$HOME/.local/bin"
  cp "$new/taarof" "$HOME/.local/bin/.taarof.new"
  cp "$new/taarof-panel" "$HOME/.local/bin/.taarof-panel.new"
  sh -c "$put"
  PATH="$HOME/.local/bin:$PATH" taarof init --yes "$@"
fi
