# Spec: Abkürzungen zum Testen

Aufgabe im Plan: `P4-08` · Stand: gebaut, Selberspielen steht aus · 17.12.2026 · gebaut mit Claude, ohne Rückfrage

## Wozu

Ab Phase 4 geht es um Dinge, die erst nach einer Stunde Spielzeit auftauchen. Ohne Abkürzung beginnt
jeder Test bei der Nagelfeile. Der Testmodus gibt Geld, spult vor und lädt fertige Spielstände. Er ist
ein Werkzeug für uns und kein Teil des Spiels: Spieler bekommen ihn nie zu sehen.

## So funktioniert es

1. **F1** schaltet den Testmodus ein. Oben rechts erscheint in Pink "TESTMODUS" mit den Tasten.
   Solange er aus ist, tun die Tasten unten nichts und es ist nichts zu sehen.
2. **1** gibt 1.000 €. Das geht auch bei offenem Laden.
3. **2** schaltet das Vorspulen um: Alles läuft viermal so schnell, auch der Spieler, das Sägewerk
   und der Kran. Noch einmal **2** oder **F1** stellt das normale Tempo wieder her.
4. **3** lädt den fertigen Spielstand "Stunde eins", **4** lädt "Stunde zwei", **5** lädt "Stunde drei", **6** lädt
   "Stunde vier", **7** lädt "Stunde fünf". Die Welt wird dafür neu aufgebaut, man steht danach an der Zentrale, bei "Stunde drei" am Waldrand bei den
   Maschinen, bei "Stunde vier" vor Schreinerei und Fertighaus-Werk, bei "Stunde fünf" zwischen den Seilbahnen.
5. **8** gibt das nächste Schmuckstück (`docs/specs/sammelobjekte.md`). Zwölfmal gedrückt hat man die goldene Nagelfeile.
6. **F1** schaltet den Testmodus wieder aus.

Im Hauptmenü und in der Pause wirken die Tasten nicht.

### Der echte Spielstand bleibt heil

Vor der ersten Abkürzung speichert das Spiel den echten Stand noch einmal. Ab dann speichert es bis
zum Beenden in eine eigene Datei, `savegame_test.json`, die neben `savegame.json` liegt. Oben rechts
steht das dabei. Wer das Spiel neu startet, ist wieder bei seinem echten Spielstand, so wie er vor der
ersten Abkürzung war. Den Testmodus nur einzuschalten ändert daran noch nichts.

"Neues Spiel" im Hauptmenü löscht nach einer Abkürzung deshalb auch nur den Testspielstand.

### Für eine Veröffentlichung abschalten

Drei Sicherungen, jede reicht für sich:

- Die Abkürzungen gibt es nur in Entwickler-Builds (`OS.is_debug_build()`). Ein Export für Spieler
  (in Godot "Export Project" ohne den Haken "Export With Debug", auf der Kommandozeile
  `--export-release`) enthält sie nicht: `main.gd` hängt die Anzeige dann gar nicht ein.
- `ENABLED` in `game/scripts/dev_tools.gd` auf `false` schaltet sie überall ab, auch im Editor.
- Ohne **F1** wirkt keine Taste.

## Zahlen

Alle in `game/scripts/dev_tools.gd`. Es sind keine Spielzahlen, deshalb stehen sie nicht in `balance.gd`.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Geld je Tastendruck | 1.000 € (`MONEY_STEP`) | Reicht für das Sägewerk, drei Mal drücken für den Rückewagen |
| Vorspulen | 4-fach (`FAST_FORWARD`) | Spürbar schneller, die Physik bleibt dabei stabil |
| Welt der Spielstände | Startwert 20261217 (`PRESET_SEED`) | Immer derselbe Wald, damit alle dasselbe sehen |

Fertige Spielstände (`PRESETS`). Gefällt sind immer die Bäume, die der Zentrale am nächsten stehen.

| | Stunde eins | Stunde zwei | Stunde drei | Stunde vier | Stunde fünf |
|---|---|---|---|---|---|
| Gedacht für | Phase 3 testen: Fahrzeug, Sägewerk | Phase 4 testen: Automation | Phase 5 testen: Harvester und Skidder (`maschinen.md`) | Phase 5 testen: Schreinerei und Fertighaus-Werk (`schreinerei.md`) | Phase 5 testen: Seilbahnen (`foerderstrecken.md`) |
| Geld | 300 € | 2.500 € | 5.000 € | 8.000 € | 12.000 € |
| Werkzeug | Kettensäge | Kettensäge | Kettensäge und Harvester | wie Stunde drei | wie Stunde drei |
| Transport | Großer Schlitten | Großer Schlitten und Rückewagen | dazu Holz-LKW und Skidder | wie Stunde drei | wie Stunde drei |
| Zentrale | Stufe 1 | Stufe 3 | Stufe 4 | Stufe 4 | Stufe 4 |
| Sägewerk | keins | Stufe 2, mit 20 Stämmen und 40 Brettern | Stufe 2, dazu Polter und Hütte mit vier Elfen | dazu Schreinerei mit 8 Brettern jeder Art und Werk mit halbem Haus | wie Stunde vier, aber Stufe 4, mit allen drei Seilbahnen und 400 Stämmen im Polter |
| Gefällte Bäume | 190 von 2.000 | 250 von 2.000 | 320 von 2.000 | 320 von 2.000 | 320 von 2.000 |

