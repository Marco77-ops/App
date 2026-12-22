# Arbeitsweise

So entsteht dieses Spiel: erst klären, dann festhalten, dann testen und bauen.
Festgelegt von Alexandros am 16.12.2026. Die Schritte 1 und 2 (Klären, Beispiele zeigen)
beschreiben seinen Workflow mit der KI. Marco und Emre dürfen diese beiden Schritte
handhaben, wie sie wollen. Die Schritte 3 bis 7 und die Testregeln gelten für alle,
die nach `dev` liefern, damit der gemeinsame Stand stabil bleibt.

## Der Ablauf einer Aufgabe

### 1. Klären, was gewollt ist

Bevor Code entsteht, fragt die KI nach allem, was die Aufgabe offen lässt und was das
Ergebnis verändern würde. Sie fragt nicht nach Dingen, die schon in `docs/` stehen.

- Eine Frage nach der anderen, die wichtigste zuerst, jeweils mit einer Empfehlung.
- Am Ende wiederholt die KI in zwei bis drei Sätzen, was gebaut wird und was nicht.
- Kleine, eindeutige Aufgaben (ein Tippfehler, eine Zahl ändern) brauchen das nicht.

### 2. Recherchieren und Beispiele zeigen, bevor gebaut wird

Zuerst schaut die KI nach, was sich bewährt hat: Wie lösen gut bewertete Spiele des
Genres das, und welche Richtlinien gibt es dazu (zum Beispiel die Game Accessibility
Guidelines, die Xbox Accessibility Guidelines und Valves Vorgaben für das Steam Deck)?
Übernommen werden Muster und Prinzipien, nie das Aussehen eines bestimmten Spiels.
Die wichtigsten Punkte stehen mit Quelle beim Entwurf oder in der Spec.

Wo es mehrere sinnvolle Wege gibt, zeigt die KI zwei bis drei konkrete Varianten
und sagt, welche sie nehmen würde. **Alles, was man sieht (Menüs, Anzeigen, Gebäude,
Fahrzeuge), wird als sichtbarer Entwurf nebeneinander gezeigt**, in dem man klicken
und kommentieren kann, nicht als Textbeschreibung:

- **Design und Aussehen:** Bilder oder kurze Beschreibungen der Varianten,
  zum Beispiel drei Formen für ein Fahrzeug oder zwei Aufteilungen für ein Menü.
- **Logik:** ein durchgerechnetes Beispiel mit echten Zahlen, zum Beispiel
  "Sägewerk Stufe 1: 1 Stamm wird in 8 Sekunden zu 4 Brettern, ein Brett bringt 3 €".
- **Animation und Spielgefühl:** Beschreibung des Ablaufs in Schritten mit Dauer,
  zum Beispiel "Axt holt 0,2 s aus, schlägt 0,1 s, Kamera wackelt leicht".

Der Mensch wählt aus oder korrigiert. Erst dann geht es weiter.

### 3. Spec schreiben

- Jede Aufgabe in `docs/PLAN.md` hat ein **"Fertig, wenn"** mit prüfbaren Punkten.
- Größere Mechaniken (Fahrzeuge, Produktionsgebäude, Arbeiter) bekommen eine eigene
  Seite unter `docs/specs/`. Vorlage: `docs/specs/VORLAGE.md`.
- Die Spec enthält die Zahlen, die in Schritt 2 gewählt wurden.

### 4. Tests zuerst für die Logik

Für jede Regel aus der Spec entsteht ein Unit-Test, bevor der Code dazu entsteht.
Der Test schlägt erst fehl, dann wird gebaut, bis er grün ist.

### 5. Bauen

Nach den technischen Regeln in `AGENTS.md`. Wichtigste Regel für die Testbarkeit:
**Logik und Darstellung sind getrennt.** Zahlen und Regeln liegen in `GameState`
und Daten-Dateien. Szenen und Ansichts-Skripte zeigen nur an, was dort steht.

### 6. Prüfen

Alle drei Stufen aus dem nächsten Abschnitt, bei Sichtbarem dazu die Bilder aus dem
Bildschirmfoto-Werkzeug. Erst wenn alles grün ist, wird gepusht.

