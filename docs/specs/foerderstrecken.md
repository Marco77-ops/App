# Spec: Förderstrecken (Seilbahn)

Aufgabe im Plan: `P5-03` · Stand: gebaut, Selberspielen steht aus · 30.12.2026 · gebaut mit Claude

## Wozu

Ab etwa 15 Elfen kommt der Holz-LKW nicht mehr hinterher. Eine Seilbahn bringt die Ware von selbst von Gebäude zu
Gebäude, und der LKW hat Zeit für den Rest. Damit das Sägewerk mitkommt, gibt es dafür eine schnellere Stufe.

## Gewählt (Alexandros, 30.12.2026, E41 bis E45)

Vorlage: `docs/entwuerfe/foerderstrecken/index.html`.

1. **Verbinden B, die ganze Kette.** Polter, Sägewerk, Schreinerei, Fertighaus-Werk. Jede der drei Strecken einzeln.
2. **Bauen A, zwei Klicks.** Start und Ziel anklicken. Der Preis steht vorher da, um Bäume und Gebäude geht die Strecke von
   selbst herum.
3. **LKW A, was übrig ist.** Wo eine Seilbahn die Ware bringt, lässt er die Finger davon. Er liefert, wo eine fehlt, und
   verkauft den Rest.
4. **Aussehen C, Seilbahn.** Das Holz hängt an Seilen zwischen Masten. LKW und Elfen gehen darunter durch.
5. **Säge B, neue Stufe 4.** Doppelt so schnell wie Stufe 3.

## So funktioniert es

1. Im Laden steht die Seilbahn in der Reihe "Polter, Seilbahn". Es gibt sie, sobald zwei Gebäude stehen, die in der Kette
   aufeinander folgen. Der Laden schließt, bezahlt wird draußen.
2. Man schaut ein Gebäude an, es leuchtet auf, und klickt. Dann schaut man das nächste an: Die Strecke erscheint
   durchsichtig, unten stehen Länge und Preis. Noch ein Klick, und sie steht. Welches Gebäude man zuerst anklickt, ist egal.
3. Grün heißt, es geht. Rot heißt, das Geld fehlt oder es ist kein Weg frei. Dann hilft es, Bäume zu fällen.
4. Fahren die beiden schon mit einer Seilbahn, reißen dieselben zwei Klicks sie ab. Das ganze Geld kommt zurück.
5. **Polter zum Sägewerk:** Stämme. **Sägewerk zur Schreinerei:** Bretter. **Schreinerei zum Werk:** Möbel, und wenn die
   Schreinerei ihre Bretter selbst mit der Seilbahn bekommt, auch die Bretter für das Haus.
6. Ist nichts zu tun, steht die Seilbahn still. Die Ware hält an, wo sie hängt.

## Zahlen (alle in `Balance`)

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Preis | 50 € je Meter | Aus dem Entwurf. 15 m kosten 750 € |
| Tempo | 3 m/s | Schnell genug, um zuzusehen, langsam genug, um die Ware zu erkennen |
| Abstand der Haken | 6 m | Alle zwei Sekunden einer |
| An einem Haken | 3 Stämme, 12 Bretter oder 1 Möbelstück | Zusammen bis 90 Stämme, 360 Bretter oder 30 Möbel je Minute, also mehr als das Sägewerk auf Stufe 4 schafft |
| Bretter, die der LKW liegen lässt | 60 | Fünf Haken Vorrat, sonst nähme er der Seilbahn alles weg |
| Abstand neuer Gebäude zur Seilbahn | 8 m | Die Ware hängt auf Höhe der Dächer |
| Sägewerk Stufe 4 | 6.000 € und 30 Birkenstämme, 0,75 s je Stamm | Aus dem Entwurf. Doppelt so schnell wie Stufe 3 |

## Aussehen, Animation, Ton

