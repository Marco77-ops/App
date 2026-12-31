# Spec: Beförderungen

Aufgabe im Plan: `P5-04` · Stand: abgestimmt · 31.12.2026

## Wozu

Damit man immer weiß, was als Nächstes dran ist, und zwischendurch etwas zu feiern hat. Das "nächste Ziel" unter dem
Kontostand sagt nur, was der nächste Kauf kostet. Die Beförderungen geben den Bogen vom ersten Baum bis zum leeren Wald.

## Entschieden (Alexandros, 31.12.2026, E47)

Zur Frage nach den Zielen: "ja hier dann eher wie empfohlen A" (Beförderungen). Die Story hat er ans Ende geschoben (E48)
und danach bestätigt, dass die Ziele trotzdem jetzt kommen: "Oben links stehen immer zwei oder drei klare Aufgaben, zum
Beispiel Handsäge kaufen, Schlitten kaufen, 25 Bäume fällen. Alles geschafft: Beförderung mit Ton und kleiner Prämie. Keine
Briefe, kein Ende, nichts wird gesperrt."

## So funktioniert es

- Man hat immer eine von sieben Stellen. Oben links steht "Stelle 2 von 7: Aushilfe" und darunter die Aufgaben dieser
  Stelle, jede mit einem Kreis oder einem Haken.
- Die Aufgaben sind Dinge, die man ohnehin tut. Die Reihenfolge ist frei, und was man schon hat, ist sofort abgehakt.
- Wird eine Aufgabe fertig, leuchtet ihre Zeile kurz auf, mit einem kurzen Ton.
- Sind alle fertig, kommt die Beförderung: eine Tafel in der Mitte oben mit der neuen Stelle und der Prämie, dazu eine
  kleine Fanfare. Nach vier Sekunden ist sie weg. Man kann die ganze Zeit weiterarbeiten.
- Nichts hängt davon ab. Wer die Aufgaben nicht beachtet, kann trotzdem alles kaufen und bauen.

## Zahlen

In `Balance.CAREER`.

| Stelle | Aufgaben | Prämie beim Antritt |
|--------|----------|---------------------|
| 1 Praktikum | den ersten Baum fällen, Holz verkaufen | keine |
| 2 Aushilfe | Handsäge, Rodelschlitten, 25 Bäume | keine |
| 3 Fachkraft | Axt, Kettensäge, Rückewagen | keine |
| 4 Vorarbeit | Sägewerk, Polter, ein Elf | 250 € |
| 5 Teamleitung | Holz-LKW, 500 Bäume | 500 € |
| 6 Betriebsleitung | Schreinerei, das erste Fertighaus | 1.000 € |
| 7 Vorstand | alle 2.000 Bäume | 2.000 € |

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Prämie der ersten beiden Beförderungen | keine | Die Zeitziele aus `balance-anfang.md` bis zur Kettensäge bleiben gültig |
| Übrige Prämien | ein Siebtel bis ein Drittel des nächsten großen Kaufs | Ein Dankeschön, kein Einkommen |
| 25 Bäume | nach Rechnung zwischen Schlitten und Axt | So endet die zweite Stelle nicht mit einem Kauf |
| 500 Bäume | ein Viertel des Waldes | Dann arbeiten schon Elfen mit |
| Tafel | 4 Sekunden | Lang genug zum Lesen, die Stelle steht danach oben links |

## Aussehen, Animation, Ton

- Die Aufgaben stehen unter der Zeile mit dem Auftrag, in derselben Schrift. Kreis und Haken sind gezeichnet, damit sie in
  jeder Schrift gleich aussehen. Fertiges ist grün und zurückgenommen, Offenes weiß.
- Zahlen stehen nur dort, wo man zählt: "25 Bäume fällen (18)".
- Die Tafel poppt kurz auf und blendet aus. Farben wie beim Zahltag: Gold auf dunklem Grund.
- Die Fanfare entsteht wie alle Töne im Code (`sfx.gd`).

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_career.gd` oder `test_career_view.gd`.

- Eine Beförderung kommt genau dann, wenn alle Aufgaben der Stelle erfüllt sind, und nur einmal.
- Gefällte Bäume zählen alle, auch die von Elfen und Harvester.
- Verkauft ist verkauft: von Hand, vom Rückewagen und vom LKW. Geld aus einer goldenen Tanne zählt nicht als Verkauf.
- Das erste Fertighaus zählt, wenn es verkauft oder als Unterkunft aufgestellt ist.
- Sind die Aufgaben der nächsten Stelle auch schon erfüllt, rückt man gleich weiter. Dann gibt es eine Tafel für die
  höchste Stelle, mit der Summe aller Prämien.
- Beim Vorstand ist Schluss. Steht kein Baum mehr, ist die letzte Aufgabe abgehakt, mehr passiert nicht.
- Stelle, Verkauf und verkaufte Häuser stehen im Spielstand.
- Ein älterer Spielstand kennt keine Stelle. Er bekommt beim Laden die, die zu seinem Stand passt, ohne Tafel und ohne
  Prämie. Dasselbe gilt, wenn die Stelle kaputt ist oder nicht zum Rest passt.
- Eine gespeicherte Stelle sinkt beim Laden nie.
- Ein neues Spiel fängt wieder beim Praktikum an, und eine wartende Tafel verschwindet.
- Die Tafel wartet, solange ein Menü offen ist, sonst verdeckte der Laden genau den Moment des Kaufs.
- Beim Laden und beim Stellenwechsel leuchtet nichts auf, nur bei einer Aufgabe, die gerade fertig wird.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Die Axt als dritte Aufgabe der Fachkraft.** Im Entwurf standen dort nur Kettensäge und Rückewagen. Bis zur Kettensäge
   vergehen nach Rechnung über 20 Minuten, ohne die Axt gäbe es so lange keinen Haken.
2. **Höhe der Prämien.** Im Entwurf stand nur "klein" und "bei den ersten beiden keine".
3. **Eine Tafel, wenn mehrere Beförderungen auf einmal kommen.** Drei hintereinander wären keine Feier mehr.
4. **Alte Spielstände bekommen keine Prämien nachgezahlt.**
5. **Ein Haus zählt auch, wenn man es behält.** Sonst müsste man für die Beförderung verkaufen.
6. **Das "nächste Ziel" mit dem Balken bleibt.** Es zeigt, wie weit das Geld ist, die Aufgaben zeigen, wofür.

## Nicht Teil dieser Aufgabe

Alles, was erzählt: Geschichte, Briefe, Figuren, Ende und was danach kommt (O1, O13, E48). Auch der Pfeil zu den letzten 50
Bäumen aus dem Entwurf, er gehört zum Ende. Die Namen der Stellen sind neutral und lassen sich später an die Story anpassen,
sie stehen nur in `texte.csv`. Steam-Erfolge (`P6-06`), Türchen und Fähigkeitenbaum (O14, `P3-06`).

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig, die drei neuen Felder
werden dann einfach nicht gelesen. Nur die Prämien weg: `"bonus"` in `Balance.CAREER` auf 0.

## Fertig, wenn

- [ ] Unit-Tests und Rauchtest sind grün, Bilder angesehen
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Man weiß jederzeit, was man als Nächstes tun könnte
  - [ ] Die Beförderung fühlt sich wie eine Belohnung an und stört nicht beim Arbeiten
  - [ ] Oben links ist es nicht zu voll
  - [ ] Zwischen zwei Haken vergeht nie so viel Zeit, dass man die Aufgaben vergisst
