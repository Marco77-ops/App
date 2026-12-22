# Spec: Baumarten mit weichen Gegenden

Aufgabe im Plan: `P5-05` · Stand: gebaut · 22.12.2026

## Wozu

Vier Arten statt nur Tannen, damit der große Wald abwechslungsreich ist und es sich lohnt, weiter hinauszugehen.

## Entschieden (Alexandros, 22.12.2026, E31)

- A und B aus `docs/entwuerfe/baumarten/` gemischt: "A + B soll schon sinnig sein aber ab und zu auch mischung nicht zu
  krass dieses biom system wie minecrfat in die richtung aber mehr misch masch".
- Außen wertvoller ist gut, aber "soll alles einen zweck haben sonstbaut man ja nur das teuer ab". Wie jede Art ihren
  Zweck bekommt, steht unten.

## So funktioniert es

- In der Mitte stehen vor allem Tannen, dann kommen Birken, Kiefern und ganz außen Eichen.
- Die Grenzen sind weich: Sie schlängeln sich, und in ihrer Nähe mischen sich die Nachbarn. Dazu steht überall im
  Schnitt jeder fünfte Baum unabhängig von der Gegend da.
- Jede Art hat eigene Härte, Zahl der Stämme und Preise. Das Holz behält seine Art durch die ganze Kette: Hände, Schlitten,
  Rückewagen, Elfen, Polter, LKW, Sägewerk, Bretter, Verkauf.
- Wer auf einen Baum schaut, liest unter dem Fadenkreuz ein Wort: die Art. Mehr Text gibt es nicht.
- Die Stämme haben die Farbe ihrer Rinde, am Boden wie im Stapel.

## Zahlen

Alle in `Balance.TREE_KINDS`, je Art eine Zeile. Härte, Stämme und Stammpreise kommen aus dem Entwurf.

| Art | Härte | Stämme | je Stamm | je Brett | Baum roh | Baum gesägt | Elf fällt in | Gegend ab |
|-----|-------|--------|----------|----------|----------|-------------|--------------|-----------|
| Tanne | 60 | 3 | 5 € | 3 € | 15 € | 36 € | 18 s | Mitte |
| Birke | 90 | 3 | 8 € | 5 € | 24 € | 60 € | 27 s | 72 m |
| Kiefer | 150 | 6 | 6 € | 4 € | 36 € | 96 € | 45 s | 97 m |
| Eiche | 480 | 4 | 25 € | 15 € | 100 € | 240 € | 144 s | 120 m |

Die Brettpreise fehlten im Entwurf. Ohne sie wäre ein gesägter Eichenstamm (12 €) weniger wert als ein roher (25 €).
Sie sind so gewählt, dass Sägen bei jeder Art rund zweieinhalbmal so viel bringt.

Mischung (`Balance.KIND_*`): Grenzen schlängeln sich um bis zu 12 m, je Baum verwischt um bis zu 9 m, 20 % Streubäume.
Unter den Streubäumen sind Eichen selten, sonst wäre der Anfang zu leicht.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_forest_kinds.gd`, `test_wood.gd` oder `test_wood_chain.gd`.

- Kein Baum steht woanders als vorher, nur die Art ist neu. Gefälltes bleibt gefällt.
- Derselbe Startwert gibt dieselben Arten.
- In jeder Gegend ist die Hauptart die häufigste, aber nie die einzige.
- Nach außen steigt der mittlere Wert eines Baums.
- Goldene Bäume sind immer Tannen, wie der Text dazu sagt.
- **Das wertvollste Holz zuerst:** Wo nur ein Teil bewegt oder gesägt wird, geht das teuerste zuerst.
- Beim Umladen, Sägen und Verkaufen geht kein Stamm verloren, und keiner wechselt die Art.
- Holz ohne Angabe ist Tanne. So laden alte Spielstände ohne Umrechnung. Unbekannte Arten oder kaputte Zahlen im
  Spielstand werden zu Tanne.

## Der Zweck jeder Art

Von Hand und mit Elfen ist die Eiche je Sekunde Fällen nicht besser als die anderen, mit der Kettensäge aber fast immer.
Damit man nicht nur das Teuerste fällt, hat Alexandros zwei Dinge gewählt ("ja a und b ganz gut", 22.12.2026):
Aufträge an der Zentrale (`P5-07`) und Holz als Teil des Preises beim Ausbauen (`P5-08`). Beide haben eine eigene Spec
und einen eigenen Commit.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Brettpreise je Art** (siehe oben).
2. **Das wertvollste Holz zuerst**, überall dieselbe Regel, damit es keine Einstellung braucht.
3. **Auch im alten Wald stehen jetzt einzelne andere Arten.** Orte und Stümpfe bleiben.
4. **Name der Art unter dem Fadenkreuz.**
5. **Goldene Bäume bleiben Tannen.**

## Nicht Teil dieser Aufgabe

Der Zweck je Art (`P5-07`, `P5-08`). Riesenbäume (C). Jahreszeiten: Boden und Schneefall bleiben Winter. Die Modelle können schon ohne
Schnee (`LowPoly.WINTER`). Farbe der Bretter nach Art, Aufschlüsselung nach Arten in Anzeige und Schildern.

## Bildrate

Gemessen am 22.12.2026 auf Alexandros' Laptop (Intel Iris Plus, Akku, Vollbild 2256 × 1504, ohne V-Sync), im selben Lauf
abwechselnd nur mit Tannen und mit allen Arten:

| Blick | Nur Tannen | Alle Arten |
|-------|------------|------------|
| Vom äußeren Wald zur Mitte | 22,3 ms je Bild (45 Bilder/s) | 24,6 ms (41) |
| Aus der Ecke über die ganze Welt | 21,6 ms (46) | 25,6 ms (39) |

Laubballen haben mehr Flächen als Tannen und verdecken mehr vom Bild. Mit sechs statt acht Ecken je Ring kosten die neuen
Modelle ein Drittel weniger Dreiecke als im ersten Wurf. Im Fenster (1280 × 720) waren es je nach Blick 64 bis 138 Bilder/s.
Nicht gemessen: mit Elfen und LKW zusammen.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig, alles gelagerte
Holz zählt danach als Tanne. Nur die Mischung ändern: `KIND_*` und `"from"` in `game/data/balance.gd`.

## Fertig, wenn

- [x] Unit-Tests und Rauchtest sind grün
- [x] Kopien echter Spielstände laden, gefällte Bäume bleiben gefällt
- [x] Bildrate gemessen
- [x] Bilder der Gegenden angesehen
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Man merkt, dass man in eine andere Gegend kommt, ohne eine harte Grenze zu sehen
  - [ ] Die Arten sind auch von Weitem zu unterscheiden
