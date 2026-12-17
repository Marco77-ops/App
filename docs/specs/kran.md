# Spec: Kran lädt selbst auf

Aufgabe im Plan: `P3-11` · Stand: gebaut, Selberspielen steht aus · 17.12.2026

## Wozu

Der Rückewagen fasst 60 Stämme, von Hand passen aber nur 3 bis 30 auf einmal in die Arme oder auf den
Schlitten. Wer ihn füllen will, läuft also mehrmals hin und her. Der Kran war bisher Zierde. Jetzt nimmt
er dem Spieler genau diese Laufwege ab: hinstellen, fällen, der Kran sammelt ein.

Entschieden war schon (Alexandros, 16.12.2026, siehe `docs/specs/fahrzeug.md`): Beladen zuerst von
Hand, der Kran lädt später selbst. Das ist dieses "später".

## So funktioniert es

1. Steht der Rückewagen, greift sich der Kran den nächsten Stamm, der im Umkreis am Boden liegt.
2. Der Ausleger schwenkt hin, der Stamm schwebt in einem Bogen auf die Ladefläche und landet dort
   mit einem dumpfen Ton. Dann kommt der nächste.
3. Das geht, egal ob der Spieler im Fahrzeug sitzt oder daneben Bäume fällt.
4. Fährt der Rückewagen, ruht der Kran. Ein Stamm, der schon in der Luft ist, kommt noch an.
5. Ist die Ladefläche voll, bleibt der Rest liegen.
6. Von Hand aufladen mit E geht weiter wie bisher.

## Zahlen

Alle in `Balance.VEHICLE`.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Reichweite `crane_reach` | 7 m | Etwa so weit, wie ein gefällter Baum fällt. Wer neben den Baum fährt, bekommt alle drei Stämme |
| Dauer je Stamm `crane_seconds` | 0,5 s | Ein Baum ist in 1,5 s verladen. Die Kettensäge braucht für den nächsten samt Weg und Umfallen länger, der Kran kommt also hinterher. Eine volle Ladung dauert 30 s |
| Stillstand `crane_max_speed` | bis 0,5 m/s | Ausrollen zählt als Stehen, Fahren nicht |

## Ohne Rückfrage entschieden, leicht zurückzunehmen

Alexandros war nicht erreichbar. Jede Zeile lässt sich einzeln ändern.

1. **Der Kran arbeitet von selbst, ohne Taste.** So steht es im Plan ("lädt selbst auf"), und es braucht
   keinen neuen Hinweis im Bild. Anders: eine Taste zum Ein- und Ausschalten, dann in `vehicle.gd`
   in `_work_crane` zusätzlich einen Schalter abfragen.
2. **Er arbeitet auch, wenn der Spieler ausgestiegen ist.** Das ist der eigentliche Nutzen: fällen,
   während der Kran sammelt. Anders: in `_work_crane` zusätzlich `GameState.driving` verlangen.
3. **Nur im Stand.** Sonst würde eine Fahrt durch den Wald alles aufsaugen, und das Hinstellen wäre
   keine Entscheidung mehr. Anders: `crane_max_speed` in `Balance.VEHICLE` hochsetzen.
4. **Er nimmt jeden Stamm in Reichweite, auch einen, den der Spieler mit G abgelegt hat.** Eine
   Ausnahme wäre schwer zu erklären. Wer Stämme neben dem Rückewagen liegen lassen will, kann das
   also nicht. Anders: in `_nearest_log` Stämme mit `pickup_locked` überspringen.
5. **7 m, 0,5 s je Stamm.** Geschätzt, nicht gespielt. Fühlt es sich zu mächtig oder zu träge an, sind
   das zwei Zahlen in `Balance.VEHICLE`.
6. **Nur Stämme, keine Bretter.** Bretter liegen nie am Boden, sie kommen aus dem Sägewerk direkt in
   die Hand oder auf den Wagen.

## Aussehen, Animation, Ton

- Der Ausleger samt Greifer dreht sich um die Kransäule zum Stamm und mit ihm zurück über die Ladung.
- Der Stamm schwebt in einem Bogen, dreht sich dabei längs zur Ladefläche und wird etwas kleiner,
  bis er so groß ist wie die Stämme im Stapel.
- Der Stapel wächst erst, wenn der Stamm gelandet ist. Gezählt ist er schon beim Greifen, damit beim
  Speichern mitten im Flug nichts verloren geht.
- Ton: derselbe dumpfe Schlag wie beim Aufladen von Hand, etwas leiser.

## Regeln und Sonderfälle

Jede Zeile hier wird ein Test.

- Ohne Rückewagen lädt der Kran nichts.
- Ist die Ladefläche voll, lädt der Kran nichts. Bretter auf dem Wagen zählen dabei mit.
- Ein Kranzug legt genau einen Stamm auf die Ladefläche und meldet die Änderung.
- Fährt der Rückewagen schneller als `crane_max_speed`, darf der Kran nicht arbeiten, vorwärts wie
  rückwärts.
- Ein Stamm in Reichweite wird geladen und verschwindet vom Boden (Rauchtest).
- Ein Stamm außerhalb der Reichweite bleibt liegen (Rauchtest).
- Bei vollem Wagen bleibt auch ein Stamm in Reichweite liegen (Rauchtest).

## Technik

- Regeln in `GameState`: `crane_can_work(speed)` und `crane_load()`, ohne Szene getestet in
  `tests/unit/test_vehicle.gd`.
- `scripts/vehicle.gd` sucht den nächsten Stamm, lässt ihn fliegen und dreht den Ausleger. Der echte
  Stamm am Boden verschwindet beim Greifen, in der Luft ist nur ein Bild davon unterwegs. So kann ihn
  der Spieler nicht gleichzeitig aufheben, und die Physik schiebt nichts herum.
- Gesucht wird nur, wenn der Kran nichts zu tun hat, und dann alle 0,25 s statt in jedem Bild.
- Der Spielstand ändert sich nicht.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Der Kran ist danach wieder
Zierde, Spielstände bleiben gültig.

Nur abschalten, ohne den Code zu entfernen: `crane_reach` in `Balance.VEHICLE` auf 0 setzen.

## Nicht Teil dieser Aufgabe

Den Kran selbst steuern. Seil oder Greifer, die bis zum Boden ausfahren. Abladen mit dem Kran, etwa
am Sägewerk. Ein Schalter für den Kran. Ein eigener Kran-Ton. Bäume mit dem Kran fällen.

## Fertig, wenn

- [x] Unit-Tests für die Regeln sind grün
- [x] Rauchtest ist erweitert (Stamm in Reichweite, außerhalb, voller Wagen) und grün
- [x] Bildschirmfoto-Werkzeug hat die Aufnahme "kran"
- [ ] Checkliste zum Selberspielen:
  - [ ] Neben einen Baum fahren, aussteigen, fällen: Die Stämme landen von selbst auf dem Wagen
  - [ ] Reichweite und Tempo fühlen sich nach Hilfe an, nicht nach Zauberei
  - [ ] Der Ton nervt bei 60 Stämmen hintereinander nicht
