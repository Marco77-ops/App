# Spec: Erstes Fahrzeug

Aufgabe im Plan: `P3-02` · Stand: **Entwurf, wartet auf zwei Antworten von Alexandros** · 16.12.2026

## Wozu

Mit dem großen Schlitten trägt der Spieler 30 Stämme, läuft aber immer noch jeden Weg zu Fuß.
Das Fahrzeug löst diesen Engpass: mehr Ladung und schneller am Ziel. Es ist der erste Moment,
in dem sich das Spiel nach Maschine statt nach Muskelkraft anfühlt.

## Offen (gefragt am 16.12.2026)

1. **Welches Fahrzeug zuerst:** Rückewagen mit Kran, Motorschlitten mit Anhänger oder Traktor
   mit Anhänger. Empfehlung: Motorschlitten, der Rückewagen wird das zweite, teurere Fahrzeug.
2. **Wie das Holz aufs Fahrzeug kommt:** A von Hand ablegen, B automatisch beim Vorbeifahren,
   C mit selbst gesteuertem Kran. Empfehlung: B.

Die Spec unten geht von den Empfehlungen aus und wird nach der Antwort angepasst.

## So funktioniert es

1. Im Laden gibt es einen dritten Bereich "Fahrzeuge". Der Spieler kauft das Fahrzeug.
2. Es steht danach neben der Zentrale. Wer davorsteht, sieht "E: Einsteigen".
3. Im Fahrzeug: W und S geben Gas und bremsen, A und D lenken, die Maus schaut sich um.
   Der Blick kommt vom Fahrersitz. E steigt aus, der Spieler steht dann neben dem Fahrzeug.
4. Fährt das Fahrzeug langsam an liegenden Stämmen vorbei, wandern sie auf die Ladefläche,
   bis sie voll ist. Jeder Stamm ist dort zu sehen.
5. Im Verkaufsring lädt E die ganze Ladung ab und verkauft sie.
6. Das Fahrzeug bleibt stehen, wo der Spieler aussteigt, auch nach Speichern und Laden.

## Zahlen (Vorschlag, der Balance-Test rechnet sie nach)

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Preis | 2.500 € | Erstes Ziel nach der Kettensäge (1.500 €), etwa 10 Minuten Arbeit mit ihr |
| Ladung | 60 Stämme | Doppelt so viel wie der große Schlitten, also 20 Bäume pro Fahrt |
| Tempo | 15 m/s | Rennen schafft 9,5 m/s, das Fahrzeug ist also gut anderthalbmal so schnell. Der Wald ist 150 m breit |
| Tempo rückwärts | 4 m/s | Rangieren soll gehen, aber kein Fahrweg sein |
| Einsammeln | im Umkreis von 3 m, unter 4 m/s | Man muss kurz abbremsen, rast also nicht blind durch |

## Aussehen, Animation, Ton

Die drei Entwürfe sind als Bild gezeigt (Klötze im Stil des MVP). Nach der Wahl:
Stämme springen in einem kurzen Bogen auf die Ladefläche (0,3 s), Motor-Ton steigt mit dem
Tempo, Schnee stiebt hinter dem Fahrzeug auf.

## Regeln und Sonderfälle

Jede Zeile hier wird ein Unit-Test.

- Wenn das Geld nicht reicht, wird nichts gekauft und nichts abgezogen.
- Wenn das Fahrzeug schon gekauft ist, kann man es nicht noch einmal kaufen.
- Wenn die Ladefläche voll ist, bleibt ein weiterer Stamm liegen.
- Die Ladung des Fahrzeugs und das, was der Spieler trägt, sind getrennt gezählt.
- Verkaufen im Ring bringt Ladung mal Stammpreis und leert die Ladefläche.
- Verkaufen außerhalb des Rings tut nichts.
- Der Spielstand merkt sich Besitz, Ladung, Ort und Richtung des Fahrzeugs.
- Ein alter Spielstand ohne Fahrzeug lädt weiter und hat dann kein Fahrzeug.
- Einsteigen geht nur aus höchstens 3 m Entfernung und nicht, solange ein Menü offen ist.
- Wer einsteigt, behält, was er trägt. Aufheben von Hand geht im Fahrzeug nicht.

## Technik

- Das Fahrzeug ist ein Eintrag in `game/data/vehicles.gd` und liegt mit Szene und Skript in
  `game/vehicles/` (siehe `docs/ARCHITEKTUR.md`, geht bei O10 und O11 von den Empfehlungen aus).
- Besitz und Ladung sind Zustand und ohne Szene testbar. Fahren ist Darstellung.
- Gefahren wird mit einem einfachen eigenen Fahrmodell (ein Körper, der lenkt und rutscht),
  nicht mit simulierten Rädern. Das ist berechenbar, leicht abzustimmen und reicht für Schnee.
- Der Spielstand bekommt den Bereich `factory.vehicles` und damit Version 2 mit Übernahme
  alter Stände.

## Nicht Teil dieser Aufgabe

Tanken, Schäden, Upgrades fürs Fahrzeug, ein zweites Fahrzeug, Arbeiter, die fahren.
Bäume umfahren oder mit dem Fahrzeug fällen.

## Aufteilung (zu groß für eine Sitzung)

- `P3-02a` Zustand und Regeln: kaufen, laden, verkaufen, Spielstand Version 2, mit Unit-Tests
- `P3-02b` Fahren: einsteigen, lenken, aussteigen, Kamera
- `P3-02c` Laden und Abladen mit sichtbaren Stämmen
- `P3-02d` Modell, Ton, Schnee und Eintrag im Laden

## Fertig, wenn

- [ ] Unit-Tests für alle Regeln sind grün
- [ ] Rauchtest ist erweitert (kaufen, einsteigen, ein Stück fahren, laden, verkaufen) und grün
- [ ] Bildschirmfoto-Werkzeug hat eine Aufnahme "fahrzeug"
- [ ] Checkliste zum Selberspielen:
  - [ ] Fahren fühlt sich direkt an und bleibt nicht an jedem Baum hängen
  - [ ] Eine volle Fahrt ist klar schneller als drei Gänge mit dem großen Schlitten
  - [ ] Nach Laden des Spielstands steht das Fahrzeug, wo es war
