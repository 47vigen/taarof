#!/bin/sh
# Builds both programs and packs them: packaging/package.sh prints the archive's path.
set -eu
cd "$(dirname "$0")/.."
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' cli/main.blood)
name="taarof-$version-macos-arm64"
blood build taarof.main -o build/taarof >&2
blood build panel.main -o build/panel >&2
mkdir -p "build/$name"
cp build/taarof "build/$name/taarof"
cp build/panel "build/$name/taarof-panel"
strip -x "build/$name/taarof" "build/$name/taarof-panel" >&2
codesign --force --sign - "build/$name/taarof" "build/$name/taarof-panel" >&2
cp LICENSE THIRD-PARTY-NOTICES.md README.md "build/$name/"
tar -czf "build/$name.tar.gz" -C build "$name"
echo "build/$name.tar.gz"
