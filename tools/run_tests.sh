#!/usr/bin/env bash
# Draait alle tests zonder venster.
# Gebruik: tools/run_tests.sh [pad-naar-godot]
#
# Godot kan bij scriptfouten exitcode 0 geven. Daarom telt een run alleen als
# geslaagd wanneer de slotregel in het log staat en er geen scriptfouten zijn.
set -uo pipefail

cd "$(dirname "$0")/.."

godot="${1:-${GODOT:-}}"
if [[ -z "$godot" ]]; then
	if command -v godot >/dev/null 2>&1; then
		godot="godot"
	else
		godot="/Applications/Godot.app/Contents/MacOS/Godot"
	fi
fi
if ! command -v "$godot" >/dev/null 2>&1; then
	echo "Godot niet gevonden: $godot" >&2
	echo "Geef het pad mee: tools/run_tests.sh /pad/naar/Godot" >&2
	exit 2
fi

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
error_pattern='SCRIPT ERROR|Parse Error|Failed to load script|Failed loading resource'

run() {
	"$godot" --headless --path . "$@" 2>&1 | tee -a "$log"
	return "${PIPESTATUS[0]}"
}

status=0
echo "== Importeren"
# De allereerste keer mist het lettertype van het project nog; dat is geen fout.
"$godot" --headless --path . --import >/dev/null 2>&1
run --import || status=1
echo "== Tests"
run --script res://tests/run_tests.gd || status=1
echo "== Hoofdscene starten"
run --quit-after 30 && run res://scenes/main/main.tscn --quit-after 30 || status=1

if grep -Eq "$error_pattern" "$log"; then
	echo "Fout: scriptfouten gevonden in het log." >&2
	status=1
fi
if ! grep -q '^TESTS GESLAAGD: ' "$log"; then
	echo "Fout: de testrunner heeft geen geslaagde run gemeld." >&2
	status=1
fi

if [[ $status -eq 0 ]]; then
	echo "RESULTAAT: geslaagd"
else
	echo "RESULTAAT: gefaald" >&2
fi
exit "$status"
