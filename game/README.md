# Santas Tannenfabrik — Godot-Projekt

Das eigentliche Spiel für Steam. Engine: **Godot 4.8**, Sprache: **GDScript**.

## Einrichten

1. Godot 4.8 (Standard-Version, nicht .NET) installieren:
   `winget install GodotEngine.GodotEngine` oder von https://godotengine.org/download
2. Godot starten, "Importieren" wählen und `game/project.godot` öffnen.
3. Mit F5 starten.

## Steuerung

- **WASD** laufen, **Shift** rennen, **Maus** umsehen
- **Linke Maustaste halten**: Baum fällen
- Über Stämme laufen sammelt sie ein, im gelben Ring werden sie verkauft
- **E** im Ring: Laden öffnen und schließen
- **G**: getragene Stämme ablegen
- **Esc**: Pause (Weiter, Einstellungen, Zum Hauptmenü, Beenden)
- **Esc** gibt die Maus frei, ein Klick fängt sie wieder ein

## Aufbau

| Pfad | Inhalt |
|------|--------|
| `project.godot` | Projekteinstellungen, Startszene, Autoload |
| `scenes/main.tscn` | Hauptszene: Licht, Boden, Zentrale, Verkaufszone, Spieler, HUD |
| `scenes/player.tscn` | Spielfigur mit Kamera und Werkzeug |
| `scenes/fir_tree.tscn` | Eine Tanne |
| `scenes/log.tscn` | Ein Stamm (Physik-Objekt) |
| `scripts/game_state.gd` | Autoload `GameState`: Geld, Werkzeuge, alle Spielzahlen, Signale |
| `scripts/main.gd` | Pflanzt den Wald, Verkaufszone, Schnee |
| `scripts/player.gd` | Steuerung, Fällen, Einsammeln, Kamerawackeln |
| `scripts/tool_view.gd` | Werkzeug in der Hand: Aussehen und Schlag-Animation |
| `scripts/fir_tree.gd` | Schaden, Umkippen mit Physik, Stämme erzeugen |
| `scripts/low_poly.gd` | Baut Tannen, Stümpfe, Felsen und Berge als Low-Poly-Meshes im Code |
| `scripts/scenery.gd` | Kulisse: Berge am Horizont, Felsen |
| `scripts/sfx.gd` | Autoload `Sfx`: Töne, im Code erzeugt |
| `scripts/fx.gd` | Autoload `Fx`: Späne und Schneewolken |
| `data/texte.csv` | **Alle Texte im Spiel**, eine Spalte pro Sprache. Im Code steht nur `tr("SCHLUESSEL")` |
| `scripts/texts.gd` | Lädt die Texte beim Start |
| `data/balance.gd` | **Alle Spielzahlen:** Preise, Schaden, Lebenspunkte, Kapazitäten |
| `scripts/save_file.gd` | Liest und schreibt JSON-Dateien für Spielstand und Einstellungen |
| `scripts/input_setup.gd` | Tastenbelegung |
| `scripts/hud.gd` | Anzeige |
| `scripts/menu.gd` | Hauptmenü über der lebenden Welt, Pause, Einstellungen |
| `scripts/settings.gd` | Autoload `Settings`: Lautstärke, Maus, Vollbild, Schatten, eigene Datei |
| `scripts/carry_view.gd` | Zeigt getragene Stämme im Arm oder auf dem Schlitten, der hinterhergezogen wird |
| `scripts/shop.gd` | Laden-Menü an der Zentrale, Knopf für ein neues Spiel |
| `tests/smoke_test.tscn` | Rauchtest der Kernschleife |

## Spielstand

Das Spiel speichert automatisch alle 20 Sekunden, nach jedem Verkauf und Kauf und
beim Schließen. Die Datei liegt unter
`%APPDATA%\Godot\app_userdata\Santas Tannenfabrik\savegame.json`. Ein neues Spiel
startet man im Hauptmenü. Die Einstellungen liegen daneben in `settings.json`.

## Tests

Unit-Tests für die Spiellogik (GUT, liegen unter `tests/unit/`):

```
godot --headless --path game -s addons/gut/gut_cmdln.gd
```

Am Ende steht `All tests passed!`. Der Rauchtest prüft ohne Fenster, ob Fällen,
Einsammeln, Verkaufen, Kaufen und Speichern im echten Spiel funktionieren:

```
godot --headless --path game res://tests/smoke_test.tscn
```

Wie Tests und Specs zusammengehören, steht in `docs/ARBEITSWEISE.md`.

Am Ende steht `RAUCHTEST: BESTANDEN`. Vor jedem Pull Request ausführen.

## Stand

Phase 2 läuft. Fällen hat Animation, Späne, Ton und Physik. Elfen, Fahrzeuge,
Sägewerk und Speichern fehlen noch. Was als Nächstes kommt, steht in [docs/PLAN.md](../docs/PLAN.md).
