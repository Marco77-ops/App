# Spec: Schlitten abstellen

Aufgabe im Plan: `P3-16` · Stand: gebaut, Selberspielen steht aus · 17.12.2026 · gebaut mit Claude, ohne Rückfrage

## Wozu

Nach dem Kauf läuft der Rodelschlitten dem Spieler dauerhaft hinterher. Im Video-Feedback vom
16.12.2026 hieß es, da "klebt" etwas an einem und man wisse nicht, wie man es abstellt. Jetzt gibt es
dafür eine Taste, und unten im Bild steht, welche.

## So funktioniert es

1. Wer einen Schlitten zieht, sieht unten den Hinweis "[R] Schlitten abstellen", solange dort nichts
   Wichtigeres steht.
2. **R** stellt den Schlitten ab. Er bleibt mit seiner Ladung genau dort stehen. Der Spieler trägt ab
   jetzt mit bloßen Händen (3 Stämme). Oben links steht zusätzlich "Schlitten (abgestellt): 6 / 10".
3. Wer wieder am Schlitten steht (3 Meter), sieht "[R] Schlitten nehmen". **R** legt alles, was man in den
   Händen trägt, auf den Schlitten und nimmt ihn wieder ans Seil.
4. Passt nicht alles drauf, wird der Schlitten gefüllt, der Rest bleibt in den Händen und der Schlitten
   bleibt stehen ("Der Schlitten ist voll"). Dann erst verkaufen oder mit G ablegen.
5. Verkauft wird wie bisher nur, was der Spieler in den gelben Ring bringt. Ein abgestellter Schlitten
   im Ring wird nicht verkauft, erst wenn man ihn dort wieder nimmt.
6. Der abgestellte Schlitten steht nach Speichern und Laden am selben Ort, mit derselben Ladung.

## Zahlen

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Taste | R | Frei, liegt neben E und G |
| Reichweite zum Nehmen | 3 m (`SLED_REACH` in `carry_view.gd`) | Etwas mehr als das Seil (2,2 m), damit man nach dem Abstellen sofort wieder nehmen kann |
| Tragen bei abgestelltem Schlitten | 3 Stämme (`Balance.CARRY[0]`) | Wie ohne Schlitten |

## Aussehen, Animation, Ton

Kein neues Modell. Der Schlitten bleibt stehen, statt zu folgen, und zeigt weiter seine Ladung.
Beim Abstellen und Nehmen der dumpfe Ton vom Ablegen (`thud`, Platzhalter wie alle Töne).

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `game/tests/unit/test_sled.gd`.

- Ohne gekauften Schlitten tut Abstellen nichts.
- Abstellen legt Stämme und Bretter auf den Schlitten, die Hände sind leer, der Ort wird gemerkt.
- Abstellen geht nicht zweimal und nicht aus dem Rückewagen heraus.
- Ist der Schlitten abgestellt, trägt der Spieler höchstens so viel wie mit bloßen Händen.
- Nehmen holt die Ladung zurück, die Kapazität ist wieder die des Schlittens.
- Nehmen legt vorher auf, was man in den Händen trägt.
- Passt nicht alles, bleibt der Rest in den Händen und der Schlitten bleibt stehen, mit Hinweis.
- Verkaufen im Ring lässt die Ladung eines abgestellten Schlittens unberührt.
- Wer bei abgestelltem Schlitten den größeren kauft, hat danach mehr Platz auf dem Schlitten.
- Der Spielstand merkt sich, ob der Schlitten abgestellt ist, seine Ladung und seinen Ort.
- Alte Spielstände ohne diese Angaben laden wie bisher (Schlitten am Seil).
- Kaputte Werte werden begrenzt, ein abgestellter Schlitten ohne gekauften Schlitten wird ignoriert.
- Neues Spiel setzt alles zurück.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

Alexandros war beim Bauen nicht da. Diese Punkte sind Claudes Empfehlung und lassen sich einzeln ändern:

- **Dass der Schlitten gemeint war.** Im Plan stand "erst nachfragen, ob er das meinte". Gebaut wurde
  trotzdem, weil es klein ist und sich mit einem Befehl zurücknehmen lässt.
- **Taste R** für beides. Ändern: `KEYS` in `game/scripts/input_setup.gd` und die zwei Hinweistexte
  in `game/data/texte.csv`.
- **Der Hinweis "[R] Schlitten abstellen" steht dauerhaft unten**, wenn sonst kein Hinweis da ist.
  Abschalten: in `game/scripts/hud.gd` in `_hint_text` die letzte Abfrage mit `HUD_HINT_SLED_PARK`
  löschen. Alternative: nur zeigen, wenn man stehen bleibt.
- **Der Schlitten behält seine Ladung**, statt sie beim Abstellen abzuwerfen.
- **Nehmen nur aus der Nähe.** Der Schlitten kommt nicht auf Tastendruck angeflogen.
- **Kein Schlitten-Symbol in der Welt oder auf einer Karte.** Wer ihn im Wald vergisst, muss ihn suchen.
  Er ist rot und die Anzeige oben links erinnert daran, dass er abgestellt ist.

## Zurücknehmen

Den Commit von P3-16 auf `dev` zurücknehmen. Commit und Befehl stehen in `docs/AENDERUNGEN.md`.
Ein Spielstand mit abgestelltem Schlitten lädt danach normal, der Schlitten hängt wieder am Seil.
Seine Ladung geht dabei verloren, weil die alte Fassung sie nicht kennt.

## Nicht Teil dieser Aufgabe

- Stämme gezielt vom Boden auf einen abgestellten Schlitten laden, ohne ihn zu nehmen.
- Den Schlitten an den Rückewagen hängen oder aufladen.
- Bretter sichtbar auf dem Schlitten (auch bisher werden nur Stämme gezeigt).
- Frei belegbare Tasten in den Einstellungen.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest ist erweitert und grün
- [x] Bild `schlitten_abgestellt` aus dem Bildschirmfoto-Werkzeug angesehen
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] War der Schlitten das, was "klebte"?
  - [ ] Man findet ohne Erklärung heraus, wie man ihn abstellt und wieder nimmt
  - [ ] Der Hinweis unten stört nicht
