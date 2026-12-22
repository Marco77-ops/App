# Spec: Großer Wald

Aufgabe im Plan: `P4-11` · Stand: gebaut, Selberspielen steht aus · 22.12.2026

## Wozu

Zwölf Elfen fällten den alten Wald (380 Bäume) in gut einer halben Stunde leer. Jetzt stehen 2.000 Bäume, damit die
Automation etwas zu tun hat und der Wald auch nach Stunden noch nicht weg ist.

## Entschieden (Alexandros, 22.12.2026, E30)

Mehr Bäume statt Nachwachsen oder langsamerer Elfen. Der ganze Wald soll ja irgendwann fallen. Verschiedene Baumarten
will er "irgendwann", dafür gibt es Entwürfe (`docs/entwuerfe/baumarten/`), gebaut ist davon nichts.

## So funktioniert es

- Der bisherige Wald (150 × 150 m, 380 Bäume, 45 Felsen) steht unverändert in der Mitte, Baum für Baum.
- Außen herum kommen 1.620 Bäume und 110 Felsen dazu, bis die Welt 280 × 280 m groß ist.
- Außen steht der Wald gut anderthalbmal so dicht wie innen.
- Die Berge sind mit nach außen gerückt und größer, von der Zentrale aus sehen sie fast gleich aus.

## Zahlen

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Bäume | 2.000 | Der Wert aus Alexandros' Wahl |
| Kantenlänge der Welt | 280 m | Größer hieße längere Wege, kleiner so dicht, dass LKW und Rückewagen schlecht durchkommen |
| Goldene Tannen | 3 % wie bisher, im Schnitt 60 | Unterwegs findet man sie so oft wie vorher |

**Wie lange der Wald reicht:** Im Zeitraffer (zwölf Elfen, drei Reviere im äußeren Wald, Polter bei -35/10) fielen in
sechs Spielminuten 40 Bäume. Hochgerechnet reicht der ganze Wald für rund vier Stunden, wenn jemand die Fahnen
nachsetzt. Das ist eine Schätzung, kein Durchlauf bis zum Ende.

**Bildrate** (Intel Iris Plus, zwölf Elfen, LKW, Sägewerk, Polter, drei Blickrichtungen):

| | 380 Bäume | 2.000 Bäume |
|---|---|---|
| Fenster 1280 × 720 | 139 bis 149 Bilder/s | 121 bis 140 Bilder/s |
| Vollbild 2256 × 1504 | 60 bis 61 Bilder/s | 61 bis 62 Bilder/s |
| Längstes Einzelbild | 24 ms | 28 ms |

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_forest_plan.gd` oder `test_scenery.gd`.

- Die ersten 380 Bäume und 45 Felsen sind dieselben wie vor dieser Aufgabe (Fingerabdruck je Welt).
- Neue Bäume und Felsen stehen nie im alten Wald. Wo schon gerodet und gebaut ist, wächst also nichts nach.
- Alle Bäume halten Abstand voneinander und zur Lichtung.
- Kein Berg ragt in den Wald.
- LKW und Elfen finden weiter Wege durch den Wald (`test_truck_route.gd`, `test_territory.gd`).

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Die neuen Bäume stehen nur außen herum.** Innen dichter zu pflanzen hätte in alten Spielständen Bäume auf
   gerodete Flächen und in Gebäude gestellt.
2. **Außen dichter als innen.** Alexandros wollte den Wald schon früher dichter.
3. **Goldene Tannen bleiben bei 3 Prozent**, es gibt also entsprechend mehr davon.

## Was dabei aufgefallen ist

- **Lange Wege kosten.** Es gibt nur ein Polter, und es lässt sich nicht versetzen. Im Zeitraffer brachte ein Elf im
  äußeren Wald rund 8 € je Minute ein, wenn die Stämme roh verkauft werden, bei 10 € Lohn. Mit Sägewerk und LKW
  (12 € je Stamm) lohnt es sich weiter. Ein versetzbares Polter würde das lösen.
- **Fahnen nachsetzen.** Ein Revier ist nach einigen Minuten leer. Für `P4-06` (Kette ohne Zutun) ist das wichtig.

## Technik

- `ForestPlan` pflanzt erst den inneren Wald, dann den Ring. Mehr Bäume kommen immer ans Ende der Liste, weil
  Spielstände gefällte Bäume nur als Nummer kennen. `CORE_TREE_COUNT` und `CORE_SIZE` deshalb nicht ändern.
- Die Berge stehen so weit weg, dass der Nebel sie verschlucken würde. Ihr Material rechnet ihn selbst ein
  (`LowPoly.hazy_material`), als stünden sie noch auf der alten Entfernung.

## Nicht Teil dieser Aufgabe

Baumarten, Nachwachsen, versetzbares Polter, Fahnen, die von selbst wandern, ein Rand der Welt.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig, der alte Wald
ist danach unverändert da. Gebäude, die im neuen Teil stehen, stehen dann außerhalb des Waldes. Nur weniger Bäume: `TREE_COUNT` und
`WORLD_SIZE` in `game/data/balance.gd`.

## Fertig, wenn

- [x] Unit-Tests und Rauchtest sind grün, LKW und Elfen finden ihre Wege
- [x] Kopien echter Spielstände laden, gefällte Bäume bleiben gefällt
- [x] Bildrate mit Elfen und LKW gemessen
- [x] Bildschirmfoto-Werkzeug hat "wald_aussen" und "wald_ecke"
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Der Wald wirkt groß, aber man verläuft sich nicht
  - [ ] Mit Rückewagen und LKW kommt man auch außen gut durch
