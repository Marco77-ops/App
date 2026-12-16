# Einstieg für KI-Modelle und neue Mitwirkende

Diese Datei ist der Startpunkt. Lies sie ganz, bevor du etwas änderst.

## Worum es geht

Drei Leute (Alexandros, Marco, Emre) bauen ein Low-Poly-Holzfäller-Spiel in
Ego-Sicht für Steam: vom Fällen mit der Nagelfeile bis zur automatischen
Holzfabrik, mit Weihnachts-Humor. Der Code entsteht überwiegend mit KI-Werkzeugen.

## Was wo liegt

| Pfad | Was es ist | Darf geändert werden? |
|------|------------|-----------------------|
| `game/` | **Das eigentliche Spiel** (Godot 4.8, GDScript) | Ja, hier wird gearbeitet |
| `docs/ARBEITSWEISE.md` | **Wie gearbeitet wird:** klären, Beispiele zeigen, Spec, Tests, bauen | Nur ergänzen |
| `docs/specs/` | Specs für größere Mechaniken | Ja |
| `docs/PLAN.md` | Roadmap mit nummerierten Aufgaben | Ja, Status pflegen |
| `docs/ENTSCHEIDUNGEN.md` | Getroffene Entscheidungen und offene Punkte | Nur ergänzen, nichts still umwerfen |
| `docs/KONZEPT.md` | Spielkonzept und Story-Ideen | Ja |
| `docs/TECHNIK.md` | Engine-Vergleich und Marktlage mit Quellen | Ja |
| `3d/` | Alter Browser-Prototyp (Three.js), nur Anschauung | Nein, eingefroren |
| `index.html`, `js/`, `css/` | 2D-Clicker, geht von `main` live auf GitHub Pages | Nur auf ausdrücklichen Wunsch |
| `PROJECT_RULES.md` | Regeln des 2D-Clickers, gelten großteils auch hier | Nein |

## So findest du die nächste Aufgabe

1. `docs/ENTSCHEIDUNGEN.md` und `docs/ARBEITSWEISE.md` lesen. Getroffene
   Entscheidungen nicht neu aufrollen.
2. In `docs/PLAN.md` die oberste offene Aufgabe der aktuellen Phase nehmen,
   außer der Mensch nennt eine andere.
3. Hängt die Aufgabe an einem offenen Punkt (O1 bis O9), erst nachfragen.
4. Vor dem Bauen klären, was gewollt ist, und Beispiele zeigen, wie in
   `docs/ARBEITSWEISE.md` beschrieben. Dann Spec, dann Tests, dann Code.

## Arbeitsweise mit Git

- `main` nie direkt ändern. Von dort geht der 2D-Clicker automatisch live.
- Gemeinsamer Arbeitsstand ist der Branch `dev`.
- Pro Aufgabe ein kurzer Branch von `dev`, benannt nach der Aufgabe,
  zum Beispiel `p2-03-staemme-tragen`. Dann Pull Request nach `dev`.
- Commit-Format wie bisher im Repo: `Typ: Beschreibung`, zum Beispiel
  `Feature: Stämme tragen (P2-03)`.
- Vor Commit, Push oder Pull Request den Menschen fragen, wenn er das nicht
  schon erlaubt hat.

## Technische Regeln für `game/`

- Godot **4.8**, Standard-Version. Nur GDScript, kein C#.
- GDScript mit Typangaben (`var hp: float`, `func f() -> void`), Einrückung mit Tabs.
- Bezeichner im Code auf Englisch, Kommentare und Texte im Spiel auf Deutsch.
- Ein Skript hat eine Aufgabe. Spielzahlen (Preise, Schaden, Tempo) gehören
  nach `scripts/game_state.gd` oder in Daten-Dateien, nicht verstreut in den Code.
- Skripte sprechen über Signale und den Autoload `GameState` miteinander,
  nicht über feste Pfade quer durch den Szenenbaum.
- Szenen (`.tscn`) möglichst im Godot-Editor ändern. Zwei Leute sollten nicht
  gleichzeitig dieselbe Szene ändern, das gibt Konflikte.
- Der Ordner `game/.godot/` ist ein Cache und gehört nicht ins Repo. Die
  `.uid`-Dateien neben den Skripten gehören ins Repo.
- Nur Assets mit freier Lizenz (am besten CC0). Quelle und Lizenz in
  `game/assets/LIZENZEN.md` eintragen.
- Nur Mechaniken und Genre-Ideen übernehmen. Kein Nachbau eines bestimmten
  Spiels mit dessen Namen, Figuren, Grafik oder Levels.

## Prüfen, bevor etwas als fertig gilt

```
godot --headless --path game --import
godot --headless --path game -s addons/gut/gut_cmdln.gd
godot --headless --path game res://tests/smoke_test.tscn
```

Die Unit-Tests müssen mit `All tests passed!` enden. Logik bekommt zuerst einen
Unit-Test unter `game/tests/unit/`, dann den Code.

Der Rauchtest muss `RAUCHTEST: BESTANDEN` ausgeben, und die Ausgabe darf keine
Zeile mit `SCRIPT ERROR` oder `ERROR:` enthalten. Wer eine neue Mechanik baut,
erweitert den Rauchtest. Danach das Spiel einmal wirklich starten und die
Änderung ausprobieren. Ein grüner Test ersetzt das nicht.

Unter Windows heißt das Programm nach der Installation über winget
`Godot_v4.8-stable_win64_console.exe` und liegt unter
`%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*`.

## Nach getaner Arbeit

- Aufgabe in `docs/PLAN.md` abhaken.
- Neue Entscheidungen in `docs/ENTSCHEIDUNGEN.md` eintragen, mit Datum und Namen.
- `game/README.md` anpassen, wenn sich Steuerung oder Aufbau geändert haben.
