# Spec: Erstes Fahrzeug

Aufgabe im Plan: `P3-02` · Stand: gebaut, Selberspielen steht aus · 16.12.2026

## Wozu

Mit dem großen Schlitten trägt der Spieler 30 Stämme, läuft aber immer noch jeden Weg zu Fuß.
Das Fahrzeug löst diesen Engpass: mehr Ladung und schneller am Ziel. Es ist der erste Moment,
in dem sich das Spiel nach Maschine statt nach Muskelkraft anfühlt.

## Entschieden (Alexandros, 16.12.2026)

1. **Rückewagen mit Kran**, also das, was im echten Wald fährt und was man kennt.
2. **Beladen zuerst von Hand.** Der Kran ist vorerst Zierde und lädt später selbst (`P3-11`).
   Stand 17.12.2026: Der Kran lädt jetzt selbst, von Hand geht es weiterhin. Spec: `docs/specs/kran.md`.

## So funktioniert es

1. Im Laden gibt es einen dritten Bereich "Fahrzeuge". Der Spieler kauft den Rückewagen.
2. Er steht danach links neben der Zentrale.
3. Wer nah davorsteht und hinschaut, sieht einen Hinweis. Trägt der Spieler Stämme, legt E sie
   auf die Ladefläche. Trägt er nichts oder ist die Ladefläche voll, steigt er mit E ein.
4. Im Fahrzeug: W und S geben Gas und bremsen, A und D lenken, die Maus schaut sich um.
   Der Blick kommt vom Fahrersitz. E steigt aus, der Spieler steht dann links neben der Kabine.
5. Fährt der Rückewagen in den gelben Ring, wird die ganze Ladung verkauft.
6. Das Fahrzeug bleibt stehen, wo der Spieler aussteigt, auch nach Speichern und Laden.

## Zahlen (Vorschlag, der Balance-Test rechnet sie nach)

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Preis | 2.500 € | Erstes Ziel nach der Kettensäge (1.500 €), etwa 10 Minuten Arbeit mit ihr |
| Ladung | 60 Stämme | Doppelt so viel wie der große Schlitten, also 20 Bäume pro Fahrt |
| Tempo | 15 m/s | Rennen schafft 9,5 m/s, das Fahrzeug ist also gut anderthalbmal so schnell. Der Wald ist 150 m breit |
| Tempo rückwärts | 4 m/s | Rangieren soll gehen, aber kein Fahrweg sein |

## Aussehen, Animation, Ton

Aus drei gezeigten Entwürfen gewählt: grüner Rückewagen mit sechs Rädern, Kabine, gelben
Rungen und Kran, aus Klötzen im Stil des MVP. Jeder geladene Stamm liegt sichtbar auf der
Ladefläche. Der Motor brummt und wird mit dem Tempo höher, hinter den Rädern stiebt Schnee auf.

## Regeln und Sonderfälle

Jede Zeile hier wird ein Unit-Test.

- Wenn das Geld nicht reicht, wird nichts gekauft und nichts abgezogen.
- Wenn das Fahrzeug schon gekauft ist, kann man es nicht noch einmal kaufen.
- Wenn die Ladefläche voll ist, bleibt ein weiterer Stamm liegen.
- Die Ladung des Fahrzeugs und das, was der Spieler trägt, sind getrennt gezählt.
- Verkaufen im Ring bringt Ladung mal Stammpreis und leert die Ladefläche.
- Der Spielstand merkt sich Besitz, Ladung, Ort und Richtung des Fahrzeugs.
- Ein alter Spielstand ohne Fahrzeug lädt weiter und hat dann kein Fahrzeug.
- Einsteigen und Aufladen gehen nur aus der Nähe mit Blick zum Fahrzeug und nicht, solange ein
  Menü offen ist (im Rauchtest geprüft).
- Wer einsteigt, behält, was er trägt. Aufheben von Hand geht im Fahrzeug nicht.

## Technik

- Zahlen stehen in `Balance.VEHICLE`, Besitz und Ladung in `GameState` und sind ohne Szene
  getestet (`tests/unit/test_vehicle.gd`). `scripts/vehicle.gd` fährt und zeigt nur an.
- Das Modell entsteht im Code wie die übrigen Formen im MVP. Eine eigene Szene und ein eigener
  Ordner kommen, sobald O10 und O11 entschieden sind.
- Gefahren wird mit einem einfachen eigenen Fahrmodell (ein Körper, der beschleunigt, bremst
  und lenkt), nicht mit simulierten Rädern. Das ist berechenbar und leicht abzustimmen.
- Der Spielstand bleibt Version 1 und bekommt drei zusätzliche Felder. Alte Stände laden weiter.
  Der Umbau auf Bereiche (Version 2) kommt mit dem Bausystem `P3-03`.

## Nicht Teil dieser Aufgabe

Tanken, Schäden, Upgrades fürs Fahrzeug, ein zweites Fahrzeug, Arbeiter, die fahren.
Bäume umfahren oder mit dem Fahrzeug fällen.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest ist erweitert (kaufen, aufladen, einsteigen, fahren, verkaufen, aussteigen) und grün
- [x] Bildschirmfoto-Werkzeug hat die Aufnahmen "fahrzeug" und "fahren"
- [ ] Checkliste zum Selberspielen:
  - [ ] Fahren fühlt sich direkt an und bleibt nicht an jedem Baum hängen
  - [ ] Eine volle Fahrt ist klar schneller als drei Gänge mit dem großen Schlitten
  - [ ] Nach Laden des Spielstands steht das Fahrzeug, wo es war
