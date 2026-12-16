#!/usr/bin/env bash
# Findet Godot und startet es mit den übergebenen Argumenten.
#
#   bash game/tools/godot.sh --version
#   bash game/tools/godot.sh --path game          (startet das Spiel)
#
# Reihenfolge der Suche: Umgebungsvariable GODOT, dann "godot" oder "godot4" im PATH,
# dann die Installation über winget unter Windows. Wer Godot woanders liegen hat,
# setzt GODOT auf den vollen Pfad des Programms.

find_godot() {
	if [ -n "${GODOT:-}" ]; then
		printf '%s\n' "$GODOT"
		return 0
	fi
	local name
	for name in godot godot4; do
		if command -v "$name" >/dev/null 2>&1; then
			command -v "$name"
			return 0
		fi
	done
	if [ -n "${LOCALAPPDATA:-}" ]; then
		local base="$LOCALAPPDATA"
		if command -v cygpath >/dev/null 2>&1; then
			base="$(cygpath -u "$LOCALAPPDATA")"
		fi
		# Die Konsolen-Fassung zeigt die Ausgabe im Terminal, die andere nicht.
		local exe
		for exe in "$base"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v*_win64_console.exe; do
			if [ -f "$exe" ]; then
				printf '%s\n' "$exe"
				return 0
			fi
		done
	fi
	return 1
}

GODOT_BIN="$(find_godot)" || {
	echo "Godot wurde nicht gefunden. Godot 4.8 installieren oder die Variable GODOT auf das Programm setzen." >&2
	exit 127
}

# Git Bash unter Windows schreibt Argumente wie res://... sonst in Windows-Pfade um.
export MSYS_NO_PATHCONV=1
export MSYS2_ARG_CONV_EXCL='*'

exec "$GODOT_BIN" "$@"
