#!/bin/sh
# Installs the version of Blood that workspace.blood pins.
set -eu
version=$(sed -n 's/^ *toolchain: "\(.*\)"$/\1/p' workspace.blood)
curl -fsSL "https://raw.githubusercontent.com/anomalyco/blood/v$version/tools/install/install.sh" -o "$RUNNER_TEMP/install-blood.sh"
sh "$RUNNER_TEMP/install-blood.sh" --version "$version"
echo "$HOME/.blood/bin" >> "$GITHUB_PATH"