### 7. Abschließen

Plan abhaken, neue Entscheidungen in `docs/ENTSCHEIDUNGEN.md` eintragen,
`game/README.md` anpassen, wenn sich Steuerung oder Aufbau geändert haben.

## Eine Aufgabe, ein Chat, ein Branch

Festgelegt von Alexandros am 16.12.2026: Jede Aufgabe aus `docs/PLAN.md` wird wie ein Issue behandelt.
Sie bekommt einen frischen Chat und einen eigenen Branch von `dev`, der danach nach `dev` zusammengeführt
wird. Lange Chats über viele Aufgaben kosten unnötig viel. GitHub-Issues legen wir vorerst nicht an,
das Team hat darüber noch nicht entschieden. Der Plan muss deshalb jede Aufgabe so beschreiben, dass ein
frischer Chat sie ohne Vorwissen übernehmen kann.

## Tests in drei Stufen

| Stufe | Was sie prüft | Wo | Wann |
|-------|---------------|----|------|
| Unit-Tests (GUT) | Reine Logik: Preise, Kaufen, Tragen, Verkaufen, Spielstand, Balance-Regeln | `game/tests/unit/test_*.gd` | Vor dem Code geschrieben, laufen in Sekunden |
| Rauchtest | Der ganze Ablauf im echten Spiel: fällen, einsammeln, verkaufen, kaufen, speichern | `game/tests/smoke_test.gd` | Wird bei jeder neuen Mechanik erweitert |
| Selbst spielen | Aussehen, Gefühl, Ton, Tempo | Checkliste in der Spec oder im "Fertig, wenn" | Nach jeder Aufgabe, von einem Menschen |

**Was wie gründlich getestet wird:** Die Logik wird vollständig getestet, auch die
Fehlerfälle (kein Geld, voll beladen, kaputter Spielstand). Aussehen und Gefühl werden
nicht automatisch getestet, weil sie sich ständig ändern und kein Test merkt, ob sich
ein Axtschlag gut anfühlt. Dafür gibt es das Selberspielen.

### Tests ausführen

```
bash game/tools/check.sh          # Windows in PowerShell: game\tools\check.ps1
```

Das Skript startet Import, Unit-Tests, Rauchtest und Kettentest und endet mit `PRUEFUNG: BESTANDEN`
oder `PRUEFUNG: FEHLGESCHLAGEN`. Es ist die einzige Stelle, an der die Befehle stehen.
Im Godot-Editor gibt es für die Unit-Tests unten auch den Reiter "GUT".

Für alles Sichtbare nimmt `game/tools/screenshots.sh` Bilder fester Situationen auf
(Hauptmenü, Wald, Laden und so weiter). So kann auch eine KI das Ergebnis ansehen, bevor
ein Mensch spielt. Das ersetzt das Selberspielen nicht, fängt aber grobe Fehler früh ab.

Tests fassen nie den echten Spielstand an. Sie setzen `GameState.save_path`
auf eine eigene Datei und räumen sie danach weg.

### Automatisch auf GitHub

Bei jedem Push nach `dev` und jedem Pull Request nach `dev`, der `game/` ändert,
läuft derselbe Prüfbefehl automatisch (`.github/workflows/game-tests.yml`).
Ein Pull Request mit roten Tests wird nicht gemergt.

## Dokumentation

Schlank und aktuell statt viel und veraltet. Welche Datei wofür da ist, steht an einer
Stelle: in der Tabelle "Was wo liegt" in `AGENTS.md`.

- Eine Sache steht an einem Ort. Andere Dateien verweisen dorthin, statt sie zu wiederholen.
- In die Doku gehört, was man nicht aus dem Code lesen kann: Absichten, Entscheidungen,
  Zahlen mit Begründung, Fallen. Dateilisten und Abläufe im Code gehören nicht hinein.
- Eine veraltete Zeile ist schlimmer als eine fehlende. Wer eine findet, korrigiert sie sofort.

Code-Kommentare erklären das Warum, nicht das Was.
