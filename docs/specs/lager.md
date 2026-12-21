# Spec: Lager als Puffer (Polter)

Aufgabe im Plan: `P4-04` · Stand: gebaut, Selberspielen steht aus · 21.12.2026

## Wozu

Ein Polter ist ein Holzstapel am Waldrand, an dem Stämme auf die Abfuhr warten. Im Spiel trennt er das
Fällen vom Abfahren: Wer Holz bringt, muss nicht auf den warten, der es holt. Heute sind beide der Spieler
(Schlitten voll machen, ablegen, später alles mit dem Rückewagen holen). Mit den Elfen (`P4-01`) und dem
Holz-LKW (`P4-03`) wird er das Bindeglied der Kette. Dazu bleibt Holz im Polter beim Speichern erhalten,
Stämme am Boden nicht.

## Entschieden (Alexandros, 21.12.2026, E27)

**Polter mit festen Plätzen**, Variante B aus drei Entwürfen (`docs/entwuerfe/phase4-automation/`):
120, 240, 480 Plätze, Ausbau für 400 € und 1.500 €. Ist es voll, wartet, wer Holz bringt.

## So funktioniert es

1. Im Laden steht die Reihe "Polter". "Bauen" schließt den Laden und zeigt den Umriss, wie beim Sägewerk.
2. Am Polter legt **E** alle getragenen Stämme ab. Parkt der Rückewagen daneben, wird auch er entladen.
3. Hat niemand mehr Stämme dabei, holt **E** Stämme heraus, auf den Rückewagen, wenn er daneben parkt und
   Platz hat, sonst in die Hand oder auf den Schlitten.
4. Ein Schild daneben zeigt den Füllstand als Zahl und Balken. Voll heißt: Balken rot und "Voll" davor.
5. Passt beim Ablegen nicht alles hinein, bleibt der Rest beim Spieler, und oben steht "Das Polter ist voll".
6. Im Laden wird das Polter ausgebaut. Die Stützen werden höher, der Stapel darf höher wachsen.

## Zahlen

Alle in `Balance.BUILDINGS["storage"]`.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Plätze je Stufe | 120, 240, 480 | Aus dem Entwurf. 120 sind zwei Ladungen des Rückewagens |
| Ausbau | 400 €, 1.500 € | Aus dem Entwurf |
| Bauen | 600 € | Stand nicht im Entwurf. So viel sind die 120 Stämme wert, die hineinpassen (120 mal 5 €) |
| Abstände | wie beim Sägewerk | |

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Bauen kostet 600 €.** Der Entwurf nennt nur die Preise für den Ausbau. Anders: `cost` in der Balance.
2. **Nur ein Polter.** Wie beim Sägewerk, der Laden zeigt eine Stufenleiter je Gebäude.
3. **Nur Stämme, keine Bretter.** So zeigt es der Entwurf. Bretter lagern im Sägewerk.
4. **E legt erst ab und holt dann.** Eine Taste wie am Sägewerk. Ein halb voller Rückewagen wird deshalb
   erst entladen und mit dem zweiten E voll beladen.
5. **"Nächstes Ziel" schlägt das Polter erst vor, wenn der Rückewagen da ist.** Vorher bringt es wenig und
   stünde mit 600 € vor dem großen Schlitten. Kaufen kann man es jederzeit. Anders: `"goal"` in
   `ShopModel.rows()`.
6. **Der Laden ist etwas dichter.** Eine sechste Reihe passte nicht mehr ins Fenster (1280 mal 720). Die
   Kreise sind etwas kleiner, "Schließen" steht oben neben dem Kontostand.

## Aussehen, Animation, Ton

- Zwei dunkle Stützen links und rechts, dazwischen Rundholz mit hellen Schnittflächen nach vorn.
- Ein gezeigter Stamm steht für fünf echte, ab dem ersten liegt einer da. Der Stapel wächst von unten nach oben.
- Stufe 1 hat zwei Lagen, Stufe 2 vier, Stufe 3 acht (rund drei Meter hoch, wie ein echtes Polter).
- Ton: derselbe dumpfe Schlag wie am Sägewerk.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `game/tests/unit/test_storage.gd`.

- Ein neues Polter hat 120 Plätze, jeder Ausbau so viele, wie in der Balance stehen.
- Ablegen füllt es bis zur Grenze, der Rest bleibt beim Spieler oder auf dem Wagen. Kein Stamm geht verloren.
- Ist es voll, nimmt es nichts an. Nach dem Ausbau passt wieder etwas hinein.
- Holen gibt so viele Stämme, wie da sind und wie der Spieler oder der Wagen Platz hat. Bretter zählen mit.
- Was E tut: ablegen, wenn jemand Stämme hat und Platz ist, sonst holen, wenn etwas da und Platz ist, sonst nichts.
- Ist der Rückewagen voll mit Brettern, gehen Stämme in die Hand.
- Zeit ändert nichts am Inhalt, auch neben einem Sägewerk.
- Am Polter lassen sich keine Bretter holen, am Sägewerk keine Stämme.
- Der Spielstand merkt sich Inhalt und Stufe. Zu viele Stämme werden auf die Plätze der Stufe begrenzt.
- Stehen zwei Gebäude in Reichweite, gilt nur das nähere (Rauchtest).
- Parkt der Rückewagen daneben, gilt E dem, was der Spieler genauer ansieht. Sonst käme man nach dem Beladen
  nicht mehr hinein (Rauchtest). Das gilt jetzt auch am Sägewerk.

## Technik

- Zustand wie beim Sägewerk in `GameState.buildings`, die Stämme stehen in `input`. Wie viel hineinpasst,
  sagt `FactorySim.input_capacity`.
- Was E tut, entscheidet `scripts/storage_model.gd`. `scripts/storage.gd` zeigt nur an.
- `scripts/building.gd` ist neu und enthält, was Sägewerk und Polter gemeinsam haben (Nähe, Hinweis, Taste E,
  Rückewagen daneben). Das nächste Gebäude setzt dort auf.
- **Für Elfen und LKW:** `GameState.deliver_logs` gibt zurück, wie viele Stämme hineinpassten. Bei 0 ist das
  Polter voll, und die Elfen warten. `FactorySim.is_full` sagt es für Lampen und Meldung (`P4-05`).
- `LowPoly._disc` hatte die Ecken falsch herum, Godot zeigte die Flächen nur von innen. Für die Schnittflächen
  im Stapel ist das behoben. Damit haben auch Stümpfe und Felsen einen Deckel und Tannen eine Unterseite.
- Der Spielstand bleibt Version 1. Eine ältere Fassung überspringt das Polter mit einer Warnung.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig, das
Polter und die Stämme darin sind danach weg.

## Nicht Teil dieser Aufgabe

Elfen, die Holz bringen oder warten (`P4-01`). Ein LKW, der es abholt (`P4-03`). Lampe und Meldung bei Stau
(`P4-05`). Mehrere Polter, Versetzen und Abreißen. Der Kran belädt den Wagen nicht von selbst aus dem Polter.
Ein Polter in den fertigen Spielständen des Testmodus.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest baut, legt ab, holt, füllt bis zur Grenze und baut aus
- [x] Bildschirmfoto-Werkzeug hat die Aufnahmen "polter_bauplatz", "polter" und "polter_voll"
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Ablegen und Holen mit E fühlt sich eindeutig an, auch mit dem Rückewagen daneben
  - [ ] Man sieht von Weitem, wie voll das Polter ist
  - [ ] 600 € fühlen sich fair an