- Vorlage ist das Bild `aussehen_c` in `docs/entwuerfe/foerderstrecken/bilder/`.
- Masten aus zwei schrägen Balken mit Querholz und Schnee obendrauf, 7 m hoch, höchstens 13 m auseinander. An jeder Ecke steht
  einer.
- Zwei Seile, die zwischen den Masten durchhängen. An einem hängt die Ware an einer gelben Traverse, das andere ist der Rückweg.
- Man sieht genau, was unterwegs ist: jeden Stamm in der Farbe seiner Rinde, je vier Bretter eine Lage, jedes Möbelstück.
- Töne sind die vorhandenen, echte kommen mit `P3-14`.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_ropeway.gd`, `test_ropeway_route.gd`, `test_ropeway_truck.gd`, `test_ropeway_views.gd` oder,
wo es um Bestehendes geht, in der Datei dafür.

**Was sie trägt**

- Von Polter zu Sägewerk, von Sägewerk zu Schreinerei, von Schreinerei zu Werk. Andere Paare gibt es nicht.
- Sie nimmt nur, was am Ziel noch Platz hat. Was schon unterwegs ist, zählt mit.
- Ist das Ziel inzwischen voll, weil der Spieler etwas gebracht hat, lädt sie trotzdem ab. So verklemmt nie etwas.
- Das Holz behält seine Art. Das wertvollste fährt zuerst.
- Holz, das im Polter für einen Ausbau zurückgelegt ist, bleibt liegen, wie beim LKW.
- Zum Werk fahren Möbel zuerst, dann so viele Bretter, wie dem Haus fehlen.
- Bretter zum Werk trägt sie nur, wenn die Schreinerei selbst eine Seilbahn vom Sägewerk hat. Sonst bringt sie der LKW.
- Ohne Ware steht sie still.

**Bauen und Abreißen**

- Der Preis ist die Länge in ganzen Metern mal 50 €. Ohne genug Geld passiert nichts.
- Je Verbindung gibt es eine Seilbahn.
- Abreißen bringt den ganzen Preis zurück, und was unterwegs war, liegt wieder im Startgebäude.
- Zwei Ecken dicht beieinander werden zu einer, damit nicht lauter Masten auf einem Fleck stehen.
- Die Strecke hält Abstand zu Bäumen, Felsen, Gebäuden, der Zentrale, anderen Seilbahnen und den Halten des LKW.
- Sie beginnt und endet seitlich am Gebäude, zwei Seilbahnen nie an derselben Seite.
- Gibt es keinen Weg, lässt sie sich nicht bauen.
- Neue Gebäude halten Abstand zur Seilbahn.
- LKW, Elfen und Harvester gehen um die Masten herum. Steht ein neuer auf seinem Weg, sucht der LKW einen anderen.

**Holz-LKW**

- Ohne Seilbahn fährt er seine alte Runde.
- Ein Polter mit Seilbahn leert er nicht. Statt am Ladeplatz wartet er dann am Sägewerk auf eine volle Ladung Bretter,
  höchstens 10 Sekunden nach dem letzten. Braucht unterwegs jemand Bretter, reichen ihm 60.
- Liegen am Ladeplatz Stämme am Boden, holt er sie trotzdem.
- Der Schreinerei bringt er keine Bretter, wenn die Seilbahn das tut. 60 Bretter lässt er dann im Sägewerk liegen.
- Fahren Möbel mit der Seilbahn ins Werk, nimmt er nur die mit, die dort nicht mehr hineinpassen.
- Leer fährt er am Sägewerk nicht los.

**Übersicht und Spielstand**

- Führt eine Seilbahn von einem vollen Gebäude weg, ist die Lampe gelb statt rot, auch ohne LKW.
- Ein Polter mit Seilbahn ist nie "außer Reichweite".
- Strecke und Ware stehen im Spielstand. Alte Spielstände laden wie bisher, kaputte Einträge fallen mit einer Warnung weg.
- Der Laden schlägt die Seilbahn nicht als nächstes Ziel vor, sie hat keinen festen Preis.

## Gemessen (fertiger Code, nur Tanne, alle drei Gebäude, ohne Bäume im Weg)

Einnahmen in € pro Minute vor dem Lohn, über 20 Minuten. Zur Einordnung: Mehr als eine Handvoll Prozent Unterschied sollte es
sein, ein einziges Haus mehr in dieser Zeit macht schon 36 €/min aus.

| Stämme je Minute | 32 (12 Elfen) | 40 (15) | 64 (24) | 80 (24 und Harvester) |
|---|---|---|---|---|
| **Sägewerk Stufe 3**, nur LKW | 787 | 822 | 822 | 822 |
| Seilbahn vom Polter | 815 | 928 | 928 | 928 |
| **Sägewerk Stufe 4**, nur LKW | 793 | 853 | 827 | 827 |
| Seilbahn vom Polter | 815 | 929 | 1184 | 1222 |
| dazu zur Schreinerei | 846 | 930 | 1222 | 1338 |
| dazu zum Werk | 792 | 918 | 1192 | 1419 |

- Bis 12 Elfen lohnt sich keine. Ab 15 bringt die erste etwas, mit der schnelleren Säge ab 24 rund die Hälfte mehr.
- Die dritte bringt erst mit sehr viel Holz etwas ein. Vorher nimmt sie dem LKW nur Arbeit ab.
- Zwei Regeln für den LKW sind erst beim Messen entstanden: Er holt überzählige Möbel, sonst stünde die Schreinerei, und für ein
  Haus fährt er schon mit 60 Brettern los. Vorher brachte die ganze Kette bei 40 Stämmen je Minute 824 statt 918 €/min.
- Im Testspielstand "Stunde fünf" kosten die Seilbahnen auf Alexandros' Rechner keine spürbare Bildrate (137 statt 138 Bilder je
  Sekunde).

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Abreißen geht und bringt das ganze Geld zurück.** Sonst traut man sich nicht, eine zu bauen.
2. **Die Seilbahn zur Schreinerei versorgt auch das Haus.** Die Bretter fahren einfach weiter. So reichen drei Strecken, wie
   im Entwurf.
3. **Im Laden steht sie beim Polter.** In der Reihe "Produktion" ist mit Stufe 4 kein Platz mehr.
4. **Sie braucht keinen Elf und keinen Strom** und kostet im Betrieb nichts.
5. **Ein neuer Testspielstand "Stunde fünf"** mit allen drei Seilbahnen, damit niemand dafür verdienen muss.

## Nicht Teil dieser Aufgabe

Eine Strecke bis in die Zentrale (Variante C bei "Verbinden"), ein zweiter LKW, Ausbau der Seilbahn, Mitfahren, echte Töne
(`P3-14`), neue Grafik (`P6-01`).

## Zurücknehmen

`git revert` auf die Commits der Aufgabe (stehen in `docs/AENDERUNGEN.md`). Spielstände laden danach weiter, die Seilbahnen und
was gerade daran hing sind weg, ein Sägewerk auf Stufe 4 steht wieder auf Stufe 3.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest baut eine Seilbahn mit zwei Klicks, sie bringt Stämme ins Sägewerk und lässt sich abreißen
- [x] Mit dem fertigen Code gemessen, was die Seilbahnen bringen
- [x] Bildschirmfoto-Werkzeug hat Aufnahmen vom Bauen, von jeder Ware und von der ganzen Kette
- [ ] Checkliste zum Selberspielen (Alexandros), am schnellsten mit F1 und dann 7 (Stunde fünf):
  - [ ] Bauen klappt beim ersten Versuch, ohne dass jemand es erklärt
  - [ ] Man versteht, warum eine Strecke rot ist
  - [ ] Man merkt, dass mehr Geld hereinkommt
  - [ ] Der LKW tut etwas Sinnvolles und steht nicht im Weg
  - [ ] Die Masten stören beim Laufen und Fahren nicht
  - [ ] Das Spiel läuft auf dem Laptop noch flüssig
