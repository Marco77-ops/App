# Spec: Holz-LKW mit festem Ladeplatz

Aufgabe im Plan: `P4-03` · Stand: gebaut, Selberspielen steht aus · 21.12.2026

## Wozu

Der erste Teil der Kette, der ohne den Spieler läuft: Der LKW bringt Holz zum Sägewerk und verkauft die
Bretter. Der Spieler (später die Elfen aus `P4-01`) muss nur noch Holz an den Ladeplatz schaffen.

## Entschieden (Alexandros, 21.12.2026, E26)

**Ein Ladeplatz**, Variante A aus drei Entwürfen (`docs/entwuerfe/phase4-automation/`): Der Spieler stellt ein
Schild auf, der LKW fährt fest Ladeplatz, Sägewerk, Zentrale. Die einzige Entscheidung ist, wo das Schild steht.
Es lässt sich versetzen. Eine Fuhre sind 60 Stämme, daraus werden 240 Bretter für 720 €.

## So funktioniert es

1. Im Laden steht in der Reihe "Transport" hinter dem Rückewagen der Holz-LKW. Der Kauf schließt den Laden und
   zeigt den Umriss des Ladeplatzes, wie bei einem Gebäude. Bezahlt wird beim Aufstellen.
2. Der LKW kommt von der Zentrale angefahren und lädt: Stämme, die am Ladeplatz am Boden liegen, und Stämme
   aus dem Polter, wenn es nah genug steht.
3. Ist er voll, fährt er los. Kommt nichts mehr nach, fährt er nach zehn Sekunden auch halb leer.
4. Am Sägewerk lädt er Stämme ab und nimmt fertige Bretter mit. Ist das Sägewerk voll, wartet er, bis alles
   abgeladen ist.
5. An der Zentrale verkauft er die Bretter. Das Geld kommt als Zahltag, egal wo der Spieler gerade ist.
6. **E** am Schild versetzt den Ladeplatz, das kostet nichts.

## Zahlen

Alle in `Balance.TRUCK`.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Preis | 3.500 € | Stand nicht im Entwurf. Rund fünf volle Fuhren, teurer als der Rückewagen (2.500 €) |
| Ladung | 60 Stämme und 240 Bretter | Aus dem Entwurf. Vorn liegen Stämme, hinten Bretter |
| Tempo | 7 m/s | Etwa so schnell wie der Spieler läuft (6 m/s), halb so schnell wie der Rückewagen |
| Laden | 0,5 s je Stamm | Wie der Kran am Rückewagen |
| Abladen am Sägewerk | 0,25 s je Stamm, dabei bis zu 4 Bretter zurück | 60 Stämme in 15 s |
| Verkaufen | 2 s | |
| Geduld am Ladeplatz | 10 s | |
| Polter in Reichweite | 18 m | Mit Abstand zum Polter bleibt ein breiter Streifen zum Aufstellen |
| Stämme am Boden | 8 m um den Ladeplatz | Etwas mehr als der Kran am Rückewagen (7 m) |

Gerechnet: Mit rund 60 m vom Ladeplatz zur Zentrale, voller Ladung und freiem Sägewerk dauert eine Runde
77 Sekunden (Entwurf: 70 bis 85). Danach bestimmt das Sägewerk das Tempo: 60 Stämme brauchen auf Stufe 1
240 Sekunden, auf Stufe 3 noch 90. Der Ausbau lohnt sich also erst mit dem LKW richtig.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **3.500 €**, und der LKW kommt im Laden erst nach dem Rückewagen. So passt er ohne neue Reihe in den Laden,
   der mit sechs Reihen voll ist. Anders: `cost` in der Balance.
2. **Der Ladeplatz hat kein eigenes Lager.** Geladen wird aus dem Polter in der Nähe und vom Boden. So bleibt
   das Polter der Puffer (E27), und der LKW nützt auch ohne Polter etwas.
3. **Stämme und Bretter haben auf dem LKW getrennten Platz.** Bei gemeinsamem Platz gäbe es einen Stillstand:
   LKW voll Stämme, Sägewerk voll, und keiner kann dem anderen etwas abnehmen.
4. **Ohne Sägewerk** fährt der LKW direkt zur Zentrale und verkauft die Stämme.
5. **Er fährt um Bäume, Felsen und Gebäude herum**, statt eine freie Schneise zu verlangen.
6. **Steht der Spieler im Weg, wartet er**, seit `P4-06` höchstens drei Sekunden, dann fährt er um ihn herum
   (`erste-kette.md`). Um einen geparkten Rückewagen fährt er sofort herum.
