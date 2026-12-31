# Plan und Roadmap

Stand: 31.12.2026. Ziel ist ein Steam-Release (siehe [ENTSCHEIDUNGEN.md](ENTSCHEIDUNGEN.md)).
Es gibt kein festes Datum. Jede Phase endet mit etwas Spielbarem.

**Alles hier ist MVP, bis echte Grafik drin ist** (Alexandros, 16.12.2026). Die Phasen 1 bis 5
bauen Konzept, Logik und Spielmechanik mit Platzhalter-Optik. Erst mit richtigen Modellen,
Licht und Ton (O17, Phase 6) heißt es nicht mehr MVP.

## Übergabe: Hier geht es weiter (31.12.2026)

Für alle, die neu einsteigen, auch für eine KI in einem frischen Chat. Wie gearbeitet wird, steht in
[ARBEITSWEISE.md](ARBEITSWEISE.md): sichtbare Varianten vor jeder Aufgabe, gebaut wird erst nach der Wahl.

**Reihenfolge (Alexandros, 30.12.2026, E46, geändert am 31.12.2026 mit E48):** erst alles einbauen, dann schön machen, dann
beleben, dann selbst testen. Die Story kommt ganz ans Ende, Gameplay und Spielgefühl gehen vor.
Für keinen der Punkte gibt es fertige Varianten, außer beim Design. Also vor jedem Varianten zeigen und wählen lassen.

1. Die letzte übrige Mechanik: `P5-06` Weihnachts-Optik für Upgrades
2. `P6-01` das neue Design, so sparsam, dass es auf dem Laptop von Alexandros mit 30 Bildern pro Sekunde läuft (`P6-05`)
3. `P6-07` eine deutlich lebhaftere Welt
4. `P6-08` Easter Eggs und Geheimnisse
5. Endspurt: Alexandros spielt selbst und prüft vor allem, ob es Spaß macht
6. `P5-09` Story und Ende (O1, O13). Ob das vor oder nach dem Endspurt kommt, ist nicht gesagt, nur "sehr weit hinten"

**Später noch einmal fragen:** Alexandros will, dass "sichs geil spielt" (E48). Einen eigenen Schritt am Spielgefühl, zum Beispiel an
Fällen, Tragen und Fahren, gibt es bisher nicht. Am 31.12.2026 hat er erst die Sammelobjekte gewählt.

`P5-01` Schreinerei und Fertighaus-Werk, `P5-03` Förderstrecken (30.12.2026), `P5-04` Beförderungen und `P3-13` Sammelobjekte
(31.12.2026) sind gebaut.

**Wo das neue Design steckt:** in `docs/entwuerfe/stilbilder/`. Die Datei `index.html` dort im Browser
öffnen, sie zeigt den Entwurf neben dem heutigen Stand. Im Spiel ist davon noch nichts eingebaut. Die Modelle
liegen nicht fertig im Repo, `quelle/modelle.py` erzeugt sie mit Blender neu (Anleitung: `quelle/LIESMICH.md`).
Was zu beachten ist, steht bei `P6-01`, die Meinungen stehen bei O17.

**Getestet wird am Ende.** Alexandros spielt erst im großen Stil, wenn alles gebaut ist, und möchte dafür einen
großen Testplan. Den gibt es noch nicht. Er entsteht aus den Checklisten "Selberspielen" in `docs/specs/` und
prüft vor allem diese Punkte, die bisher nur gerechnet oder automatisch getestet sind:

- Preise, Tempo, Holzmengen und Lohn, auch von Möbeln und Häusern
- Stau-Meldung und die Taste E am Lager
- Fahrgefühl von LKW und Harvester
- Ob sich die Seilbahnen lohnen und die Masten nicht im Weg stehen
- Laufwege der Elfen
- Ob die Aufgaben der Beförderungen führen, ohne zu nerven, und ob oben links nicht zu viel steht
- Ob man die Sammelobjekte findet, das Klingeln nicht nervt und die goldene Nagelfeile Spaß macht

**Noch offen:**

- Ob der Rückewagen neben dem Skidder nützlich genug ist (E34)
- Story (O1) und O12 bis O16
- Echte Töne (`P3-14`) und die Steam-Seite (`P4-07`)
- Ob der alte Spielstand vom 16.12. zurückgeholt wird. Die Sicherung heißt
  `savegame_sicherung_2026-12-16.json` und liegt nur auf dem Rechner von Alexandros, neben `savegame.json`.
  Ohne sein Okay nichts daran ändern.

## So liest man diesen Plan

- Jede Aufgabe hat eine Nummer wie `P2-03`. Branches und Commits nennen diese Nummer.
- `[x]` ist erledigt, `[ ]` ist offen. Wer eine Aufgabe anfängt, schreibt seinen
  Namen dahinter, damit niemand doppelt arbeitet.
- Eine Phase ist fertig, wenn alle Punkte unter "Fertig, wenn" stimmen.
- Aufgaben innerhalb einer Phase stehen in sinnvoller Reihenfolge. Im Zweifel
  die oberste offene Aufgabe nehmen.

## Überblick

| Phase | Inhalt | Status |
|-------|--------|--------|
| 0 | Browser-Prototyp, nur ein erster Blick fürs Auge | Erledigt |
| 1 | MVP: Godot-Projekt mit roher Kernschleife, Regeln, Arbeitsweise | Technisch fertig, Bestätigung durch Marco und Emre offen |
| 2 | MVP: Kernschleife in Ego-Sicht | Erledigt, von Alexandros gespielt am 16.12.2026 |
| 3 | MVP: Transport und Verarbeitung | Gebaut, offen sind `P3-06` und `P3-14` |
| 4 | MVP: Automation | Gebaut, offen ist `P4-07` |
| 5 | MVP: Fabrik, Story und Welt | In Arbeit |
| 6 | Feinschliff | Offen |
| 7 | Steam | Offen |

## Phase 0: Browser-Prototyp (erledigt)

Der Ordner `3d/` enthält einen spielbaren Three.js-Prototyp. Er zeigt den ganzen
Bogen im Kleinen und dient nur als Anschauung. Er wird nicht weitergebaut.

## Phase 1: MVP und Fundament

Ziel: Der MVP steht in Godot. Die Kernschleife läuft roh (fällen, tragen, verkaufen,
kaufen), und alle drei können das Projekt öffnen, starten und ändern, ohne sich
gegenseitig zu stören.

