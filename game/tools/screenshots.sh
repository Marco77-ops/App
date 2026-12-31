#!/usr/bin/env bash
# Nimmt Bildschirmfotos fester Situationen im Spiel auf (Hauptmenü, Wald, Laden ...).
#
#   bash game/tools/screenshots.sh            alle Bilder
#   bash game/tools/screenshots.sh laden      nur das Bild "laden"
#
# Öffnet ein Spielfenster, für alle Bilder gut zwei Minuten lang. Die Bilder liegen danach in
# game/screenshots/. Welche Situationen es gibt, steht in screenshots.gd.

set -u
TOOLS_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$TOOLS_DIR/.."

# Ohne Import kennt Godot neue Dateien noch nicht.
bash "$TOOLS_DIR/godot.sh" --headless --path . --import >/dev/null 2>&1

LOG=".godot/screenshots.log"

# Startet das Werkzeug. Erstes Argument: Grafiktreiber oder leer für den Standard.
run_tool() {
	local driver="$1"
	shift
	local driver_args=()
	if [ -n "$driver" ]; then
		driver_args=(--rendering-driver "$driver")
	fi
	bash "$TOOLS_DIR/godot.sh" --path . "${driver_args[@]}" res://tools/screenshots.tscn --quit-after 15000 -- "$@" >"$LOG" 2>&1
}

# SCREENSHOT_DRIVER erzwingt einen Grafiktreiber, zum Beispiel d3d12, vulkan oder opengl3.
run_tool "${SCREENSHOT_DRIVER:-}" "$@"
code=$?

# Auf manchen Windows-Rechnern stürzt Vulkan ab, vor allem wenn schon ein zweites
# Godot-Fenster offen ist. Direct3D 12 zeichnet dasselbe Bild und läuft dort stabil.
if [ "$code" -ne 0 ] && [ -z "${SCREENSHOT_DRIVER:-}" ] && [ -n "${LOCALAPPDATA:-}" ] \
		&& grep -q "Vulkan device was lost" "$LOG"; then
	echo "Vulkan ist abgestürzt, zweiter Versuch mit Direct3D 12."
	run_tool d3d12 "$@"
	code=$?
fi

grep -E "gespeichert|übersprungen|BILDSCHIRMFOTOS|^ERROR|SCRIPT ERROR" "$LOG" | head -40
if [ "$code" -ne 0 ] || ! grep -q "^BILDSCHIRMFOTOS:" "$LOG"; then
	echo "Das Werkzeug ist nicht sauber durchgelaufen (Exit-Code $code). Ganze Ausgabe: game/$LOG"
	exit 1
fi
