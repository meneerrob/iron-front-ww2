#!/usr/bin/env bash
# Downloadt Godot voor GitHub Actions en controleert het bestand.
# Zet daarna de variabele GODOT voor de volgende stappen.
set -euo pipefail

dir="$RUNNER_TEMP/godot"
file="Godot_v${GODOT_RELEASE}_linux.x86_64"
base="https://github.com/godotengine/godot/releases/download/${GODOT_RELEASE}"

mkdir -p "$dir"
cd "$dir"
curl -fsSLO --retry 3 "$base/$file.zip"
curl -fsSLO --retry 3 "$base/SHA512-SUMS.txt"
grep " $file.zip\$" SHA512-SUMS.txt | sha512sum --check --strict -
unzip -q "$file.zip"
echo "GODOT=$dir/$file" >> "$GITHUB_ENV"
