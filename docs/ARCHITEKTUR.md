# Zielbild der Architektur

Stand: 16.12.2026, Entwurf zu `P3-08`. Beschreibt, wie das Spiel ab Phase 3 aufgebaut ist,
damit Gebäude, Fahrzeuge und Arbeiter nicht jedes Mal neu erfunden werden.
Was heute schon so gebaut ist, steht in der Spalte "Heute".

## Vier Schichten

| Schicht | Aufgabe | Liegt in | Heute |
|---------|---------|----------|-------|
| **Daten** | Was es gibt und was es kostet: Waren, Werkzeuge, Gebäude, Fahrzeuge, Texte | `game/data/` | `balance.gd`, `texte.csv` |
| **Zustand** | Was der Spieler gerade hat: Geld, Lager, gebaute Gebäude, Fortschritt | Autoloads `GameState`, später `Factory` | `game_state.gd` |
| **Simulation** | Rechnet weiter: Produktion, Aufträge der Arbeiter. Reine Rechnung ohne Szenen | `game/scripts/sim/` | `factory_sim.gd` (Gebäude), `forest_plan.gd` (wo Bäume stehen), `truck_sim.gd` und `truck_route.gd` (Holz-LKW), `flow_status.gd` (was stockt), `crew.gd` (Elfen und Lohn), `elf_sim.gd` und `territory.gd` (Arbeit und Revier der Elfen), `machines.gd` und `harvester_sim.gd` (Harvester und Skidder) |
| **Darstellung** | Zeigt den Zustand und nimmt Eingaben an | Szenen und ihre Skripte | `hud.gd`, `shop.gd`, `menu.gd` |

Die Regel dahinter: **Daten und Simulation kennen keine Szenen.** Sie lassen sich deshalb
ohne Fenster in Unit-Tests durchrechnen. Die Darstellung liest den Zustand und hört auf Signale,
sie rechnet selbst nichts aus.

## Waren, Gebäude und Fahrzeuge als Daten

Alles hat eine feste Kennung (`&"log"`, `&"sawmill"`). Namen sind Schlüssel aus `texte.csv`.

```gdscript
# game/data/goods.gd
const GOODS := {
	&"log":   {"name": "GOOD_LOG",   "price": 5},
	&"board": {"name": "GOOD_BOARD", "price": 4},
}

# game/data/buildings.gd: ein Gebäude ist ein Rezept mit Kosten.
const BUILDINGS := {
	&"sawmill": {
		"name": "BUILDING_SAWMILL", "cost": 800,
		"inputs": {&"log": 1}, "outputs": {&"board": 4}, "seconds": 8.0,
		"input_storage": 20, "output_storage": 80,
		"scene": "res://buildings/sawmill/sawmill.tscn",
	},
}
```

Ein neues Gebäude ist damit ein Eintrag plus eine Szene. Stufen (Upgrades) sind eine Liste
von Änderungen am selben Eintrag, zum Beispiel `"levels": [{"cost": 500, "seconds": 6.0}]`.
Fahrzeuge und Arbeiter folgen demselben Muster: Eintrag mit Tempo, Ladung und Preis.

## Zustand: was gebaut ist

`Factory` (Autoload, ab `P3-03`) hält eine Liste gebauter Dinge. Jedes ist ein Dictionary:

```gdscript
{"id": 7, "type": &"sawmill", "position": [12.0, 0.0, -30.0], "rotation": 90.0,
 "level": 0, "input": {&"log": 3}, "output": {&"board": 12}, "progress": 0.4}
```

Die Szene eines Gebäudes bekommt ihre `id` und zeigt an, was dort steht. Sie ändert den
Zustand nur über Funktionen von `Factory` (zum Beispiel `deliver(id, good, amount)`).

Stand 16.12.2026: Mit dem ersten Gebäude liegt diese Liste noch in `GameState.buildings`.
Der eigene Autoload `Factory` kommt mit dem zweiten Gebäude.

## Simulation: ein fester Takt

`FactorySim.step(buildings, seconds)` rechnet alle Gebäude einen Schritt weiter:
Reicht der Eingang und ist im Ausgang Platz, läuft `progress` hoch, bei 1.0 werden die
Waren umgebucht. `Factory` ruft das viermal pro Sekunde auf. So bleibt die Fabrik auch mit
hundert Gebäuden billig, und ein Test kann "zehn Minuten Sägewerk" in Millisekunden rechnen.

Arbeiter und Fahrzeuge bewegen sich als echte Körper in der Welt (Physik und Wegfindung von
Godot). Welchen Auftrag sie haben, entscheidet die Simulation: Sie vergibt Aufträge wie
"hole 10 Stämme von A nach B", die Figur führt ihn aus und meldet sich zurück.

Solange das Spiel aus ist, läuft nichts weiter. Fortschritt im Hintergrund ist kein Ziel (E5).

## Spielstand

Eine JSON-Datei mit Versionsnummer, aufgeteilt nach Bereichen. Jeder Bereich hat eine
Funktion zum Schreiben und eine zum Lesen, `GameState` setzt sie nur zusammen.

```json
{"version": 2,
 "player": {"money": 240, "tool_level": 2, "carry_level": 1, "carrying": 4, "position": [0, 0.1, 11]},
 "world": {"seed": 20261216, "felled": [4, 17]},
 "factory": {"next_id": 8, "buildings": [], "vehicles": [], "workers": []},
 "progress": {"unlocked": []}}
```

Ändert sich der Aufbau, steigt `version`, und eine Funktion `migrate_1_to_2` hebt alte Stände
an. Dafür gibt es je einen Unit-Test mit einem alten Beispiel-Spielstand. Der heutige Stand
ist Version 1 und flach, der Umbau auf Version 2 gehört zu `P3-03`.

## Wie Teile miteinander reden

- Über Signale und die Autoloads, nie über feste Pfade quer durch den Szenenbaum.
- Eine Mechanik pro Skript. `game_state.gd` wächst nicht weiter, Neues bekommt eigene Dateien.
- Jede Regel der Simulation hat einen Unit-Test, jeder neue Ablauf einen Schritt im Rauchtest.

## Abhängig von offenen Punkten

- **O10 (wie Szenen entstehen):** Dieses Zielbild geht von der Mischform aus. Gebäude und
  Fahrzeuge werden `.tscn`-Szenen, Menüs bleiben vorerst Code. Bis das Team entschieden hat,
  fragt die KI vor einer neuen Szene nach.
- **O11 (Ordner nach Mechanik):** Neues ab Phase 3 liegt in Ordnern wie
  `game/buildings/sawmill/`. Bestehende Dateien ziehen erst um, wenn das Team zustimmt.
- **O12 und O15 (wofür das Holz, wie tief die Kette):** Das Rezept-Muster trägt beide Antworten.
  Eine längere Kette sind mehr Einträge in `GOODS` und `BUILDINGS`, kein anderer Aufbau.
