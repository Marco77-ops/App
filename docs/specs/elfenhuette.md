# Spec: Elfen-Hütte, Einstellen und Lohn

Aufgabe im Plan: `P4-02` · Stand: gebaut, Selberspielen steht aus · 21.12.2026

## Wozu

Der Spieler holt sich Hilfe. Er baut eine Hütte, stellt Elfen ein und zahlt ihnen Lohn. Damit gibt es zum
ersten Mal laufende Kosten. Was die Elfen arbeiten, steht in `elfen.md` (`P4-01`).

## Vorgabe (Alexandros, 21.12.2026, E29)

- Man baut Hütten für die Elfen. Das Bauen allein bringt keinen Elf, man stellt jeden einzeln für einen
  bestimmten Preis ein.
- Elfen bekommen einen festen Lohn.
- Fehlt das Geld, machen sie Pause. Keiner kündigt. (Vorschlag von Claude, Alexandros: "joa ist ok denk ich")
- Aussehen: der Forst-Elf (E25).

**O12 ist damit nicht entschieden.** Marco und Emre haben sich noch nicht eingetragen. Deshalb ist alles in
einem Commit und lässt sich als Ganzes zurücknehmen.

## So funktioniert es

1. Im Laden steht die Reihe "Elfenhütte" mit drei Hütten. Der Kauf schließt den Laden und zeigt den Umriss,
   wie bei jedem Gebäude. Bezahlt wird beim Bauen.
2. Jede Hütte hat vier Plätze und ist nach dem Bauen leer.
3. An der Hütte stellt **E** einen Elf ein. Der Preis steht im Hinweis. Ist die Hütte voll, versetzt **E** dort die Fahne (`P4-01`).
4. Elfen ohne Arbeit stehen vor ihrer Hütte. Das Schild zeigt, wie viele es sind und was sie pro Minute kosten.
5. Einmal pro Minute ist Zahltag für alle Elfen zusammen. Neben dem Kontostand steigt kurz der Betrag auf.
   Die Uhr dafür läuft erst, wenn die Elfen Holz für ihren ersten Lohn abgeliefert haben.
6. Reicht das Geld nicht für alle, machen alle Pause: Sie sitzen auf dem Baumstamm, die Lampe der Hütte wird
   rot, und die Meldung sagt, warum. Sobald der Betrag auf dem Konto ist, wird er abgezogen, und es geht weiter.

## Zahlen (Vorschlag, alle in `Balance`)

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Hütte | 1.000 € (`BUILDINGS["elf_hut"]`) | Zwischen Sägewerk (800 €) und Rückewagen (2.500 €) |
| Plätze je Hütte | 4 | Aus dem Entwurf für die Unterkunft |
| Hütten höchstens | 3 | Zwölf Elfen reichen für diese Weltgröße |
| Elf einstellen | 300 € (`ELF["cost"]`) | Zwanzig Bäume von Hand, eine volle Hütte kostet zusammen 2.200 € |
| Lohn | 10 € je Elf und Minute (`ELF["wage"]`) | Zwei Stämme. Im Entwurf bringt ein Elf 14 bis 26 € je Minute ein |
| Zahltag | alle 60 s (`ELF["payday"]`) | Selten genug, dass es nicht nervt |

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Alle Preise und der Lohn.** Alexandros hat keine genannt.
2. **Eingestellt wird an der Hütte mit E, ohne Menü.** So sieht man sofort, wer dazukommt.
3. **Der Laden legt "Transport" und "Fahrzeuge" in eine Reihe.** Er war mit sechs Reihen voll. Zwischen den
   Schlitten und den Fahrzeugen ist eine Lücke statt eines Strichs, weil man den Rückewagen auch ohne Schlitten
   kaufen kann. Preise und Reihenfolge der Käufe bleiben gleich.
4. **Alle oder keiner:** Reicht das Geld nur für einen Teil, machen trotzdem alle Pause. Das versteht man ohne
   Erklärung, und es braucht keine Regel, wer zuerst Geld bekommt.
5. **Während der Pause läuft keine Uhr.** Schulden sammeln sich nicht an, offen ist immer nur ein Zahltag.
6. **Die Hütte war kein "Nächstes Ziel"**, solange Elfen nichts taten. Seit `P4-01` schlägt das Spiel sie vor.
7. **Entlassen geht nicht.** Falls das gewünscht ist, eigene kleine Aufgabe.
8. **Der erste Lohn kommt erst nach dem ersten Holz** (22.12.2026, mit `P4-06`). Die Uhr startet, wenn das abgelieferte
   Holz zum Preis der Stämme so viel wert ist wie ein Zahltag für alle Elfen. Vorher startete sie beim Einstellen.
   Höhe des Lohns und Pause sind gleich geblieben. Warum: `erste-kette.md`.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_crew.gd`.

- Eine neue Hütte ist leer. Einstellen zieht den Preis ab und belegt einen Platz.
- Kein Einstellen ohne Geld, ohne Platz oder an einem anderen Gebäude.
- Ohne Elfen läuft keine Uhr. Sie startet mit einer vollen Minute, sobald das erste Holz den Lohn aller Elfen deckt.
  Lieferungen zählen zusammen, wertvolles Holz zählt mehr, und was nicht mehr ins Polter passt, zählt nicht.
- Läuft die Uhr einmal, halten neue Elfen sie nicht mehr an.
- Am Zahltag zahlt der Spieler für alle Elfen in allen Hütten. Der Kontostand wird nie negativ.
- Genau passendes Geld reicht.
- Fehlt Geld, bleibt es auf dem Konto, alle machen Pause, und kein Elf verschwindet.
- Ist der Betrag wieder da, wird er einmal abgezogen, und die nächste volle Minute beginnt.
- Im Hauptmenü läuft keine Uhr, sonst kostete das Nachdenken dort Lohn.
- Elfen, Uhr und Pause stehen im Spielstand. Ein alter Spielstand ohne Elfen lädt wie bisher, zu viele Elfen
  werden auf die Plätze gekürzt. In einem alten Spielstand mit Elfen läuft die Uhr weiter wie vorher.
- Mehr als drei Hütten lassen sich nicht bauen.

## Technik

- `scripts/sim/crew.gd` rechnet Elfen, Plätze und Lohn zusammen, ohne Szenen. `GameState` hält den Zustand:
  `"elves"` je Hütte im Eintrag des Gebäudes, dazu `wage_left`, `elves_paused`, `wages_started` und `first_wood`.
- `scripts/elf_hut.gd` ist das Gebäude, `scripts/elf_view.gd` die Figur.
- Seit `P4-01` bewegt `scripts/elf_crew.gd` die Elfen. Sie arbeiten nur, wenn `GameState.elves_paused` falsch ist.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Ein Spielstand mit Hütte lädt danach
weiter, die Hütte wird mit einer Warnung übersprungen. Nur den Lohn abschalten: `ELF["wage"]` auf 0.

## Nicht Teil dieser Aufgabe

Fällen, Tragen, Revier und Wegfindung (`P4-01`). Entlassen, Namen, verschiedene Löhne, Ausbau der Hütte.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest baut eine Hütte, stellt mit E ein, zahlt Lohn und sieht Pause und Weitermachen
- [x] Bildschirmfoto-Werkzeug hat "elfen_bauplatz", "elfen_huette" und "elfen_pause"
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Einstellen ist ohne Erklärung klar
  - [ ] Man merkt, dass Lohn abgeht, und es nervt nicht
  - [ ] Die Pause ist verständlich