7. **Versetzen ist gratis.** Der Wald weicht zurück, der Ladeplatz soll ohne Strafe folgen.
8. **Er wendet auf der Stelle.** Echtes Rangieren ist viel Technik für wenig Spiel.

## Aussehen, Animation, Ton

- LKW nach echtem Vorbild: rotes Fahrerhaus, Kran dahinter, Rungen für die Stämme, hinten Platz für Bretter.
- Beim Laden schwebt jeder Stamm in einem Bogen auf die Ladefläche. Stämme und Bretter stapeln sich sichtbar.
- Ladeplatz: gelbes Schild, von beiden Seiten lesbar, davor eine Fläche aus festgefahrenem Schnee. Unter
  "Ladeplatz" steht nur, was der LKW tut: "Wartet auf Holz", "34 / 60" oder "LKW unterwegs".
- Beim Aufstellen steht auf dem Schild, ob ein Polter nah genug ist.
- Motor nur in der Nähe zu hören, beim Laden derselbe dumpfe Schlag wie am Polter.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_truck.gd` oder `test_truck_route.gd`.

- Aufstellen kostet den Preis einmal, ohne Geld passiert nichts, Versetzen ist gratis.
- Der Ladeplatz braucht Abstand zu Bäumen, Gebäuden und Zentrale.
- Geladen wird bis 60, vom Boden zuerst, sonst aus dem Polter. Ein Polter außer Reichweite zählt nicht.
- Voll fährt er sofort los, mit etwas Ladung nach der Geduld, ganz leer gar nicht. Ausnahme: Liegen im
  Sägewerk fertige Bretter, holt er sie.
- Am Sägewerk geht kein Stamm verloren. Ist es voll, wartet er und lädt ab, sobald Platz wird.
- Ein Sägewerk, das wegen voller Bretter steht, kommt durch den LKW wieder in Gang.
- Steht es trotzdem und der LKW hat keinen Platz mehr für Bretter, fährt er weiter und behält die Stämme.
- Verkauft wird mit dem Preis der Zentrale. Stämme verkauft er nur, wenn es kein Sägewerk gibt.
- Nach der Zentrale geht es zurück zum Ladeplatz.
- Wird der Ladeplatz versetzt, fährt der LKW den neuen an.
- Die Strecke hält Abstand zu Hindernissen. Ist das Ziel verstellt, endet sie so nah wie möglich.
- Der Spielstand merkt sich Ladeplatz, Ladung, Ort und Halt. Ein kaputter Eintrag heißt: kein LKW, mit Warnung.

## Technik

- `scripts/sim/truck_sim.gd`: Regeln der Runde, reine Rechnung. Zustand in `GameState.truck` (leer heißt: keiner).
- `scripts/sim/truck_route.gd`: Strecke zwischen zwei Punkten mit Godots `AStarGrid2D` auf einem Raster von 1 m,
  danach begradigt und an den Ecken abgerundet.
- `scripts/truck.gd` und `scripts/loading_spot.gd` zeigen an. Der LKW sammelt die Hindernisse aus der Welt ein.
- **Für `P4-05`:** `GameState.truck["idle"]` zählt die Sekunden, die der LKW ohne Arbeit an einem Halt steht,
  `truck["stop"]` sagt, wo.
- Spielstand bleibt Version 1. Eine ältere Fassung überliest den LKW.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig, der LKW
samt Ladung ist danach weg.

## Nicht Teil dieser Aufgabe

Elfen, die Holz bringen (`P4-01`). Lampe und Meldung bei Stau (`P4-05`). Fahrplan mit wählbaren Halten
(Variante B). Mehrere LKW, Ausbaustufen, Anhänger. Selbst fahren oder mitfahren. Ein LKW in den fertigen
Spielständen des Testmodus.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest kauft den LKW, stellt den Ladeplatz auf und fährt eine ganze Runde
- [x] Bildschirmfoto-Werkzeug hat "ladeplatz_bauplatz", "lkw_laedt", "lkw_saegewerk" und "lkw_unterwegs"
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Man versteht ohne Erklärung, wo der Ladeplatz hinmuss
  - [ ] Der LKW stört nicht beim Laufen und Fällen
  - [ ] 3.500 € und das Tempo der Runde fühlen sich gut an
