#!/usr/bin/env bash
# Bouwt de downloads voor Windows en macOS, met de geluiden van ElevenLabs erin.
# Gebruik: tools/release/build_with_sounds.sh /pad/naar/Godot /map/met/geluiden
#
# Werkt in een kopie van de laatste commit, zodat de geluiden nooit in de
# repository komen. De zips komen in build/export/.
set -euo pipefail

cd "$(dirname "$0")/../.."
root="$PWD"
godot="$1"
sounds="$2"
copy="$(mktemp -d)"
trap 'rm -rf "$copy"' EXIT

git archive HEAD | tar -x -C "$copy"
local_sounds="$copy/assets/audio/local"
# Zonder .gdignore neemt Godot de map mee; 'keep' laat de bestanden zoals ze zijn.
rm -f "$local_sounds/.gdignore"
for file in "$sounds"/*.wav; do
	cp "$file" "$local_sounds/"
	printf '[remap]\n\nimporter="keep"\n' > "$local_sounds/$(basename "$file").import"
done

mkdir -p "$copy/build/Windows" "$root/build/export"
rm -f "$root"/build/export/IronFront-{Windows,Mac}.zip
cd "$copy"
"$godot" --headless --path . --import > /dev/null 2>&1 || true
log="$copy/export.log"
"$godot" --headless --path . --export-release Windows build/Windows/IronFront.exe 2>&1 | tee "$log"
"$godot" --headless --path . --export-release macOS "$root/build/export/IronFront-Mac.zip" 2>&1 | tee -a "$log"
if grep -Eq 'SCRIPT ERROR|Parse Error|Failed to export|configuration errors' "$log"; then
	echo "Fout: het exporteren is niet goed gegaan." >&2
	exit 1
fi
cp tools/release/LEESMIJ.txt build/Windows/
(cd build/Windows && zip -q "$root/build/export/IronFront-Windows.zip" IronFront.exe LEESMIJ.txt)
zip -qj "$root/build/export/IronFront-Mac.zip" tools/release/LEESMIJ.txt
ls -l "$root/build/export"
