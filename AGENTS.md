# Einstieg für KI-Modelle und neue Mitwirkende

Diese Datei ist der Startpunkt. Lies sie ganz, bevor du etwas änderst.
Sie bleibt unter 150 Zeilen: Wer eine Regel ergänzt, prüft, ob dafür eine andere weg kann.
Hier steht nur, was man nicht aus dem Code lesen kann.

## Worum es geht

Drei Leute (Alexandros, Marco, Emre) bauen ein Low-Poly-Holzfäller-Spiel in
Ego-Sicht für Steam: vom Fällen mit der Nagelfeile bis zur automatischen
Holzfabrik, mit Weihnachts-Humor. Der Code entsteht überwiegend mit KI-Werkzeugen.

## Was wo liegt

| Pfad | Was es ist | Darf geändert werden? |
|------|------------|-----------------------|
| `game/` | **Das eigentliche Spiel** (Godot 4.8, GDScript) | Ja, hier wird gearbeitet |
| `game/tools/` | Prüfbefehl und Bildschirmfoto-Werkzeug, siehe "Prüfen" unten | Ja |
| `docs/ARBEITSWEISE.md` | **Wie gearbeitet wird:** klären, Beispiele zeigen, Spec, Tests, bauen | Nur ergänzen |
| `docs/specs/` | Specs für größere Mechaniken, Vorlage in `VORLAGE.md` | Ja |
| `docs/PLAN.md` | Roadmap mit nummerierten Aufgaben und "Fertig, wenn" | Ja, Status pflegen |
| `docs/ENTSCHEIDUNGEN.md` | Getroffene Entscheidungen (E) und offene Punkte (O) | Nur ergänzen, nichts still umwerfen |
| `docs/AENDERUNGEN.md` | Was wann auf `dev` kam, was wegblieb und wie man es zurücknimmt | Ja, je Aufgabe eine Zeile in eigenem Commit |
| `docs/KONZEPT.md` | Spielkonzept und Story-Ideen | Ja |
| `docs/entwuerfe/` | Vorschläge mit Varianten, über die das Team noch entscheidet | Ja |
| `docs/TECHNIK.md` | Engine-Vergleich und Marktlage mit Quellen | Ja |
| `3d/` | Alter Browser-Prototyp (Three.js), nur Anschauung | Nein, eingefroren |
| `index.html`, `js/`, `css/`, `scripts/` | 2D-Clicker, geht von `main` live auf GitHub Pages | Nur auf ausdrücklichen Wunsch |
| `PROJECT_RULES.md`, `TECH_STACK.md`, `README.md` | Gehören zum 2D-Clicker und gelten nur dort (E16) | Nein |

## So findest du die nächste Aufgabe

1. In `docs/PLAN.md` den Abschnitt "Übergabe" lesen, dann `docs/ENTSCHEIDUNGEN.md` und
   `docs/ARBEITSWEISE.md`. Getroffene Entscheidungen nicht neu aufrollen.
2. In `docs/PLAN.md` die oberste offene Aufgabe der aktuellen Phase nehmen,
   außer der Mensch nennt eine andere.
3. Hängt die Aufgabe an einem offenen Punkt (O1 bis O17), erst nachfragen.
4. Vor dem Bauen klären, was gewollt ist, und Beispiele zeigen, wie in
   `docs/ARBEITSWEISE.md` beschrieben. Dann Spec, dann Tests, dann Code.
5. Eine Aufgabe aus dem Plan ist eine Sitzung. Für die nächste Aufgabe neu anfangen.

## Arbeitsweise mit Git

- `main` nie direkt ändern. Von dort geht der 2D-Clicker automatisch live.
- Gemeinsamer Arbeitsstand ist der Branch `dev`.
- Pro Aufgabe ein kurzer Branch von `dev`, benannt nach der Aufgabe,
  zum Beispiel `p2-03-staemme-tragen`. Dann Pull Request nach `dev`.
- Commit-Format: `Typ: Beschreibung (Aufgabe)`, zum Beispiel
  `Feature: Stämme tragen (P2-03)`. Übliche Typen: Feature, Fix, Docs, Tooling.
- Vor Commit, Push oder Pull Request den Menschen fragen, wenn er das nicht
  schon erlaubt hat.

## Wenn mehrere gleichzeitig arbeiten

Oft laufen mehrere KI-Sitzungen und Menschen zur selben Zeit im Repo.

- Jede Aufgabe bekommt einen eigenen Git-Worktree unter `.worktrees/<aufgabe>`
  (`git worktree add -b <branch> .worktrees/<aufgabe> origin/dev`). Im Hauptordner
  keinen Branch wechseln, solange dort jemand anderes arbeitet.
- Diese Dateien braucht fast jede Aufgabe: `game/scripts/game_state.gd`,
  `game/scenes/main.tscn`, `game/project.godot`. Wer eine davon ändert, schreibt
  das im Plan hinter seine Aufgabe und hält die Änderung klein.
- Zwei Leute ändern nie gleichzeitig dieselbe Szene (`.tscn`). Das gibt
  Konflikte, die sich kaum von Hand lösen lassen.
- Vor dem Pushen den neuesten Stand von `dev` holen und die Tests noch einmal laufen lassen.

## Technische Regeln für `game/`

