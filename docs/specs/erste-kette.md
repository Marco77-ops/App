# Spec: Die erste Kette läuft ohne Zutun

Aufgabe im Plan: `P4-06` · Stand: gebaut, Selberspielen steht aus · 22.12.2026

## Wozu

Elfen, Polter, Holz-LKW und Sägewerk gibt es schon einzeln. Hier geht es darum, dass sie zusammen laufen: Der Spieler
schaut fünf Minuten zu, und das Geld steigt, auch nach Abzug des Lohns.

## So funktioniert es

1. Elfen fällen im Revier und tragen das Holz ins Polter. Der LKW bringt es zum Sägewerk und verkauft die Bretter.
2. Steht der Spieler dem LKW im Weg, bremst der LKW und wartet drei Sekunden. Geht der Spieler nicht weg, fährt der
   LKW um ihn herum. Das gilt auch, wenn der Spieler im Rückewagen sitzt.
3. Gibt es keinen Weg um ihn herum, sucht der LKW alle drei Sekunden neu. Nach zehn Sekunden wird seine Lampe rot, und
   es kommt die Meldung "Der Holz-LKW steht, Du stehst im Weg".

## Was der Test gefunden hat

**Behoben:** Der LKW blieb für immer stehen, sobald der Spieler auf seiner Strecke stand, zum Beispiel an der Zentrale.
Seine Lampe zeigte dabei Grün, und eine Meldung gab es nicht. Nach drei Minuten fehlte das Geld für den Lohn, dann
machten auch die Elfen Pause.

**Danach behoben:** Mit 0 € und der Fahne ganz außen blieb die Kette in einem von fünf Läufen für immer in der Pause
stehen. Dort stehen Eichen, an denen ein Elf 144 s fällt, der erste Lohn war aber nach 60 s fällig. Jetzt läuft die
Lohnuhr erst, wenn die Elfen Holz für ihren ersten Lohn abgeliefert haben. Nur "nach dem ersten Holz" reichte nicht:
In einem von zehn Läufen kam zuerst eine einzelne Tanne an, die 36 € brachte, und vier Elfen kosten 40 €.

**Bleibt so:** Fehlt später einmal das Geld, machen alle Pause (E29). Dann hilft das Holz, das schon unterwegs ist, oder
der Spieler verkauft selbst etwas. Die Meldung "Kein Geld für den Lohn" sagt das.

## Messungen

Im Zeitraffer in der echten Welt mit allen Baumarten (`P5-05`). Sägewerk auf Stufe 2, wenn nichts anderes dasteht.
Alle Beträge nach Lohn.

| Aufbau | Dauer | Ergebnis |
|--------|-------|----------|
| Kettentest: 4 Elfen, Spieler steht dem LKW im Weg | 5 min | 100 € auf 496 € bis 596 €, 160 € Lohn, 4 bis 5 Verkäufe |
| Ähnlicher Aufbau von acht Plätzen aus, dreimal davon im Rückewagen | 5 min | 100 € auf 596 € bis 696 € |
| 4 Elfen, Revier mit 24 Bäumen, niemand versetzt die Fahne | 10 min | Nach gut 8 min ist das Revier leer |
| 12 Elfen, Sägewerk Stufe 3, Fahnen werden nachgesetzt | 20 min | 0 € auf 5.520 € |
| 12 Elfen im äußeren Wald, Fahnen werden nachgesetzt | 20 min | 0 € auf 4.488 € |
| 4 Elfen, Revier rund 95 m vom Polter | 10 min | 0 € auf 676 € |
| 4 Elfen bei den Eichen, 20 verschiedene Welten, neue Lohnuhr | 10 min | 0 € auf 448 € bis 1.676 €, keine bleibt hängen |
| 12 Elfen, Sägewerk Stufe 1 | 20 min | 0 € auf 3.468 €, das Sägewerk kommt nicht nach, und das Polter füllt sich |

**Daraus folgt:**

- **Fünf Minuten klappen, wenn im Revier genug steht.** Vier Elfen fällen in der Zeit rund 20 Bäume. Wie viele es sind,
  steht an der Fahne. Danach muss der Spieler die Fahne versetzen, die Meldung dazu gibt es seit `P4-01`.
- **Ein versetzbares Polter ist für `P4-06` nicht nötig.** Auch mit weiten Wegen steigt das Geld, nur langsamer.

## Zahlen

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Warten auf den Spieler | 3 s (`detour_seconds` in `Balance.TRUCK`) | Wer nur vorbeiläuft, wird vorgelassen |
| Rote Lampe | 10 s | Dieselbe Geduld wie am Ladeplatz |

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Umfahren statt nur warten.** Das ändert Punkt 6 in `holz-lkw.md`, der auch ohne Rückfrage entstanden war.
2. **Drei Sekunden Wartezeit.**
3. **Die neue Meldung "Du stehst im Weg".** Sie kommt nur, wenn es keinen Weg um den Spieler herum gibt.
4. **Der Prüfbefehl hat eine vierte Stufe**, den Kettentest. Er dauert etwa 15 bis 40 Sekunden länger.
5. **Die Lohnuhr startet erst mit dem ersten verdienten Lohn.** Regeln dazu in `elfenhuette.md`, eigener Commit.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_truck.gd` oder `test_flow_status.gd`, der ganze Ablauf steht in `chain_test.gd`.

- Der LKW zählt, wie lange ihm jemand im Weg steht. Ist der Weg frei, fängt die Zeit von vorn an.
- Er erkennt, ob seine neue Strecke am Spieler vorbeiführt, auch hinter einer Ecke.
- Wartet er unterwegs, ist seine Lampe gelb, nach zehn Sekunden rot mit Meldung.

## Nicht Teil dieser Aufgabe

Versetzbares Polter. Fahnen, die von selbst weiterwandern. Neue Preise, Löhne oder eine andere
Regel für die Pause, wenn später das Geld ausgeht.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände sind nicht betroffen.

## Fertig, wenn

- [x] Kettentest: Fünf Minuten zuschauen, das Geld steigt trotz Lohn, keiner macht Pause
- [x] Unit-Tests und Rauchtest sind grün
- [x] Umfahren und Meldung im Spielfenster angesehen
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Fünf Minuten zuschauen macht Spaß und wirkt nicht wie Stillstand
  - [ ] Der LKW weicht so aus, dass man sich nicht erschreckt
