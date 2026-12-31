# Entwürfe

Hier liegen die Vorschläge mit Varianten, die im Chat mit Claude entstanden sind, als Kopie im Repo.
Die Originale liegen als Artefakte bei claude.ai. Die Links dorthin öffnen sich nur für Alexandros,
deshalb liegt hier alles, was das Team zum Ansehen braucht.

Was entschieden wurde, steht nicht hier, sondern in `docs/ENTSCHEIDUNGEN.md`. Diese Seite sagt nur,
was wo liegt und welche Variante gewählt wurde.

## Zum Durchklicken

Ordner öffnen und `index.html` doppelt anklicken. Die Übersicht zeigt alle Varianten verkleinert
nebeneinander, mit den Notizen aus dem Original. Über "In voller Größe öffnen" kommt man zur einzelnen
Variante und kann sie ausprobieren. Es braucht kein Internet und keinen Server.

| Ordner | Worum es geht | Varianten | Gewählt | Original |
|--------|---------------|-----------|---------|----------|
| `hauptmenue/` | Hauptmenü, Pause und Einstellungen (`P2-06`) | A Menü über der lebenden Welt, B Schlichtes Menü, C Kein Hauptmenü, dazu die Einstellungen | A | https://claude.ai/artifact/3TfqysvJep9ZuJ465Zo3SR |
| `laden/` | Laden neu gestalten (`P3-15`) | A Kacheln mit Reitern, B Liste mit Vorschau, C Stufenleiter | C (E22) | https://claude.ai/artifact/TkdMXJ2C8BTKU3QRtzxPcf |
| `belohnung/` | Belohnungsmomente (`P3-10`) | A Nächstes Ziel, B Zahltag, C Prämien | A und B zusammen (E23) | https://claude.ai/artifact/SNSPHEVppjpEfdrTSbucRS |
| `phase4-automation/` | Automation in Phase 4: Arbeiter (`P4-01`, `P4-02`), Holz-LKW (`P4-03`), Lager (`P4-04`), Übersicht (`P4-05`) | je Frage A, B und C, dazu drei Figuren für die Elfen | Arbeiter B, Figur B, Holz-LKW A, Lager B, Übersicht A und C (E24 bis E28) | https://claude.ai/artifact/7vmWiJfuCxAWNzH9kLFjD2 |
| `baumarten/` | Verschiedene Baumarten (`P5-05`): Tanne, Birke, Kiefer, Eiche | A Alles gemischt, B Nach Zonen, C Nur Optik und Riesenbäume | A und B gemischt (E31) | https://claude.ai/artifact/17pBG8bA3ccSdx6WeVXAXq |
| `stilbilder/` | Look des Spiels (O17): Zentrale und Wald, heute gegen Entwurf mit Modellen aus Blender und neuem Licht | Voller Entwurf, Nur neues Licht, Sparsame Fassung | Richtung gefällt Alexandros, Umsetzung erst mit `P6-01` | https://claude.ai/artifact/LS7APWgRCZx9vmbyKyCCug |
| `maschinen/` | Harvester und Skidder (`P5-02`): wer fährt, wofür der Skidder, wie gefällt wird, Aussehen, dazu ein Rechner für den Wald | je Frage A, B und C | Fahrer C, Skidder A (vorläufig), Fällen A, Aussehen A (E33 bis E36) | https://claude.ai/artifact/51oRDEv1jEGWQkor6vUSDt |
| `schreinerei/` | Schreinerei und Fertighaus-Werk (`P5-01`): was die Schreinerei baut, wie ein Haus entsteht, was mit dem fertigen Haus passiert, Aussehen, dazu ein Rechner | je Frage A, B und C | Schreinerei C, Hausbau A, Haus C, Aussehen A (E37 bis E40) | https://claude.ai/artifact/H1Ry62118YSArKeZJjvxHN |
| `foerderstrecken/` | Förderstrecken zwischen Gebäuden (`P5-03`): was sie verbinden, wie man sie baut, was der LKW danach macht, Aussehen, dazu ein Rechner fürs Sägewerk | je Frage A, B und C | Verbinden B, Bauen A, LKW A, Aussehen C, neue Säge-Stufe (E41 bis E45) | https://claude.ai/artifact/3RJa5ZHJR8sWyraT5BmSGV |
| `story/` | Story, Ziele und Ende (`P5-04`): Geschichte, Erzählen, Ziele, Ende, danach. Eine einzelne Seite ohne `*.dc.html`, die Bilder sind aus dem Spiel (`quelle/LIESMICH.md`) | je Frage A, B und C | Ziele A (E47). Die Story kommt ganz ans Ende (E48), Geschichte, Erzählen und Ende sind offen | https://claude.ai/artifact/7sBYuRMYNCD1RmoKVYAwcH |
| `sammelobjekte/` | Sammelobjekte (`P3-13`): was man sammelt, wie man es findet, wo man es ansieht, Belohnung. Eine einzelne Seite ohne `*.dc.html`, die Bilder sind aus dem Spiel (`quelle/LIESMICH.md`) | je Frage A, B und C | überall A (E49 bis E52) | https://claude.ai/artifact/5vpPEaFKeSKWhqu1bT4h9B |
| `vier-weichen.html` | Vier Weichen für das Konzept, eine einzelne Seite | je Weiche mehrere | noch offen (O12 bis O16) | liegt nur hier |

