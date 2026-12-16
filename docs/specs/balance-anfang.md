# Spec: Balance des Spielanfangs

Aufgabe im Plan: `P2-07` · Stand: abgestimmt · 16.12.2026 · Alexandros

## Wozu

Der Anfang soll sich nach echter Maloche anfühlen, damit jedes neue Werkzeug eine spürbare
Erleichterung ist. Er darf aber nicht so zäh sein, dass jemand vor dem ersten Kauf aufgibt.

## Gewählte Variante

Drei Varianten standen zur Wahl (A wie bisher, B "Malocher", C "Knochenjob").
Alexandros hat **B** gewählt.

## Zahlen

Sie stehen in `game/data/balance.gd`. Ein Baum gibt 3 Stämme zu je 5 €, also 15 €.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Lebenspunkte eines Baums | 60 | Mit der Nagelfeile (4 Schaden pro Sekunde) dauert ein Baum 15 Sekunden |
| Handsäge | 60 € | Vier Bäume, erste Belohnung nach rund zwei Minuten |
| Rodelschlitten | 120 € | Löst das Schleppen, sobald das Fällen schneller geht |
| Axt | 350 € | Großes Ziel der ersten zehn Minuten |
| Großer Schlitten | 700 € | |
| Kettensäge | 1.500 € | Abschluss der ersten Sitzung |

## Zeitziele

Jede Zeile ist ein Unit-Test in `game/tests/unit/test_balance.gd`. Der Test rechnet den Anfang
nur mit Zahlen durch und nimmt dabei an: 5 Sekunden Einsammeln pro Baum, 7 Sekunden Laufweg
pro Runde zur Zentrale, Käufe in der Reihenfolge der Tabelle.

| Ziel | Erlaubter Bereich | Gerechnet |
|------|-------------------|-----------|
| Ein Baum mit der Nagelfeile | 12 bis 18 Sekunden | 15 Sekunden |
| Handsäge erreichbar | 1,5 bis 3 Minuten | 1,8 Minuten |
| Rodelschlitten erreichbar | 3 bis 6 Minuten | 4,3 Minuten |
| Axt erreichbar | 7 bis 11 Minuten | 9,9 Minuten |
| Kettensäge erreichbar | 25 bis 45 Minuten | 35 Minuten |
| Gefällte Bäume, bis alles gekauft ist | unter 250 von 380 | 184 |
| Jedes Werkzeug ist schneller als das vorige | immer | ja |

Die Zeiten sind gerechnet, nicht gemessen. Laufwege werden länger, je weiter der Kahlschlag
wächst. Das gleichen später Fahrzeuge und Arbeiter aus (Phase 3 und 4).

## Nicht Teil dieser Aufgabe

Laufwege und Baumabstände bleiben, wie sie sind. Preise für Bretter, Gebäude und Fahrzeuge
kommen mit ihren eigenen Specs.

## Fertig, wenn

- [x] Balance-Test und alle anderen Unit-Tests sind grün
- [x] Rauchtest ist grün
- [ ] Checkliste zum Selberspielen:
  - [ ] Neues Spiel starten und die Zeit bis zur Handsäge stoppen (Ziel: rund zwei Minuten)
  - [ ] Fühlt sich die Nagelfeile mühsam, aber nicht nervig an?
  - [ ] Zeit bis zur Axt stoppen (Ziel: rund zehn Minuten)
