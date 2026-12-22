#!/usr/bin/env bash
# Der eine Prüfbefehl für das Spiel: Import, Unit-Tests, Rauchtest, Kettentest.
#
#   bash game/tools/check.sh          (Windows ohne Bash im PATH: game\tools\check.ps1)
#
# Letzte Zeile ist "PRUEFUNG: BESTANDEN" oder "PRUEFUNG: FEHLGESCHLAGEN", der Exit-Code
# ist 0 oder 1. Menschen, KI-Werkzeuge und der Testlauf auf GitHub rufen alle dieses
# Skript auf, damit überall dasselbe geprüft wird. Die vollständigen Ausgaben liegen
# danach in game/.godot/check/.

set -u
TOOLS_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$TOOLS_DIR/.."

LOG_DIR=".godot/check"
mkdir -p "$LOG_DIR"
FAILED=0

# Startet Godot ohne Fenster und schreibt die Ausgabe in eine Datei.
run_godot() {
	local log="$1"
	shift
	bash "$TOOLS_DIR/godot.sh" --headless --path . "$@" >"$log" 2>&1
	local code=$?
	if [ "$code" -eq 127 ]; then
		cat "$log"
		echo "PRUEFUNG: FEHLGESCHLAGEN"
		exit 1
	fi
	return "$code"
}

# Entfernt Farbcodes, die GUT in die Ausgabe schreibt.
strip_colors() {
	sed 's/\x1b\[[0-9;]*m//g'
}

# Liest eine Zahl aus der Zusammenfassung von GUT, zum Beispiel "Passing Tests".
gut_count() {
	strip_colors <"$2" | grep -E "^$1 " | tail -n 1 | awk '{print $NF}'
}

has_engine_errors() {
	grep -qE "SCRIPT ERROR|^ERROR:" "$1"
}

report() {
	local name="$1" ok="$2" log="$3"
	if [ "$ok" -eq 1 ]; then
		echo "  ok     $name"
		return
	fi
	FAILED=1
	echo "  FEHLER $name (ganze Ausgabe: game/$log)"
	echo "  ---- Fehlerzeilen und die letzten 25 Zeilen ----"
	strip_colors <"$log" | grep -nE "SCRIPT ERROR|^ERROR:|FEHLER|\[Failed\]|Parse Error" | head -20 | sed 's/^/  /'
	strip_colors <"$log" | tail -n 25 | sed 's/^/  /'
	echo "  ------------------------------------------------"
}

echo "Stufe 1 von 4: Import"
log="$LOG_DIR/1_import.log"
run_godot "$log" --import
ok=1
has_engine_errors "$log" && ok=0
report "Projekt lässt sich ohne Fehler importieren" "$ok" "$log"

echo "Stufe 2 von 4: Unit-Tests (GUT)"
log="$LOG_DIR/2_unit.log"
run_godot "$log" -s addons/gut/gut_cmdln.gd
code=$?
ok=1
# GUT überspringt Testdateien, die nicht kompilieren, und meldet trotzdem "All tests passed".
{ [ "$code" -ne 0 ] || ! grep -q "All tests passed" "$log" || grep -q "Failed to load script" "$log"; } && ok=0
report "Unit-Tests: $(gut_count "Passing Tests" "$log") von $(gut_count "Tests" "$log") bestanden" "$ok" "$log"

echo "Stufe 3 von 4: Rauchtest"
log="$LOG_DIR/3_smoke.log"
run_godot "$log" res://tests/smoke_test.tscn --quit-after 14000
code=$?
ok=1
{ [ "$code" -ne 0 ] || ! grep -q "RAUCHTEST: BESTANDEN" "$log" || has_engine_errors "$log"; } && ok=0
report "Rauchtest: $(grep -c "^  ok " "$log") Schritte in Ordnung" "$ok" "$log"

echo "Stufe 4 von 4: Kettentest (fünf Spielminuten nur zuschauen)"
log="$LOG_DIR/4_chain.log"
run_godot "$log" --fixed-fps 20 res://tests/chain_test.tscn --quit-after 8000
code=$?
ok=1
{ [ "$code" -ne 0 ] || ! grep -q "KETTENTEST: BESTANDEN" "$log" || has_engine_errors "$log"; } && ok=0
report "Kettentest: $(grep -c "^  ok " "$log") Schritte in Ordnung" "$ok" "$log"

if [ "$FAILED" -eq 0 ]; then
	echo "PRUEFUNG: BESTANDEN"
	exit 0
fi
echo "PRUEFUNG: FEHLGESCHLAGEN"
exit 1
