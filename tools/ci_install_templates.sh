#!/usr/bin/env bash
# Downloadt de exportsjablonen van Godot voor GitHub Actions en controleert ze.
set -euo pipefail

file="Godot_v${GODOT_RELEASE}_export_templates.tpz"
base="https://github.com/godotengine/godot/releases/download/${GODOT_RELEASE}"
target="$HOME/.local/share/godot/export_templates/${GODOT_RELEASE/-/.}"

cd "$RUNNER_TEMP"
curl -fsSLO --retry 3 "$base/$file"
curl -fsSLO --retry 3 "$base/SHA512-SUMS.txt"
grep " $file\$" SHA512-SUMS.txt | sha512sum --check --strict -
unzip -q "$file"
mkdir -p "$target"
mv templates/* "$target/"