- [x] `P1-01` Godot-Projekt in `game/` anlegen (Godot 4.8, GDScript)
- [x] `P1-02` Grundgerüst: Ego-Steuerung, Wald, Baum fällen, Stämme, Verkauf, zwei Upgrades
- [x] `P1-03` Rauchtest für die Kernschleife (`game/tests/smoke_test.tscn`)
- [x] `P1-04` Plan, Konzept und Entscheidungen im Repo ablegen
- [x] `P1-05` Einstiegsdatei für KI-Modelle (`AGENTS.md`)
- [ ] `P1-06` Marco und Emre installieren Godot 4.8 und starten das Projekt
- [ ] `P1-07` Team bestätigt die Entscheidungen E1 bis E18 oder ändert sie (Entscheidungsliste in `docs/ENTSCHEIDUNGEN.md`)
- [x] `P1-08` Regeln für das 3D-Spiel festlegen (E16, von Alexandros festgelegt, Bestätigung über `P1-07`)
- [x] `P1-09` CI erweitern: Unit-Tests und Rauchtest laufen bei jedem Push und Pull Request nach `dev`
- [x] `P1-11` Arbeitsweise festgelegt (`docs/ARBEITSWEISE.md`), GUT eingerichtet, erste Unit-Tests für `GameState`
- [x] `P1-12` Ein Prüfbefehl für Import, Unit-Tests und Rauchtest (`game/tools/check.sh`) und ein
  Bildschirmfoto-Werkzeug (`game/tools/screenshots.sh`), damit auch eine KI das Ergebnis ansehen kann
- [ ] `P1-10` Jeder baut zum Lernen eine Kleinigkeit ein, zum Beispiel einen Schneemann

Fertig, wenn: Alle drei haben das Spiel lokal gestartet, und ein Pull Request
von jedem ist in `dev` gelandet.

## Phase 2: Kernschleife in Ego-Sicht

Ziel: Die ersten zehn Minuten machen Spaß. Das ist die wichtigste Phase. Wenn
das Fällen von Hand sich nicht gut anfühlt, hilft später keine Fabrik.

- [x] `P2-01` Fällen fühlt sich gut an: Schlag-Animation je Werkzeug, Späne, Ton, Kamerawackeln (erste Fassung, Töne und Modelle sind Platzhalter aus dem Code)
- [x] `P2-02` Baum fällt mit echter Physik und zerlegt sich in Stämme
- [x] `P2-11` Welt echter: dichterer Wald (380 Tannen in vier Formen mit Schnee), Baumstümpfe, Felsen, Berge, Himmel
- [x] `P2-03` Stämme von Hand aufheben, tragen und ablegen (sichtbar in der Hand oder auf dem Schlitten)
- [x] `P2-04` Laden an der Zentrale als richtiges Menü statt Tasten E und F
- [x] `P2-05` Speichern und Laden des Spielstands (automatisch; am Boden liegende Stämme werden noch nicht gespeichert)
- [x] `P2-06` Hauptmenü, Pause, Einstellungen
  - Entwurf: Variante A "Menü über der lebenden Welt", gewählt von Alexandros am 16.12.2026.
    Alle Varianten zum Durchklicken: `docs/entwuerfe/hauptmenue/index.html`
  - Fertig, wenn: Das Spiel startet im Hauptmenü, die Kamera kreist um die Zentrale. Mit Spielstand
    gibt es Weiterspielen und Neues Spiel (mit Rückfrage), ohne Spielstand Spiel starten.
    Esc hält das Spiel an und zeigt Weiter, Einstellungen, Zum Hauptmenü, Beenden.
    Lautstärke, Mausempfindlichkeit, Vollbild und Schatten wirken sofort und bleiben nach einem
    Neustart erhalten. Unit-Tests für die Einstellungen und der Rauchtest sind grün.
  - Selbst spielen: Knöpfe mit der Maus und mit Pfeiltasten plus Enter bedienen, Regler ausprobieren,
    Vollbild umschalten, Neues Spiel mit Rückfrage, Esc im Laden schließt nur den Laden.
- [x] `P2-08` Alle Spielzahlen aus `game_state.gd` in eigene Daten-Dateien auslagern
  - Steht vor `P2-07`, damit die Balance gleich in den Daten-Dateien passiert und nicht doppelt.
  - Dabei bekommen Speichern und Tastenbelegung eigene Skripte. `game_state.gd` braucht fast jede
    Aufgabe, je kleiner die Datei, desto seltener kommen sich zwei Leute in die Quere.
- [x] `P2-07` Balance der ersten zehn Minuten: Preise, Baum-Lebenspunkte (Variante "Malocher", Spec: `docs/specs/balance-anfang.md`; Selberspielen steht noch aus)
  - Mit Balance-Test: Ein Unit-Test rechnet die ersten zehn Minuten nur mit Zahlen durch und prüft
    Ziele wie "die Axt ist nach vier bis sieben Minuten erreichbar". Die Zielwerte legt die Spec fest.
- [x] `P2-09` Texte über Übersetzungsdateien führen (alle Texte in `game/data/texte.csv`, Deutsch als einzige Sprache; Englisch ist eine weitere Spalte, siehe O4)
- [x] `P2-10` Wald aus vielen Bäumen performant darstellen (Ziel: 2.000 Bäume flüssig)
  - Gemessen am 16.12.2026 auf Intel Iris Plus, Fenster 1280x720, Blick von der Zentrale:
    380 Bäume 7 ms Grafikzeit pro Bild, 2.000 Bäume auf 340 m erst 13,4 ms, nach Begrenzen der
    Schatten auf 60 m rund 11,5 ms (ohne Schatten 4,5 ms). Das Ziel von 16,6 ms ist damit erreicht.
  - Nicht gemessen: Vollbild in höherer Auflösung und die Rechenzeit der Physik. Wird es dort eng,
    ist der nächste Schritt, ferne Bäume als MultiMesh zu zeichnen.
  - Seit `P4-11` stehen 2.000 Bäume. Größe und Anzahl stehen in `game/data/balance.gd`.

Fertig, wenn: Ein neuer Spieler versteht ohne Erklärung, was zu tun ist, kauft
innerhalb von zehn Minuten die Axt und will weiterspielen. Spielstand übersteht
einen Neustart.

## Phase 3: Transport und Verarbeitung

Ziel: Der zweite Engpass (Schleppen und niedrige Preise) wird gelöst.

- [x] `P3-08` Zielbild der Architektur in `docs/ARCHITEKTUR.md`, bevor das erste Gebäude entsteht
  (Entwurf liegt vor, geht bei O10 und O11 von den Empfehlungen aus, bis das Team entschieden hat):
  wie Gebäude, Waren und Arbeiter als Daten beschrieben werden, wie die Fabrik pro Zeitschritt
  rechnet, wie der Spielstand aufgebaut ist. Höchstens zwei Bildschirmseiten. Dazu O10 und O11 klären.
