# Spec: Belohnungsmomente beim Grind

Aufgabe im Plan: `P3-10` · Stand: abgestimmt (Varianten A und B) · 17.12.2026 · Alexandros, gebaut mit Claude

## Wozu

Nach dem Spieltest von Phase 2 wünschte sich Alexandros, öfter zu spüren, wofür man schuftet.
Zwei Dinge lösen das, ohne an der Balance zu drehen: Man sieht immer das nächste Ziel, und der
Verkauf selbst wird zum Moment.

Gezeigt wurden drei Entwürfe zum Durchklicken (`docs/entwuerfe/belohnung/index.html`, Original
https://claude.ai/artifact/SNSPHEVppjpEfdrTSbucRS):
A Nächstes Ziel, B Zahltag, C Prämien. Gewählt: A und B zusammen ("mach einfach" auf die Empfehlung,
Alexandros, 17.12.2026). C ist bewusst nicht gebaut, siehe unten.

Recherche: Ein sichtbares, erreichbares nächstes Ziel ist die Standard-Empfehlung für Spiele, in denen
Zahlen wachsen (https://bugnet.io/blog/how-to-design-an-idle-or-incremental-game). Je näher ein Ziel
rückt, desto mehr strengt man sich an (https://lawsofux.com/goal-gradient-effect/). Nach einem erreichten
Ziel fällt die Motivation kurz ab (https://yukaichou.com/?p=51363), deshalb steht nach jedem Kauf sofort
das nächste Ziel da.

## So funktioniert es

**A Nächstes Ziel.** Unter der Anzeige oben links steht ein Kreis mit dem Icon der nächsten Stufe aus dem
Laden, daneben ein Balken und "45 / 60 €". Mit jedem Verkauf füllt sich der Balken. Reicht das Geld, werden
Ring, Balken und Schrift gold, der Kreis pulsiert dreimal, ein Ton erklingt und es steht "Handsäge kaufbar" da.
Nach dem Kauf zeigt die Anzeige sofort das nächste Ziel. Ist alles gekauft, verschwindet sie.

**B Zahltag.** Beim Verkauf im gelben Ring tickt der Erlös Schritt für Schritt aufs Konto. Je Schritt steigt
in der Bildmitte ein goldenes "+5 €" auf, der Ton wird mit jedem Schritt höher, der Kontostand zählt mit.
Am Ende steht die Summe groß oben in der Mitte, mit dem bisherigen Verkaufston.

## Zahlen

Alle Werte stehen in `game/data/balance.gd`.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Schritte je Verkauf | einer je Stamm oder Brett, höchstens 12 (`PAYOUT_MAX_STEPS`) | 3 Stämme sollen kurz sein, 60 Stämme auf dem Rückewagen nicht ewig dauern |
| Abstand der Schritte | 0,1 s (`PAYOUT_STEP_SECONDS`) | Die längste Abrechnung dauert 1,2 s |
| Tonhöhe je Schritt | plus 6 Prozent, höchstens doppelt so hoch (`PAYOUT_PITCH_STEP`, `PAYOUT_PITCH_MAX`) | Hörbar steigend, ohne schrill zu werden |
| Pulsieren bei "kaufbar" | dreimal, dann bleibt die Anzeige gold | Dauerhaftes Blinken am Bildrand stört |

Beispiel: 30 Stämme zu 5 € ergeben 150 € in 12 Schritten, abwechselnd "+12 €" und "+13 €".

## Aussehen, Animation, Ton

- Ziel-Anzeige: Kreis 44 Pixel im Dunkelblau des Ladens, Icon 30 Pixel aus `game/assets/icons/`, Balken
  170 × 10 Pixel. Farben wie im Laden: grauer Ring, bei "kaufbar" das Gold des Ladens.
- "+5 €": 24 Pixel, gold, steigt 110 Pixel in 0,8 s und verblasst dabei.
- Summe: 48 Pixel, gold, springt in 0,2 s von 1,5-facher Größe auf normal, bleibt 1,4 s, verblasst in 0,3 s.
- Töne `coin` (je Schritt) und `goal` (Ziel erreicht) sind wie alle Töne im Code erzeugte Platzhalter (P3-14).

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_goal_model.gd` oder `test_payout.gd`.

- Das Ziel ist die günstigste Stufe unter den jeweils nächsten Stufen aller fünf Reihen im Laden.
  Bei gleichem Preis gewinnt die obere Reihe.
- Zu Spielbeginn ist das die Handsäge für 60 €, danach der Rodelschlitten für 120 €.
- Fortschritt ist Geld durch Preis, höchstens 1. Ab dem vollen Preis gilt das Ziel als kaufbar.
- "Kaufbar" wird nur einmal gefeiert: wenn ein Ziel neu kaufbar ist, nicht bei jedem weiteren Verkauf.
  Ist nach einem Kauf das nächste Ziel sofort bezahlbar, wird es ebenfalls gefeiert.
- Ist alles gekauft, gibt es kein Ziel.
- Die Schritte einer Abrechnung ergeben zusammen genau den Erlös. Kein Schritt ist 0 €.
- Ohne Erlös oder ohne Ware gibt es keine Schritte.
- Das Geld ist im Spielstand sofort da. Nur die Anzeige läuft hinterher. Wer mitten in der Abrechnung
  speichert oder beendet, verliert nichts.
- Ein zweiter Verkauf während der Abrechnung hängt sich hinten an, die Summe zählt beide zusammen.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

Alexandros war beim Bauen nicht da. Diese Punkte sind Claudes Empfehlung und lassen sich einzeln ändern:

- **Welches Ziel gezeigt wird:** die günstigste nächste Stufe. Alternative wäre ein Ziel, das der Spieler
  im Laden selbst anheftet. Regel steht in `GoalModel.current()`.
- **Ein kaufbares Ziel bleibt stehen**, bis es gekauft ist, auch wenn der Spieler auf etwas Teureres spart.
- **Der kleine Text "+15 €" oben beim Verkauf entfällt**, weil die große Summe am Ende ihn ersetzt.
- **Pulsieren nur dreimal** statt dauerhaft wie im Entwurf.
- **Die Ziel-Anzeige steht unter dem ganzen Textblock** oben links, nicht direkt unter dem Geld, weil der
  Block mehrzeilig ist.

## Zurücknehmen

- Alles auf einmal: den Commit von P3-10 auf `dev` zurücknehmen. Commit und Befehl stehen in
  `docs/AENDERUNGEN.md`.
- Nur die Ziel-Anzeige aus: in `game/scripts/hud.gd` die Zeile `_goal.show_money(...)` durch
  `_goal.visible = false` ersetzen.
- Nur den Zahltag aus: `Balance.PAYOUT_MAX_STEPS` auf 1 setzen. Dann gibt es einen Schritt und sofort die Summe.

## Nicht Teil dieser Aufgabe

- **Variante C, Prämien für Zwischenziele beim Fällen.** Greift der offenen Team-Frage O14 vor
  (Meilensteine als Türchen) und bringt zusätzliches Geld ins Spiel. Der Entwurf bleibt im Artefakt oben.
- Ziele, die nichts mit dem Laden zu tun haben (hängt an O12 und O14).
- Fliegende Münzen in der Welt, Kamerawackeln beim Verkauf, echte Tonaufnahmen (P3-14).
- "Schlitten abstellen": Der Rodelschlitten folgt dem Spieler dauerhaft. Das war vermutlich der
  "Schubkarren" aus dem Video-Feedback. Eigene Aufgabe, falls gewünscht.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest ist erweitert und grün
- [x] Bilder `ziel`, `ziel_kaufbar`, `zahltag` und `zahltag_summe` aus dem Bildschirmfoto-Werkzeug angesehen
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Man sieht ohne Erklärung, worauf man spart
  - [ ] Der Moment "kaufbar" fällt auf, ohne zu nerven
  - [ ] Eine große Fuhre fühlt sich nach mehr an als drei Stämme
  - [ ] Die Töne passen (Platzhalter, aber nicht störend)