- Godot **4.8**, Standard-Version. Nur GDScript, kein C#.
- GDScript mit Typangaben (`var hp: float`, `func f() -> void`), Einrückung mit Tabs.
- Bezeichner im Code auf Englisch, Kommentare und Texte im Spiel auf Deutsch.
- Texte, die der Spieler sieht, stehen nie direkt im Code, sondern in `game/data/texte.csv`.
  Im Code steht `tr("SCHLUESSEL")`. Ein Unit-Test prüft, dass kein Schlüssel fehlt.
  Kommentare erklären das Warum, nicht das Was.
- Ein Skript hat eine Aufgabe. Spielzahlen (Preise, Schaden, Tempo) gehören
  nach `game/data/balance.gd`, nicht verstreut in den Code.
- Logik und Darstellung sind getrennt: Regeln liegen in `GameState` und sind ohne
  Szene testbar, Szenen und Ansichts-Skripte zeigen nur an.
- Skripte sprechen über Signale und den Autoload `GameState` miteinander,
  nicht über feste Pfade quer durch den Szenenbaum.
- Fehler nie still schlucken: Was schiefgehen kann (Datei fehlt, Spielstand kaputt),
  wird abgefangen, mit `push_warning` gemeldet und hat einen sinnvollen Ersatzwert.
- Wie Szenen entstehen (im Editor, als Text oder aus Code), ist offen (O10). Bis dahin
  vor einer neuen Szene oder einem neuen Menü nachfragen, welcher Weg gewollt ist.
- Der Ordner `game/.godot/` ist ein Cache und gehört nicht ins Repo. Die
  `.uid`-Dateien neben den Skripten gehören ins Repo.
- Nur Assets mit freier Lizenz (am besten CC0). Quelle und Lizenz in
  `game/assets/LIZENZEN.md` eintragen, ebenso, ob etwas mit KI erzeugt wurde (E17).
- Nur Mechaniken und Genre-Ideen übernehmen. Kein Nachbau eines bestimmten
  Spiels mit dessen Namen, Figuren, Grafik oder Levels.
- Neue Addons oder fremde Werkzeuge nur nach Rückfrage und nur aus bekannten Quellen.

## Fallen

Hier landet alles, was man einer KI zweimal sagen musste. Kurz halten.

- **Godot-API nicht aus dem Gedächtnis.** Viele Beispiele im Netz und im Modellwissen
  sind für Godot 3 oder ältere 4er-Versionen. Im Zweifel in der Doku für 4.8 nachsehen:
  https://docs.godotengine.org/en/4.8/
- **`.tscn` und `project.godot` als Text ändern ist heikel.** Danach immer den
  Prüfbefehl laufen lassen. Ein Tippfehler macht die Szene unlesbar.
- **Tests fassen nie den echten Spielstand an.** Sie setzen `GameState.save_path` auf
  eine eigene Datei und räumen sie danach weg.
- **`--headless` zeichnet nichts.** Grüne Tests sagen nichts über das Aussehen. Dafür gibt es
  das Bildschirmfoto-Werkzeug.
- **Neue Skripte brauchen ihre `.uid`-Datei.** Sie entsteht beim Import und wird mit committet.

## Prüfen, bevor etwas als fertig gilt

Ein Befehl prüft alles, was sich automatisch prüfen lässt (Import, Unit-Tests, Rauchtest, Kettentest):

```
bash game/tools/check.sh          # Windows in PowerShell: game\tools\check.ps1
```

Die letzte Zeile muss `PRUEFUNG: BESTANDEN` lauten. Bei Rot zeigt das Skript die
Fehlerzeilen, die ganze Ausgabe liegt in `game/.godot/check/`. GitHub ruft bei jedem
Push dasselbe Skript auf. Das Skript findet Godot selbst (PATH, winget unter Windows
oder die Variable `GODOT`).

Logik bekommt zuerst einen Unit-Test unter `game/tests/unit/`, dann den Code.
Wer eine neue Mechanik baut, erweitert den Rauchtest (`game/tests/smoke_test.gd`).

Wer etwas Sichtbares ändert (Menü, Anzeige, Welt, Modell), nimmt Bilder auf und sieht sie an:

```
bash game/tools/screenshots.sh    # Windows in PowerShell: game\tools\screenshots.ps1
```

Das öffnet für etwa 20 Sekunden ein Spielfenster und legt Bilder fester Situationen
nach `game/screenshots/`. Neue sichtbare Dinge bekommen dort eine eigene Aufnahme
(Liste `SHOTS` in `game/tools/screenshots.gd`). Die Bilder gehören nicht ins Repo.

Danach das Spiel einmal wirklich starten und die Änderung ausprobieren. Grüne Tests
und Bilder ersetzen das nicht, weil sie kein Spielgefühl prüfen.

## Nach getaner Arbeit

- Aufgabe in `docs/PLAN.md` abhaken und in `docs/AENDERUNGEN.md` eintragen (eigener Commit).
- Neue Entscheidungen in `docs/ENTSCHEIDUNGEN.md` eintragen, mit Datum und Namen.
- `game/README.md` anpassen, wenn sich Steuerung oder Aufbau geändert haben.
- Dem Menschen als Beleg die Ausgabe des Prüfbefehls und bei Sichtbarem die Bilder zeigen,
  nicht nur "läuft".