- [x] `P3-09` Stimmungs-Durchgang (gewählt: goldene Abendsonne, E19; alle drei stehen in `game/data/moods.gd`): zwei bis drei Licht-Stimmungen (Himmel, Nebel, Farben, Schatten)
  als Bildschirmfotos nebeneinander, dann eine wählen. Erste Stufe aus O17, kostet kein Geld.
- [x] `P3-01` Rodelschlitten zum Ziehen, mit sichtbarer Ladung (mit `P2-03` gebaut)
- [x] `P3-12` Goldene Tanne: selten und überall im Wald zufällig (3 Prozent der Bäume), 50 € Bonus beim Fällen und ein Zähler "2 von 9". Idee aus dem Team (Alexandros, 16.12.2026).
  Zahlen in `Balance.GOLD_TREE_*`.
- [ ] `P3-14` Töne ersetzen: Alle Töne sind im Code erzeugte Platzhalter. Alexandros nach dem Test am
  16.12.2026: nicht die besten, aber lustig, vorerst so lassen. Später durch echte Aufnahmen mit freier
  Lizenz ersetzen (hängt an O17).
- [x] `P3-15` Laden neu gestalten: schöner, mit Icons, und so, dass man merkt, dass man etwas kauft.
  Schlicht und textarm bleibt er trotzdem (Alexandros, 16.12.2026). Gewählt aus drei Entwürfen
  (`docs/entwuerfe/laden/index.html`, Original https://claude.ai/artifact/TkdMXJ2C8BTKU3QRtzxPcf): die Stufenleiter (E22). Fünf Reihen (Werkzeuge,
  Transport, Fahrzeuge, Sägewerk, Zentrale), je Stufe ein Kreis mit Icon. Gekauft ist grün mit Haken,
  die nächste Stufe hat einen goldenen Kaufknopf mit Preis, zu teuer zeigt den Preis rot, alles dahinter
  ist gesperrt mit Schloss. Stufen lassen sich nicht überspringen. Regeln in `game/scripts/shop_model.gd`,
  Anzeige in `game/scripts/shop.gd`, Icons in `game/assets/icons/`. Fertig, wenn:
  - [x] Unit-Tests für alle Regeln sind grün (`test_shop_model.gd`), der Rauchtest kauft im Laden
  - [x] Beim Kauf springt der Kreis und wird grün, oben steht "… gekauft", der Betrag fällt am Kontostand ab
  - [x] Bilder `laden` und `laden_kauf` aus dem Bildschirmfoto-Werkzeug angesehen
  - [ ] Selberspielen (Alexandros): Kaufen fühlt sich nach Kaufen an, Icons sind auf einen Blick klar
- [x] `P3-13` Sammelobjekte als festes Set (Idee aus dem Team, Alexandros 16.12.2026). Gewählt aus vier Fragen mit je drei
  Varianten (`docs/entwuerfe/sammelobjekte/index.html`), überall A (E49 bis E52). Spec: `docs/specs/sammelobjekte.md`.
  Geändert wurden auch `game_state.gd` und `main.gd`.
  - **Gebaut:** In zwölf Bäumen hängt Weihnachtsschmuck. Er funkelt von Weitem und klingelt von Nahem. Baum fällen, drüberlaufen,
    und das Stück hängt an der kleinen Tanne neben der Zentrale, ein Schild zählt mit. Sind alle zwölf da, geht dort die
    Lichterkette an, und es gibt die goldene Nagelfeile: ein Strich, und jeder Baum fällt.
  - [ ] Selberspielen (Alexandros): Checkliste am Ende der Spec