Die Werte sind geschätzt. Anhaltspunkt für Stunde eins ist `docs/specs/balance-anfang.md`: Die
Kettensäge ist nach 35 Minuten erreichbar, bis alle Werkzeuge und Schlitten gekauft sind, fallen 184 Bäume.

## Aussehen, Animation, Ton

Eine Textanzeige oben rechts in Pink, einer Farbe, die das Spiel sonst nicht benutzt. Kein Ton.
Beim Geld erscheint oben der übliche Hinweis ("Test: +1.000 €"). Bild `testmodus` im
Bildschirmfoto-Werkzeug.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `game/tests/unit/test_dev_tools.gd`.

- Eine Fassung für Spieler hat keine Abkürzungen, der Testmodus lässt sich dort nicht einschalten.
- Ohne Testmodus tut keine Abkürzung etwas, auch der Speicherort bleibt der echte.
- Den Testmodus nur einzuschalten ändert den Speicherort nicht.
- Die erste Abkürzung lässt den echten Stand speichern und stellt danach auf die Testdatei um.
- Geschenktes Geld steht nie im echten Spielstand.
- Wer den Testmodus ausschaltet, speichert weiter in die Testdatei.
- Die Testdatei ist nie die Datei des echten Spielstands.
- Geld: genau ein Schritt je Tastendruck.
- Vorspulen schaltet um, und das Ausschalten des Testmodus beendet es.
- Ein fertiger Spielstand setzt genau das, was die Tabelle sagt, und ersetzt, was vorher da war.
- Ein fertiger Spielstand übersteht Speichern und Laden unverändert (nichts wird begrenzt oder verworfen).
- Gefällt sind die Bäume rund um die Zentrale, kein stehender Baum bleibt mitten im Kahlschlag.
- Das Sägewerk steht dort, wo man es auch selbst bauen dürfte.
- Stunde zwei ist weiter als Stunde eins, und es stehen noch Bäume zum Testen.
- Ein unbekannter Spielstand tut nichts.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

Alexandros war beim Bauen nicht da. Diese Punkte sind Claudes Empfehlung und lassen sich einzeln ändern:

- **Tasten F1 und 1 bis 8.** F5 bis F10 sind im Godot-Editor belegt (starten, stoppen, anhalten) und
  fallen deshalb weg. Ändern: `press` in `game/scripts/dev_overlay.gd` und der Text `TEXT_KEYS` darüber.
- **Erst einschalten, dann wirken die Tasten.** So löst im normalen Spiel niemand versehentlich etwas
  aus. Alternative wäre ein Startparameter, das ist beim Start über die Verknüpfung aber umständlich.
- **Eigene Datei für den Testspielstand.** Dafür kann man einen Testspielstand nach dem Beenden nicht
  weiterspielen, man lädt ihn mit 3 oder 4 neu. Zurück zum alten Verhalten: in `dev_tools.gd` den
  Inhalt von `_protect_save` leeren. Dann landet alles im echten Spielstand.
- **Was in den beiden Spielständen steckt.** Geschätzt, siehe Tabelle. Ändern: `PRESETS` in `dev_tools.gd`.
- **Vorspulen macht alles schneller**, statt nur die Fabrik weiterzurechnen. Das funktioniert später
  auch für Arbeiter und Fahrzeuge, die sich durch die Welt bewegen.
- **Die Texte des Testmodus stehen im Code** und nicht in `game/data/texte.csv`, anders als die Regel
  in `AGENTS.md` sagt. Kein Spieler sieht sie, und so landen sie nicht bei einer Übersetzung.
- **Die Aufgabe `P4-09` (Waldplan) ist dazugekommen**, weil die Spielstände wissen müssen, wo Bäume stehen.

## Zurücknehmen

Den Commit von P4-08 auf `dev` zurücknehmen. Commit und Befehl stehen in `docs/AENDERUNGEN.md`.
Spielstände bleiben gültig. Die Datei `savegame_test.json` bleibt liegen und stört nicht.
Nur abschalten: `ENABLED` in `game/scripts/dev_tools.gd` auf `false`.

## Nicht Teil dieser Aufgabe

- Ein Testspielstand, den man nach dem Beenden weiterspielt, oder eine Auswahl im Hauptmenü.
- Eigene Spielstände als Vorlage ablegen.
- Die Zeit um einen festen Betrag weiterspringen (zum Beispiel zehn Minuten Sägewerk auf einen Schlag).
- Weitere Abkürzungen: Bäume nachwachsen lassen, an einen Ort springen, einzelne Dinge freischalten.
- Ein Menü zum Anklicken statt Tasten.
- Spielstände für spätere Stunden. Die kommen, wenn es den Inhalt dafür gibt.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest ist erweitert und grün
- [x] Bild `testmodus` aus dem Bildschirmfoto-Werkzeug angesehen
- [x] Der echte Weg über Tastendruck und Neuladen der Welt einmal ohne Fenster durchgespielt
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] F1, dann 4: Man steht in "Stunde zwei" mit Sägewerk und Rückewagen
  - [ ] Passen die beiden Spielstände zu dem, was du nach einer und zwei Stunden erwartest?
  - [ ] Nach dem Neustart ist der eigene Spielstand unverändert da
  - [ ] Vorspulen ruckelt auf deinem Rechner nicht
