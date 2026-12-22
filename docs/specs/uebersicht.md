# Spec: Übersicht, was wo stockt

Aufgabe im Plan: `P4-05` · Stand: gebaut, Selberspielen steht aus · 21.12.2026

## Wozu

Sobald Sägewerk, Polter und LKW ohne den Spieler arbeiten, muss er merken, wenn etwas steht, ohne überall
nachzusehen. Aus der Nähe reicht ein Blick, aus der Ferne kommt eine kurze Meldung.

## Entschieden (Alexandros, 21.12.2026, E28)

**Lampen an den Gebäuden (A) und eine Meldung mit Pfeil (C)**, aus drei Entwürfen
(`docs/entwuerfe/phase4-automation/`). Grün läuft, gelb wartet, rot steht. Läuft alles, bleibt der Bildschirm frei.

## So funktioniert es

1. Sägewerk, Polter und Holz-LKW tragen eine Signalsäule, wie echte Maschinen: oben Rot, in der Mitte Gelb,
   unten Grün. Es leuchtet immer genau ein Feld. So erkennt man den Zustand auch an der Stelle, nicht nur an
   der Farbe. Rot blinkt langsam.
2. Steht eine Maschine und kommt ohne den Spieler nicht wieder in Gang, erscheint nach drei Sekunden links
   unter dem nächsten Ziel eine Meldung: was steht und warum, zusammen höchstens zwei kurze Zeilen. Dazu ein Ton.
3. Ein Pfeil mit Entfernung zeigt hin. Liegt der Ort außerhalb des Bildes, steht der Pfeil am Rand und zeigt
   in die Richtung. Aus der Nähe verschwindet er.
4. Ist das Problem behoben, verschwinden Meldung und Pfeil sofort.

## Was welche Lampe heißt

| | Grün | Gelb | Rot |
|---|------|------|-----|
| **Sägewerk** | sägt | keine Stämme, oder Bretter voll und der LKW holt sie | Bretter voll, und es gibt keinen LKW |
| **Polter** | Holz liegt bereit | leer, oder voll und der LKW holt dort ab | voll, und kein LKW holt dort ab |
| **Elfenhütte** (`P4-02`, `P4-01`) | Elfen arbeiten | noch leer, oder alle warten am vollen Polter | Pause, das Geld für den Lohn fehlt, oder das Revier ist leer |
| **Holz-LKW** | fährt, lädt, verkauft | kein Holz am Ladeplatz, das Sägewerk ist voll, oder jemand steht im Weg | steht ohne Holz da, während das Polter außer Reichweite steht, oder kommt nicht am Spieler vorbei (`P4-06`) |

| Meldung | Grund | Was hilft |
|---------|-------|-----------|
| Das Sägewerk steht | Bretter voll | Bretter mitnehmen |
| Der Holz-LKW steht | Polter zu weit weg | Ladeplatz versetzen |
| Der Holz-LKW steht (`P4-06`) | Du stehst im Weg | Zur Seite gehen |
| Das Polter ist voll (`P4-01`) | Die Elfen warten davor | Holz holen, LKW hinstellen oder ausbauen |
| Das Revier ist leer (`P4-01`) | Kein Baum mehr um die Fahne | Fahne versetzen |
| Die Elfen machen Pause (`P4-02`) | Kein Geld für den Lohn | Geld verdienen, deshalb ohne Pfeil |

## Zahlen

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Meldung nach | 3 s (`Balance.ALERT_DELAY`) | Kurzes Stocken soll nicht aufblitzen |
| Pfeil verschwindet unter | 8 m (`Balance.ALERT_NEAR`) | Dann steht man davor und sieht die Lampe |
| LKW gilt als stehend nach | 10 s | Seine Geduld am Ladeplatz (`Balance.TRUCK`) |
| Blinken | einmal je Sekunde | Deutlich unter drei Blitzen je Sekunde, ab denen Blinken gefährlich werden kann |

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Eine Meldung gibt es nur, wenn der Spieler gebraucht wird.** Was sich von selbst löst, ist gelb und still.
2. **Fehlendes Holz ist gelb, keine Meldung.** Die Meldung stünde sonst beim Fällen dauernd da. Seit `P4-01`
   nennt die Meldung "Das Revier ist leer" den Grund, wenn die Elfen kein Holz mehr finden.
3. **Das volle Polter meldet sich nur, wenn Elfen davor warten** (seit `P4-01`). Füllt es der Spieler, sieht er es dort.
4. **Die Lampe des LKW sitzt auf dem Fahrerhaus**, nicht am Schild. Am Schild steht schon, was er tut.
5. **Keine Tafel "Du schaust gerade auf"** aus Entwurf A. Unten im Bild steht am Gebäude schon ein Hinweis,
   und es soll wenig Text bleiben.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_flow_status.gd` oder `test_waypoint.gd`.

- Alle Zustände aus der Tabelle oben, auch nach einem Ausbau des Polters.
- Ein Sägewerk mit vollen Brettern, aber ohne Stämme wartet nur.
- Ein LKW, der kurz auf Holz wartet, ist gelb, auch wenn das Polter zu weit weg steht. Erst nach der Geduld rot.
- Ist auch das ferne Polter leer, fehlt nur Holz: gelb.
- Ohne Gebäude und ohne LKW gibt es kein Problem.
- Der Pfeil bleibt immer im Bild, auch wenn der Ort hinter dem Spieler liegt, und verdeckt die Anzeige oben
  links nicht.

## Technik

- `scripts/sim/flow_status.gd` rechnet Zustände und das Problem aus, ohne Szenen. Nichts davon steht im Spielstand.
- `scripts/signal_lamp.gd` ist die Säule. Ein neues Gebäude bekommt sie mit `_add_lamp` aus `building.gd`.
- `scripts/alert_view.gd` zeigt Meldung und Pfeil, `scripts/waypoint.gd` rechnet aus, wo der Pfeil steht.
- Neue Gründe kommen als weiterer Fall in `FlowStatus.problem`. Gemeldet wird immer nur einer, in dieser
  Reihenfolge: Sägewerk, LKW, volles Polter, Pause der Elfen, leeres Revier.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände sind nicht betroffen.
Nur die Meldung abschalten: `ALERT_DELAY` in der Balance auf `INF`.

## Nicht Teil dieser Aufgabe

Elfen, Wald und Verkauf in der Übersicht. Eine Tafel mit der ganzen Kette (Variante B). Zahlen wie "Bretter pro
Minute". Ein Hinweis, dass das Sägewerk zu langsam ist. Einstellung zum Abschalten.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest lässt das Sägewerk volllaufen, sieht Lampe, Meldung und Pfeil, und beides geht wieder weg
- [x] Bildschirmfoto-Werkzeug hat "stau_saegewerk", "stau_ferne" und "stau_lkw"
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Man sieht der Säule auch von Weitem an, ob etwas läuft
  - [ ] Die Meldung hilft und nervt nicht
  - [ ] Der Pfeil führt ohne Nachdenken hin