- [x] `P3-10` Mehr Belohnungsmomente beim Grind: Der Spieler soll öfter spüren, wofür er schuftet
  (Rückmeldung von Alexandros nach dem Spieltest von Phase 2). Gewählt aus drei Entwürfen
  (`docs/entwuerfe/belohnung/index.html`, Original https://claude.ai/artifact/SNSPHEVppjpEfdrTSbucRS): A und B zusammen (E23). Spec mit Zahlen, Regeln und
  allem, was ohne Rückfrage entschieden wurde: `docs/specs/belohnung.md`.
  - **Gebaut, A Nächstes Ziel:** Unter der Anzeige oben links steht die günstigste nächste Stufe aus dem
    Laden mit Icon, Balken und "45 / 60 €". Reicht das Geld, wird sie gold, pulsiert dreimal und klingelt.
    Regeln in `game/scripts/goal_model.gd`, Anzeige in `game/scripts/goal_view.gd`.
  - **Gebaut, B Zahltag:** Beim Verkauf tickt der Erlös in bis zu 12 Schritten aufs Konto, je Schritt steigt
    ein "+5 €" auf und der Ton wird höher, am Ende steht die Summe groß da. Regeln in
    `game/scripts/payout.gd`, Anzeige in `game/scripts/payout_view.gd`, Zahlen in `Balance.PAYOUT_*`.
  - **Bewusst ausgelassen:** C Prämien für Zwischenziele beim Fällen (greift O14 vor und bringt zusätzliches
    Geld ins Spiel), Ziele außerhalb des Ladens (O12, O14), fliegende Münzen in der Welt, echte Töne (P3-14).
  - **Weggefallen:** der kleine Text "+15 €" oben beim Verkauf, die Summe am Ende ersetzt ihn.
  - Geändert: `game_state.gd` (neues Signal `payout`, der Verkauf meldet Erlös und Stückzahl; am Geld und
    am Spielstand ändert sich nichts), `hud.gd`, `sfx.gd` (Töne `coin` und `goal`, Platzhalter aus dem Code).
  - **Zurücknehmen:** Der Commit und der Befehl stehen in `docs/AENDERUNGEN.md`. Einzeln abschalten geht auch,
    siehe "Zurücknehmen" in der Spec.
  - Fertig, wenn:
    - [x] Unit-Tests für alle Regeln sind grün (`test_goal_model.gd`, `test_payout.gd`), der Rauchtest prüft beides
    - [x] Bilder `ziel`, `ziel_kaufbar`, `zahltag_summe` und `zahltag` aus dem Bildschirmfoto-Werkzeug angesehen
    - [ ] Selberspielen (Alexandros): Man sieht, worauf man spart, "kaufbar" fällt auf, ohne zu nerven,
      und eine große Fuhre fühlt sich nach mehr an als drei Stämme
- [x] `P3-16` Schlitten abstellen: Der Rodelschlitten lief dem Spieler nach dem Kauf dauerhaft hinterher.
  Vermutlich war das der "Schubkarren", der im Video-Feedback vom 16.12.2026 "an ihm klebt". Ohne Rückfrage
  gebaut, während Alexandros nicht da war. Spec mit allem, was dabei entschieden wurde: `docs/specs/schlitten.md`.
  - **Gebaut:** **R** stellt den Schlitten samt Ladung ab, der Spieler trägt dann mit bloßen Händen. Wer wieder
    danebensteht, nimmt ihn mit **R** zurück, was er in den Händen trägt, kommt dabei drauf. Unten steht jeweils
    der Hinweis, oben links "Schlitten (abgestellt): 6 / 10". Der Ort bleibt im Spielstand.
  - **Bewusst ausgelassen:** Stämme vom Boden direkt auf den abgestellten Schlitten laden, Schlitten an den
    Rückewagen hängen, ein Symbol, das zum vergessenen Schlitten führt, frei belegbare Tasten.
  - Geändert: `game_state.gd` (Zustand und Regeln des abgestellten Schlittens, Spielstand bleibt Version 1),
    `carry_view.gd`, `hud.gd`, `player.gd`, `input_setup.gd` (neue Taste R).
  - **Zurücknehmen:** Der Commit und der Befehl stehen in `docs/AENDERUNGEN.md`.
  - Fertig, wenn:
    - [x] Unit-Tests für alle Regeln sind grün (`test_sled.gd`), der Rauchtest stellt ab und nimmt wieder
    - [x] Bild `schlitten_abgestellt` aus dem Bildschirmfoto-Werkzeug angesehen
    - [ ] Selberspielen (Alexandros): War der Schlitten das, was "klebte"? Findet man die Taste ohne Erklärung,
      und stört der Hinweis unten nicht?
- [x] `P3-02` Erstes fahrbares Fahrzeug: Rückewagen mit Kran (E20). Kaufen im Laden, mit E einsteigen,
  fahren, Stämme von Hand aufladen, im Ring verkaufen. Spec in `docs/specs/fahrzeug.md`.
  Geändert: `game_state.gd` (Fahrzeug-Zustand, Spielstand bleibt Version 1). Noch offen und als
  `P3-11` notiert: Motor-Ton, Schnee hinter den Rädern, Kran bewegen. Selberspielen steht aus.
- [x] `P3-11` Rückewagen-Feinschliff: Motor-Ton und Schnee hinter den Rädern sind drin (im Code erzeugter
  Ton, wie die übrigen Töne ein Platzhalter). Der Kran lädt jetzt selbst auf. Ohne Rückfrage gebaut, während
  Alexandros nicht da war. Spec mit allem, was dabei entschieden wurde: `docs/specs/kran.md`.
  - **Gebaut:** Steht der Rückewagen, holt sich der Kran jeden Stamm, der im Umkreis von 7 m am Boden liegt,
    einen alle halbe Sekunde. Der Ausleger schwenkt hin, der Stamm schwebt im Bogen auf die Ladefläche. Das
    geht auch, wenn der Spieler ausgestiegen ist und daneben fällt. Beim Fahren ruht der Kran.
  - **Bewusst ausgelassen:** Kran selbst steuern, Seil oder Greifer bis zum Boden, Abladen mit dem Kran,
    ein Schalter für den Kran, ein eigener Kran-Ton.
  - Geändert: `game_state.gd` (zwei kleine Regeln, Spielstand unverändert), `vehicle.gd`, `balance.gd`
    (drei Zahlen für den Kran in `VEHICLE`).
  - **Zurücknehmen:** Der Commit und der Befehl stehen in `docs/AENDERUNGEN.md`.
  - Fertig, wenn:
    - [x] Unit-Tests für die Regeln sind grün (`test_vehicle.gd`), der Rauchtest lädt mit dem Kran
    - [x] Bild `kran` aus dem Bildschirmfoto-Werkzeug angesehen
    - [ ] Selberspielen (Alexandros): Fühlen sich 7 m und eine halbe Sekunde je Stamm nach Hilfe an und
      nicht nach Zauberei? Nervt der Ton bei einer vollen Ladung?
- [x] `P3-03` Bausystem: Gebäude auf dem Kahlschlag frei platzieren, mit grünem oder rotem Umriss (E21).
  Spec für P3-03 bis P3-05 in `docs/specs/saegewerk.md`. Geändert: `game_state.gd`. Noch nicht drin:
  abreißen, versetzen, mehrere Gebäude derselben Art.
- [x] `P3-04` Sägewerk: Langholz rein, Bretter raus, sichtbar und mit Wartezeit (rote Sägehütte, E21)
- [x] `P3-05` Zweites Produkt Bretter mit eigenem Preis (3 € je Brett, 4 Bretter je Stamm)
- [ ] `P3-06` Fähigkeitenbaum als sichtbarer Baum statt Liste. Wartet auf O14 (wie der Spieler geführt
  wird), das entscheidet das Team zu dritt.
- [x] `P3-07` Upgrades für Zentrale und Sägewerk: Die Zentrale zahlt in vier Stufen bis doppelt so viel
  (Fahnenmast mit Wimpeln zeigt die Stufe), das Sägewerk sägt in drei Stufen schneller (Schornsteine).
  Zahlen in `Balance.HUT_LEVELS` und `Balance.BUILDINGS`. Geändert: `game_state.gd`.

`P3-02` und `P3-03` sind zu groß für eine Sitzung. Sie werden beim Start in je drei bis fünf
Aufgaben mit eigener Spec geteilt.

Fertig, wenn: Der Spieler baut ein Sägewerk, fährt Holz mit einem Fahrzeug an
und verdient spürbar mehr als mit Langholz.

## Phase 4: Automation

Ziel: Die Fabrik beginnt, dem Spieler Arbeit abzunehmen.

- [x] `P4-09` Waldplan als Daten. Vorarbeit ohne sichtbare Änderung, legt keine Richtung fest. Ohne Rückfrage
  gebaut, während Alexandros nicht da war (17.12.2026).
  - **Gebaut:** Wo welcher Baum steht, wie groß er ist und ob er golden ist, rechnet
    `game/scripts/sim/forest_plan.gd` allein aus dem Startwert der Welt aus. `main.gd` pflanzt nur noch
    danach. Dazu `ForestPlan.nearest`: die Bäume, die einem Punkt am nächsten stehen.
  - **Wozu:** Die Testspielstände aus `P4-08` brauchen einen Kahlschlag um die Zentrale, und Arbeiter
    (`P4-01`) müssen wissen, wo Bäume stehen, ohne die Szene zu fragen (siehe `docs/ARCHITEKTUR.md`).
  - **Bewusst ausgelassen:** Welche Bäume noch stehen, als eigene Liste in `GameState` (kommt mit dem,
    der es braucht). Bäume als MultiMesh. Ein Umzug von `main.gd`.
  - Geändert: `main.gd` (nur `_plant_forest`). Der Wald ist Baum für Baum derselbe wie vorher, geprüft für
    vier Startwerte. Ein Unit-Test hält drei Bäume des alten Walds fest, damit das so bleibt.
  - **Zurücknehmen:** Der Commit und der Befehl stehen in `docs/AENDERUNGEN.md`.
  - Fertig, wenn:
    - [x] Unit-Tests sind grün (`test_forest_plan.gd`), der Rauchtest pflanzt und fällt wie bisher
    - [x] Der Wald alter Spielstände steht unverändert (Vergleich alt gegen neu, vier Startwerte, alle
      380 Bäume samt Stümpfen)
- [x] `P4-08` Abkürzungen zum Testen: Geld geben, Zeit vorspulen, fertige Spielstände für Stunde
  eins und zwei. Sonst beginnt jeder Test bei der Nagelfeile. Nur in Entwickler-Builds. Ohne Rückfrage
  gebaut, während Alexandros nicht da war. Spec mit allem, was dabei entschieden wurde:
  `docs/specs/testabkuerzungen.md`.
  - **Gebaut:** **F1** schaltet den Testmodus ein, oben rechts stehen dann die Tasten: **1** gibt 1.000 €,
    **2** spult vierfach vor, **3** und **4** laden die Spielstände "Stunde eins" und "Stunde zwei".
    Ohne F1 tut keine dieser Tasten etwas. Ab der ersten Abkürzung speichert das Spiel in
    `savegame_test.json`, der echte Spielstand bleibt, wie er war.
  - **Für Spieler aus:** Ein Export ohne Debug enthält den Testmodus nicht. Dazu gibt es den Schalter
    `ENABLED` in `game/scripts/dev_tools.gd`.
  - **Bewusst ausgelassen:** Testspielstand nach dem Beenden weiterspielen, eigene Vorlagen, Zeitsprung
    um einen festen Betrag, weitere Abkürzungen, ein Menü zum Anklicken.
  - Geändert: `main.gd` (fünf Zeilen, hängt die Anzeige nur in Entwickler-Builds ein). `game_state.gd`,
    `main.tscn` und `project.godot` sind unberührt. Regeln in `game/scripts/dev_tools.gd`, Tasten und
    Anzeige in `game/scripts/dev_overlay.gd`.
  - **Zurücknehmen:** Der Commit und der Befehl stehen in `docs/AENDERUNGEN.md`.
  - Fertig, wenn:
    - [x] Unit-Tests für alle Regeln sind grün (`test_dev_tools.gd`), der Rauchtest prüft Tasten und Spielstand
    - [x] Bild `testmodus` aus dem Bildschirmfoto-Werkzeug angesehen
    - [ ] Selberspielen (Alexandros): Passen die beiden Spielstände zu dem, was du nach einer und zwei
      Stunden erwartest? Ist der eigene Spielstand nach dem Neustart unverändert da?
- [x] `P4-10` Unlesbaren Spielstand aufheben statt überschreiben. Vorarbeit ohne sichtbare Änderung. Ohne
  Rückfrage gebaut, während Alexandros nicht da war (17.12.2026).
  - **Wozu:** Kann das Spiel einen Spielstand nicht lesen (Datei kaputt oder aus einer anderen Fassung),
    startet es neu und hat ihn bisher beim ersten Speichern überschrieben, also spätestens nach
    20 Sekunden. Phase 4 ändert den Aufbau des Spielstands (Arbeiter, Fahrzeuge, siehe
    `docs/ARCHITEKTUR.md`). Wer danach eine ältere Fassung startet oder einen Commit zurücknimmt, hätte
    so seinen Fortschritt verloren.
  - **Gebaut:** Vor dem Überschreiben bleibt so eine Datei als Kopie daneben liegen:
    `savegame_unlesbar_1.json`, bei der nächsten die nächste Nummer. Derselbe Inhalt wird nur einmal
    aufgehoben, höchstens 20 Kopien. Lesbare Spielstände werden wie bisher einfach überschrieben.
  - **Bewusst ausgelassen:** Ein Hinweis im Spiel ("Dein Spielstand konnte nicht gelesen werden"), der
    braucht Text und einen Platz im Hauptmenü. Alte Spielstände umrechnen (`P7-06`). Der Umbau des
    Spielstands auf Bereiche (Version 2), der kommt mit dem, was ihn braucht. Regelmäßige Sicherungen
    lesbarer Spielstände.
  - Geändert: `game_state.gd` (neun Zeilen in `save_game` und `load_game`, Spielstand bleibt Version 1),
    `save_file.gd` (neue Funktion `keep_copy`). Der Rauchtest ist nicht erweitert, weil in der Welt
    nichts dazukommt.
  - **Zurücknehmen:** Der Commit und der Befehl stehen in `docs/AENDERUNGEN.md`.
  - Fertig, wenn:
    - [x] Unit-Tests sind grün (`test_save_keep.gd`): kaputte Datei, andere Fassung, lesbarer Stand,
      erste Datei, nächste Nummer, gleicher Inhalt, alle Nummern vergeben
- Für `P4-01` bis `P4-05` liegen Entwürfe mit je drei Varianten zum Durchklicken bereit:
  `docs/entwuerfe/phase4-automation/index.html` (Original https://claude.ai/artifact/7vmWiJfuCxAWNzH9kLFjD2).
  Gewählt am 21.12.2026 (Alexandros): Arbeiter B und Forst-Elf (E24, E25), Holz-LKW A (E26), Lager B (E27),
  Übersicht A und C zusammen (E28). Wie Elfen ins Spiel kommen, hängt weiter an O12.
- [x] `P4-01` Elfen als Arbeiter mit Aufgaben (fällen, tragen), mit Wegfindung um Hindernisse. Revier mit
  Fahne (E24), Forst-Elf (E25). O12 ist weiter offen, Marco und Emre fehlen noch. Spec mit Zahlen, Regeln und
  allem, was ohne Rückfrage entschieden wurde: `docs/specs/elfen.md`.
  - **Gebaut:** Jede Hütte hat eine Fahne, im Kreis darum (20 m) fällen ihre Elfen, sammeln die Stämme auf und
    bringen sie ins Polter, ohne Polter zur Zentrale. **E** an der Fahne oder an der vollen Hütte versetzt sie.
    Auf der Tafel steht, wie viele Bäume noch da sind.
  - **Übersicht neu angesehen:** Neue Meldungen für ein leeres Revier und für ein volles Polter, vor dem Elfen
    warten. Holt der LKW dort ab, ist ein volles Polter nur noch gelb. Fehlendes Holz bleibt still.
  - **Für `P4-06`:** Der Wald wächst nicht nach. Im Probelauf fällten zwölf Elfen rund zwölf Bäume je Minute,
    dann waren die 380 Bäume nach gut einer halben Stunde weg. Gelöst mit `P4-11`.
  - Geändert: `game_state.gd` (Fahne, Abgabe der Elfen, Spielstand), dazu `truck_route.gd` (Raster für Elfen
    mitbenutzbar). `main.gd`, `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_elf_sim.gd`, `test_territory.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P4-02` Elfen-Hütte, Einstellen und Lohn, nach Alexandros' Vorgabe (E29). O12 ist weiter offen, Marco und
  Emre fehlen noch. Spec mit Zahlen, Regeln und allem, was ohne Rückfrage entschieden wurde:
  `docs/specs/elfenhuette.md`.
  - **Gebaut:** Bis zu drei Hütten aus dem Laden (je 1.000 €) mit vier Plätzen. **E** an der Hütte stellt einen
    Elf ein (300 €). Jede Minute gehen 10 € Lohn je Elf ab. Fehlt das Geld, machen alle Pause, keiner kündigt.
    Eingestellte Elfen stehen vor der Hütte, in der Pause sitzen sie auf dem Baumstamm.
  - **Laden umgebaut:** "Transport" und "Fahrzeuge" sind jetzt eine Reihe, dafür hat die Hütte Platz.
  - Geändert: `game_state.gd` (Einstellen, Lohn, Spielstand), `main.gd` (stellt die Hütte auf, Takt für den Lohn).
    `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_crew.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P4-03` Holz-LKW fährt feste Routen zwischen Sammelplatz und Sägewerk. Ein Ladeplatz (E26). Spec mit
  Zahlen, Regeln und allem, was ohne Rückfrage entschieden wurde: `docs/specs/holz-lkw.md`.
  - **Gebaut:** Im Laden hinter dem Rückewagen (3.500 €). Der Kauf stellt das Schild auf, der LKW fährt von
    selbst Ladeplatz, Sägewerk, Zentrale: 60 Stämme je Fuhre, 240 Bretter, 720 €. Er lädt aus dem Polter bis
    18 m und vom Boden bis 8 m um den Ladeplatz. **E** am Schild versetzt den Ladeplatz.
  - **Für `P4-01`, `P4-05`:** Elfen brauchen nur Holz ins Polter oder an den Ladeplatz zu legen.
    `GameState.truck["idle"]` zählt, wie lange der LKW ohne Arbeit an einem Halt steht. Felsen stehen jetzt in
    der Gruppe "rock", `TruckRoute.plan` findet Wege um Hindernisse.
  - Der Laden brauchte keine siebte Reihe. Für die Hütten (`P4-02`) steht der Umbau weiter aus.
  - Geändert: `game_state.gd` (Zustand, Kauf, Verkauf, Spielstand), `main.gd` (stellt LKW und Schild auf).
    `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_truck.gd`, `test_truck_route.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P4-04` Lager als Puffer: Polter mit festen Plätzen (E27). Spec mit Zahlen, Regeln und allem, was ohne
  Rückfrage entschieden wurde: `docs/specs/lager.md`.
  - **Gebaut:** Im Laden wählbar (600 €), frei platzierbar, 120 Plätze, Ausbau auf 240 und 480. **E** legt
    Stämme ab oder holt sie, auch vom und auf den Rückewagen. Ein Schild zeigt den Füllstand. Ist es voll,
    bleibt der Rest beim Spieler.
  - **Für `P4-01`, `P4-03`, `P4-05`:** `GameState.deliver_logs` und `take_logs` geben zurück, wie viel bewegt
    wurde, `FactorySim.is_full` meldet den Stau. Neue Gebäude erben von `scripts/building.gd`.
  - **Achtung, der Laden ist voll:** Mehr als sechs Reihen passen nicht in 720 Pixel Höhe. Wer eine siebte
    braucht (zum Beispiel die Hütten aus `P4-02`), muss den Laden umbauen.
  - Geändert: `game_state.gd` (neue Funktion `take_logs`, Laden der Gebäude), `main.gd` (eine Zeile).
    `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_storage.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P4-05` Übersicht über die Produktion: was stockt wo. Lampen und Meldung mit Wegweiser (E28). Spec mit
  Zahlen, Regeln und allem, was ohne Rückfrage entschieden wurde: `docs/specs/uebersicht.md`.
  - **Gebaut:** Signalsäule (Grün läuft, Gelb wartet, Rot steht) auf Sägewerk, Polter und Holz-LKW. Steht eine
    Maschine und braucht den Spieler, kommen nach 3 s links eine kurze Meldung und ein Pfeil mit Entfernung.
  - **Für `P4-01`, `P4-02`:** Neue Gebäude bekommen die Säule mit `_add_lamp` aus `building.gd`, neue Gründe
    gehören in `FlowStatus.problem`. Mit den Elfen neu angesehen, siehe `P4-01`.
  - Geändert: `hud.gd`, `building.gd`, `truck.gd`. `game_state.gd`, `main.gd`, `main.tscn` und `project.godot`
    sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_flow_status.gd`, `test_waypoint.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P4-11` Großer Wald: 2.000 statt 380 Bäume (E30). Spec mit Zahlen, Messungen und allem, was ohne Rückfrage
  entschieden wurde: `docs/specs/grosser-wald.md`.
  - **Gebaut:** Der alte Wald steht unverändert in der Mitte, 1.620 Bäume kommen dichter außen herum dazu. Die Welt ist
    280 m breit. Bestehende Spielstände laden weiter, gefällte Bäume bleiben gefällt.
  - **Für `P4-06`:** Im äußeren Wald sind die Wege zum Polter lang, und es lässt sich nicht versetzen. Reviere sind nach
    einigen Minuten leer, dann muss der Spieler die Fahne nachsetzen.
  - Geändert: `main.tscn` (nur die Größe des Bodens). `game_state.gd`, `main.gd` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_forest_plan.gd`, `test_scenery.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P4-06` Erste Kette läuft ohne Zutun des Spielers. Spec mit Messungen und allem, was ohne Rückfrage entschieden
  wurde: `docs/specs/erste-kette.md`.
  - **Gebaut:** Ein Kettentest schaut im Prüfbefehl fünf Spielminuten lang nur zu. Dabei fiel auf: Stand der Spieler auf
    der Strecke, blieb der Holz-LKW für immer stehen. Jetzt fährt er nach drei Sekunden um ihn herum.
  - **Grenze:** Vier Elfen fällen in fünf Minuten rund 20 Bäume. Ist das Revier leer, muss der Spieler die Fahne nachsetzen.
  - **Danach behoben:** Mit 0 € und der Fahne bei den Eichen blieb die Kette in der Lohn-Pause hängen. Jetzt läuft die
    Lohnuhr erst, wenn das abgelieferte Holz den ersten Lohn deckt. Dafür geändert: `game_state.gd`.
  - Ein versetzbares Polter ist dafür nicht nötig, weite Wege machen die Kette nur langsamer.
  - Geändert: `truck.gd`, `truck_sim.gd`, `flow_status.gd`, `check.sh`. `main.gd`, `main.tscn` und
    `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Der Spieler kann fünf Minuten zuschauen, und das Geld steigt trotz Lohn (`chain_test.gd`)
    - [x] Unit-Tests und Rauchtest sind grün, Umfahren im Spielfenster angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [ ] `P4-07` Steam-Seite vorbereiten: Name, Kurzbeschreibung, erste Bilder (offene Punkte O5, O8)

Fertig, wenn: Der Spieler kann fünf Minuten zuschauen, und das Geld steigt,
weil Elfen fällen, der LKW fährt und das Sägewerk sägt.

## Phase 5: Fabrik, Story und Welt

- [x] `P5-01` Schreinerei und Fertighaus-Werk mit eigenen Produkten (E37 bis E40). Spec: `docs/specs/schreinerei.md`.
  Entwürfe: `docs/entwuerfe/schreinerei/`.
  - **Gewählt:** Schreinerei C (das Holz entscheidet), Hausbau A (wächst auf dem Hof), fertiges Haus C (du entscheidest),
    Aussehen A (rot wie das Sägewerk).
  - **Gebaut:** Aus acht Brettern einer Art wird ein Möbelstück, aus 60 Brettern und vier Möbeln ein Haus auf dem Hof. Ein
    Tieflader holt es ab, oder der Spieler behält es mit **E** und stellt es als Unterkunft für vier Elfen auf.
  - **Gemessen:** Ein LKW reicht für die ganze Kette, bis etwa 15 Elfen bleibt nichts liegen. Tabelle in der Spec.
  - **Für `P5-03`:** Was der LKW wo ablädt, steht in `TruckSim._handover`, was ein Gebäude annimmt, in `FactorySim`. Möbel sind
    neben Stämmen und Brettern die dritte Ware (`scripts/sim/cargo.gd`).
  - Geändert: `game_state.gd`, `main.gd`. `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests, Rauchtest und Kettentest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P5-02` Harvester und Skidder (E33 bis E36). Spec: `docs/specs/maschinen.md`. Entwürfe: `docs/entwuerfe/maschinen/`.
  - **Gebaut:** Der Harvester fällt mit einem Klick und legt die Stämme als Bündel ab, der Skidder zieht ein ganzes Bündel
    ins Polter. Ein Elf aus einer Hütte kann den Harvester im Revier seiner Fahne fahren.
  - **Vorläufig (E34):** die Rolle des Skidders neben dem Rückewagen, Alexandros denkt noch darüber nach. Sie hängt nur an
    `SKIDDER` in `balance.gd`.
  - **Für neue Fahrzeuge:** Was der Spieler selbst fährt, erbt von `Drivable`. LKW und Elfen weichen allem in der Gruppe
    "drivable" aus, "vehicle" ist nur der Rückewagen.
  - Stämme am Boden stehen jetzt im Spielstand.
  - Geändert: `game_state.gd`, `main.gd`. `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_machines.gd`, `test_harvester_sim.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P5-03` Förderstrecken zwischen Gebäuden (E41 bis E45). Spec: `docs/specs/foerderstrecken.md`.
  Entwürfe: `docs/entwuerfe/foerderstrecken/`.
  - **Gewählt:** Verbinden B (die ganze Kette), Bauen A (zwei Klicks), LKW A (macht, was übrig ist), Aussehen C (Seilbahn),
    Säge B (neue Stufe 4).
  - **Gebaut:** Eine Seilbahn bringt Stämme vom Polter ins Sägewerk, Bretter zur Schreinerei und Möbel samt Brettern ins
    Fertighaus-Werk. Jede kostet 50 € je Meter, sucht sich ihren Weg selbst und lässt sich für das ganze Geld wieder abreißen.
  - **Gemessen:** Ab etwa 15 Elfen lohnt sich die erste, mit der neuen Säge bringt sie ab 24 Elfen rund die Hälfte mehr. Die dritte
    lohnt sich erst mit sehr viel Holz. Tabelle in der Spec.
  - **Für neue Gebäude:** Was wohin fährt, steht in `RopewaySim` (`NEXT`, `TAKEN_FROM`, `feeds`), wo eine Seilbahn anlegen darf, in
    `RopewayRoute.DOCKS`. Der LKW fragt `RopewaySim.feeds`, bevor er etwas bringt.
  - Geändert: `game_state.gd`, `main.gd`. `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests, Rauchtest und Kettentest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P5-04` Ziele: Beförderungen vom Praktikum bis zum Vorstand (E47). Spec: `docs/specs/befoerderungen.md`.
  Entwürfe: `docs/entwuerfe/story/`. Die Story, die hier dabei sein sollte, ist jetzt `P5-09` (E48).
  - **Gewählt:** Ziele A (Beförderungen), ohne Geschichte, ohne Ende, nichts wird gesperrt.
  - **Gebaut:** Oben links stehen die Stelle und ihre Aufgaben mit Kreis oder Haken. Sind alle geschafft, kommt eine Tafel mit
    Fanfare, ab der vierten Stelle mit 250 bis 2.000 € Prämie. Alte Spielstände bekommen beim Laden die passende Stelle.
  - **Für neue Ziele:** Stellen und Aufgaben stehen in `Balance.CAREER`, was gezählt werden kann, in `Career.have`.
  - Geändert: `game_state.gd`. `main.gd`, `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_career.gd`, `test_career_view.gd`), Rauchtest und Kettentest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P5-05` Baumarten: Tanne, Birke, Kiefer und Eiche in weichen Gegenden (E31). Spec: `docs/specs/baumarten.md`.
  Entwürfe: `docs/entwuerfe/baumarten/index.html`, gewählt ist eine Mischung aus A und B.
  - **Gebaut:** Kein Baum steht woanders, jeder hat jetzt eine Art mit eigener Härte, Zahl der Stämme und eigenen Preisen.
    Das Holz behält seine Art durch die ganze Kette. Neben jeder Anzahl (`carrying`, `input` ...) steht in `..._kinds`,
    was davon keine Tanne ist, gerechnet wird damit nur in `scripts/sim/wood.gd`.
  - **Für neue Gebäude:** Holz nie direkt hoch- oder runterzählen, sondern mit `Wood.add`, `remove` und `move`, sonst wird
    es zu Tanne.
  - Geändert: `game_state.gd`, `main.gd`. `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_forest_kinds.gd`, `test_wood.gd`, `test_wood_chain.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [ ] `P5-06` Weihnachts-Optik für Upgrades: Lichterketten, Zuckerstangen, Geschenke
- [x] `P5-07` Aufträge an der Zentrale: Immer eine Holzart ist gerade mehr wert (E31). Spec: `docs/specs/auftraege.md`.
  - **Gebaut:** Ab der Handsäge hängt immer ein Auftrag da, auf einer Tafel an der Zentrale und als Zeile in der Anzeige.
    Verkauftes Holz zählt von selbst, auch vom LKW und von den Elfen, auch als Bretter. Am Ende kommt ein Bonus.
  - **Zu prüfen:** Mit dem Bonus geht der Anfang ab der Handsäge schneller als in `balance-anfang.md` gerechnet.
  - Geändert: `game_state.gd`. `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_orders.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [x] `P5-08` Ausbauen kostet auch Holz einer bestimmten Art (E31). Spec: `docs/specs/ausbau-holz.md`.
  - **Gebaut:** Sägewerk, Polter und Zentrale (ab Stufe 3) kosten je Stufe auch 20 bis 30 Stämme einer Art, zu sehen im
    Laden und beim nächsten Ziel. Gezählt werden Polter, Rückewagen, abgestellter Schlitten und Hand.
  - **Für neue Ausbaustufen:** `"wood"` und `"wood_count"` in `balance.gd`, mehr braucht es nicht. Der LKW lässt das Holz
    dann von selbst im Polter liegen (`GameState.wanted_wood`).
  - Geändert: `game_state.gd`. `main.tscn` und `project.godot` sind unberührt.
  - Fertig, wenn:
    - [x] Unit-Tests (`test_upgrade_wood.gd`) und Rauchtest sind grün, Bilder angesehen
    - [ ] Selberspielen (Alexandros): Checkliste in der Spec
- [ ] `P5-09` Story und Ende (offene Punkte O1 und O13). Kommt sehr weit hinten (E48). Entwürfe für Geschichte, Erzählen, Ende und
  danach liegen in `docs/entwuerfe/story/`, gewählt ist davon nichts. O1 ist eine Entscheidung zu dritt.

Fertig, wenn: Das Spiel hat einen Anfang, ein Ziel und ein Ende und trägt zwei
bis vier Stunden.

## Phase 6: Feinschliff

- [ ] `P6-01` Asset-Packs mit freier Lizenz statt Code-Formen, einheitlicher Stil
  Entwurf mit eigenen Blender-Modellen und neuem Licht: `docs/entwuerfe/stilbilder/`. Alexandros findet ihn
  "echt cool", umgesetzt wird er erst in diesem Schritt (22.12.2026). Marco und Emre fehlen noch (O17).
  Von der sparsamen Fassung ausgehen, die volle ruckelt auf Rechnern ohne eigene Grafikkarte.
  - Vorher entscheiden, ob das Repo Git LFS braucht. Es muss stehen, bevor die erste große Datei
    committet wird.
- [ ] `P6-02` Musik und Ton
- [ ] `P6-03` Tutorial in den ersten Minuten
- [ ] `P6-04` Balance über die ganze Spielzeit
- [ ] `P6-05` Performance auf schwächeren Rechnern. **Ziel: mindestens 30 Bilder pro Sekunde auf dem Laptop von Alexandros**
  (30.12.2026). Mehr muss es dort nicht sein, laut ihm ist nur sein Rechner so schwach. Gemessen darauf (Intel Iris Plus), Zentrale in
  1280 × 720: heutige Optik 66 Bilder pro Sekunde, neues Design in der sparsamen Fassung 33 (`docs/entwuerfe/stilbilder/`).
  Das reicht knapp, in Full HD ist die sparsame Fassung noch nicht gemessen. Was `P6-07` an Tieren, Figuren und Wetter dazubringt, muss woanders eingespart werden, also nach jedem
  Schritt nachmessen.
- [ ] `P6-06` Erfolge
- [ ] `P6-07` Die Welt wird deutlich lebhafter (Alexandros, 30.12.2026). Was das heißt, ist offen. Erst Varianten zeigen.
- [ ] `P6-08` Easter Eggs und Geheimnisse zum Entdecken, im Geist von GTA und Red Dead Redemption (Alexandros, 30.12.2026).
  Nur die Idee übernehmen, keine Figuren, Namen oder Orte. Erst Varianten zeigen. Die Sammelobjekte aus `P3-13` sind schon da.

Fertig, wenn: Fünf fremde Testspieler spielen ohne Hilfe bis zum Ende.

## Phase 7: Steam

- [ ] `P7-01` Steamworks-Konto und Gebühr (offener Punkt O8)
- [ ] `P7-02` Steam-Seite mit Trailer online, Wunschlisten sammeln
- [ ] `P7-06` Alte Spielstände beim Laden umrechnen statt verwerfen. Muss vor der ersten
  öffentlichen Fassung fertig sein, sonst verlieren Spieler bei jedem Update ihren Fortschritt.
- [ ] `P7-03` Demo
- [ ] `P7-04` Steam-Funktionen: Erfolge, Cloud-Speicherstände
- [ ] `P7-07` Automatischer Build für Steam. Dafür muss `export_presets.cfg` ins Repo und aus
  `game/.gitignore` heraus. Zugangsdaten stehen seit Godot 4.1 nicht mehr in dieser Datei.
  Der Build muss ohne Debug exportieren (`--export-release`), sonst ist der Testmodus aus `P4-08` drin.
- [ ] `P7-05` Release oder Early Access

## Was bewusst nicht geplant ist

- Mehrspieler
- Mobile-Version
- Prestige- und Idle-Mechaniken aus dem 2D-Clicker (können später zurückkommen)
