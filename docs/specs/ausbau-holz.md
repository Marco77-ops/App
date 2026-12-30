# Spec: Ausbauen kostet auch Holz

Aufgabe im Plan: `P5-08` · Stand: gebaut · 22.12.2026

## Wozu

Damit man für ein Ziel gezielt eine bestimmte Baumart holt, statt nur Geld zu sammeln.

## Entschieden (Alexandros, 22.12.2026, E31)

Zum Vorschlag "die nächste Stufe kostet zum Beispiel 600 € plus 30 Kiefernstämme": "ja a und b ganz gut".

## So funktioniert es

- Im Laden steht das Holz beim Preis: "600 € + 30 Kiefer". Fehlt etwas, steht da, wie viel schon da ist: "+ 12/30 Kiefer".
- Es zählen die Stämme im Polter, auf dem Rückewagen, auf dem abgestellten Schlitten und in der Hand. Beim Kauf sind sie weg.
- Wer mit genug Geld und genug Holz in den Ring kommt, behält das Holz dafür. Der Rest der Ladung wird verkauft wie immer.
- Ist das Geld für einen Ausbau da, lässt der Holz-LKW das Holz dafür im Polter liegen. Elfen füllen es dann von selbst auf.
- Das nächste Ziel unter dem Kontostand zeigt das Holz mit an.

## Zahlen

In `Balance.BUILDINGS[...]["levels"]` und `Balance.HUT_LEVELS`, Felder `"wood"` und `"wood_count"`.

| Ausbau | Geld wie bisher | Holz dazu |
|--------|-----------------|-----------|
| Zentrale Stufe 2 | 500 € | keins |
| Zentrale Stufe 3 | 2.000 € | 20 Birke |
| Zentrale Stufe 4 | 6.000 € | 30 Eiche |
| Sägewerk Stufe 2 | 600 € | 30 Kiefer |
| Sägewerk Stufe 3 | 2.500 € | 30 Eiche |
| Sägewerk Stufe 4 (seit `P5-03`) | 6.000 € | 30 Birke |
| Polter Stufe 2 | 400 € | 20 Birke |
| Polter Stufe 3 | 1.500 € | 30 Kiefer |

Stufe 2 der Zentrale bleibt ohne Holz, weil es davor oft weder Polter noch Rückewagen gibt. 30 Stämme sind fünf Kiefern oder
acht Eichen und passen auf den großen Schlitten. Zusammen sind es höchstens 80 zurückgelegte Stämme, das kleinste Polter
hat 120 Plätze.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_upgrade_wood.gd`.

- Ohne genug Holz der richtigen Art geht kein Ausbau, auch nicht mit viel Geld. Dann ist auch das Geld nicht weg.
- Bezahlt wird zuerst aus dem Polter, dann vom Rückewagen, vom Schlitten und aus der Hand. Andere Arten bleiben unberührt.
- Bretter zählen nicht.
- Wollen zwei Ausbauten dieselbe Art, legt der LKW nur die größere Menge zurück.
- Reicht Geld oder Holz nicht, wird im Ring alles verkauft. Sonst bliebe Holz an der Hand kleben, das man nicht loswird.
- Schon gekaufte Stufen in alten Spielständen bleiben gekauft.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Alle Mengen und Arten.** Preise in Geld sind unverändert.
2. **Der LKW lässt das Holz für den nächsten Ausbau liegen, sobald das Geld dafür da ist.** Er nimmt sonst immer das
   wertvollste zuerst, und das Polter hätte nie genug beisammen. Legt er es schon vorher zurück, verdient die frische
   Kette im Kettentest (`P4-06`) fünf Minuten lang fast nichts.
3. **Im Ring bleibt das Holz nur in der Ladung, wenn man den Ausbau sofort kaufen kann.**
4. **Neue Gebäude, Werkzeuge und Fahrzeuge kosten weiter nur Geld.** Sie kommen meist vor dem Polter.

## Nicht Teil dieser Aufgabe

Holz von Elfen gezielt nach Art bestellen. Bauen mit Brettern. Holz im LKW mitzählen.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig. Nur abschalten oder
ändern: `"wood"` und `"wood_count"` in `game/data/balance.gd` streichen oder anpassen.

## Fertig, wenn

- [x] Unit-Tests und Rauchtest sind grün, Bilder angesehen
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Man versteht im Laden sofort, welches Holz fehlt
  - [ ] Man weiß, wohin damit (Polter oder mitbringen)
  - [ ] Die Mengen nerven nicht
