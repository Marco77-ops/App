#!/usr/bin/env bash
# Baut die Modelle in Blender und nimmt die Stilbilder in Godot auf.
#
#   bash docs/entwuerfe/stilbilder/quelle/bilder.sh                  alles
#   bash docs/entwuerfe/stilbilder/quelle/bilder.sh zentrale_neu     nur dieses Bild
#   OHNE_BLENDER=1 bash ...                                          Modelle nicht neu bauen
#
# Arbeitet in game/_stil/ und lässt das Spiel selbst unberührt. Den Ordner danach löschen.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
GAME="$(cd "$HERE/../../../../game" && pwd)"
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.2/blender.exe}"
mkdir -p "$GAME/_stil/modelle" "$GAME/_stil/bilder"
touch "$GAME/_stil/modelle/.gdignore" "$GAME/_stil/bilder/.gdignore"
cp "$HERE/stilbild.gd" "$HERE/stilbild.tscn" "$GAME/_stil/"
if [ -z "${OHNE_BLENDER:-}" ]; then
	"$BLENDER" --background --factory-startup --python-exit-code 1 --python "$HERE/modelle.py" -- "$(cd "$GAME/_stil/modelle" && (pwd -W 2>/dev/null || pwd))" \
		| grep -E "MODELL|FERTIG|Error|error"
fi
cd "$GAME"
bash tools/godot.sh --headless --path . --import >/dev/null 2>&1
bash tools/godot.sh --path . res://_stil/stilbild.tscn --quit-after 20000 -- "$@" 2>&1 | grep -E "BILD|ERROR|Parse|at:|push_error" | head -40