## Zum Lesen

| Datei | Was es ist | Original |
|-------|------------|----------|
| `vier-weichen.md` | Die vier Weichen als Text | liegt nur hier |
| `optik-und-assets.md` | Vorschlag zu Optik und Asset-Packs | liegt nur hier |
| `roadmap-technik-story.md` | Erster Wurf vom 16.12.2026: Three.js oder Godot, Spielkonzept, zehn Story-Ideen, Roadmap in acht Phasen | https://claude.ai/artifact/PYeXAF4fip6Lzu6daTtXSj |
| `best-practices-ki.md` | Abgleich des Repos mit Best Practices für Spieleentwicklung mit KI, mit Änderungspaketen A, B und C | https://claude.ai/artifact/BLCViwaZcWB7ajEQVqdGm9 |

Die beiden letzten sind ein Stand vom 16.12.2026 und werden hier nicht gepflegt. Was daraus geworden
ist, steht in `docs/PLAN.md`, `docs/TECHNIK.md`, `docs/KONZEPT.md` und `docs/ENTSCHEIDUNGEN.md`. Bei
einem Widerspruch gelten diese vier.

## Wie die Ordner aufgebaut sind

- `*.dc.html` und `canvas.json` sind unverändert aus dem Artefakt übernommen. Jede `*.dc.html` ist eine
  Variante, `Main.dc.html` ist die, die im Original als erste stand. `canvas.json` beschreibt die
  Zeichenfläche: Titel, Reihenfolge und Notizen.
- `index.html` ist die Übersicht. Sie ist hier neu entstanden, aus den Angaben in `canvas.json`.
- `support.js` lädt nur `../dc-shim.js`. Im Original steht an dieser Stelle die Laufzeit von Claudes
  Design-Fläche, die nicht ins Repo gehört.
- `dc-shim.js` ist ein kleiner eigener Ersatz für diese Laufzeit. Er kann genau das, was die Entwürfe
  benutzen: Werte einsetzen, Bedingungen, Listen, Klicks. Bewegen, Zoomen und Kommentieren der
  Zeichenfläche gibt es hier nicht.

## Einen neuen Entwurf dazulegen

1. Ordner mit kurzem Namen anlegen und die eigenen Dateien des Artefakts hineinlegen (`*.dc.html`,
   `canvas.json`). Die Laufzeit-Dateien des Artefakts nicht mitkopieren.
2. `support.js` aus einem Nachbarordner kopieren.
3. `index.html` aus einem Nachbarordner kopieren und Titel, Text und Varianten anpassen.
4. Hier in der Tabelle eintragen, sobald gewählt wurde auch die Wahl.

Zeigt eine Variante rohe Platzhalter wie `{{ name }}`, benutzt sie etwas, das `dc-shim.js` noch nicht kann.
