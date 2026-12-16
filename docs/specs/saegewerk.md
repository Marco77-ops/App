# Spec: Sägewerk und Bauen

Aufgaben im Plan: `P3-03`, `P3-04`, `P3-05` · Stand: gebaut, Selberspielen steht aus · 16.12.2026

## Wozu

Stämme bringen 5 €. Das Sägewerk macht aus einem Stamm 4 Bretter für zusammen 12 €.
Damit lohnt sich der erste Schritt zur Fabrik: Der Spieler baut etwas, das für ihn arbeitet.

## Entschieden (Alexandros, 16.12.2026)

- **Rote Sägehütte mit Förderband**, aus drei gezeigten Entwürfen gewählt.
- **Frei platzieren** mit Umriss, keine festen Bauplätze.

## So funktioniert es

1. Im Laden steht unter "Gebäude" das Sägewerk. Ein Klick schließt den Laden und zeigt
   einen Umriss der Hütte zehn Meter vor dem Spieler.
2. Der Umriss ist grün, wo gebaut werden darf, und rot, wo Bäume, die Zentrale oder ein
   anderes Gebäude zu nah sind. Man muss also erst roden.
3. Linksklick baut und zieht den Preis ab. Das Mausrad dreht, Rechtsklick oder Esc bricht ab.
4. Am Sägewerk gibt E die getragenen Stämme ab. Parkt der Rückewagen daneben, wird auch
   er entladen.
5. Das Sägewerk sägt einen Stamm nach dem anderen. Stapel links und rechts zeigen, wie viel
   drin liegt.
6. Hat der Spieler keine Stämme mehr dabei, nimmt E die fertigen Bretter mit, auf den
   Rückewagen, wenn er daneben parkt, sonst in die Hand.
7. Im gelben Ring werden Bretter wie Stämme verkauft.

## Zahlen

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Preis | 800 € | Zwischen großem Schlitten (700 €) und Kettensäge (1.500 €) |
| Ein Stamm ergibt | 4 Bretter | |
| Brettpreis | 3 € | 12 € statt 5 € pro Stamm, das Sägen lohnt sich spürbar |
| Dauer pro Stamm | 4 Sekunden | 60 Stämme vom Rückewagen brauchen 4 Minuten: Zeit für die nächste Fuhre |
| Lager | 60 Stämme, 240 Bretter | Eine Ladung des Rückewagens passt hinein |
| Platz | 4 Bretter wie 1 Stamm | Bretter und Stämme teilen sich Schlitten und Ladefläche |
| Abstände | 5 m zu Bäumen, 12 m zu Gebäuden, 14 m zur Zentrale | |

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `game/tests/unit/test_sawmill.gd`.

- Bauen kostet den Preis. Reicht das Geld nicht, passiert nichts.
- Ein Bauplatz braucht Abstand zu Bäumen, Gebäuden und Zentrale und liegt in der Welt.
- Abgeben füllt das Lager, was nicht hineinpasst, bleibt beim Spieler.
- Sägen braucht Zeit, ein langer Zeitschritt sägt mehrere Stämme.
- Ohne Stämme oder mit vollem Bretterlager steht die Säge.
- Bretter und Stämme teilen sich den Platz, auch auf dem Rückewagen.
- Verkaufen zahlt Stämme und Bretter mit ihrem Preis.
- Der Spielstand merkt sich Gebäude samt Inhalt. Kaputte Einträge werden übersprungen.

## Technik

- Rezept in `Balance.BUILDINGS`, Rechnung in `scripts/sim/factory_sim.gd` ohne Szene,
  Zustand in `GameState.buildings`. `scripts/sawmill.gd` und `scripts/build_mode.gd` zeigen nur an.
- Die Hauptszene lässt die Gebäude viermal pro Sekunde weiterrechnen.
- Der Spielstand bleibt Version 1 mit zusätzlichen Feldern. Ein eigener Autoload `Factory`
  und Version 2 (siehe `docs/ARCHITEKTUR.md`) kommen mit dem zweiten Gebäude.

## Nicht Teil dieser Aufgabe

Mehrere Sägewerke, Abreißen und Versetzen, Upgrades (`P3-07`), sichtbare Bretter in der Hand
und auf dem Rückewagen, eine laufende Säge als Animation.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest baut, gibt ab, lässt sägen und verkauft Bretter
- [x] Bildschirmfoto-Werkzeug hat die Aufnahmen "bauplatz" und "saegewerk"
- [ ] Checkliste zum Selberspielen:
  - [ ] Der Umriss lässt sich gut zielen, und man versteht, warum er rot ist
  - [ ] Abgeben und Mitnehmen mit E fühlt sich eindeutig an
  - [ ] Das Sägewerk lohnt sich spürbar gegenüber dem Verkauf von Stämmen
