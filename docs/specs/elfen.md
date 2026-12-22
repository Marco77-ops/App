# Spec: Elfen fällen und tragen in ihrem Revier

Aufgabe im Plan: `P4-01` · Stand: gebaut, Selberspielen steht aus · 21.12.2026

## Wozu

Die Elfen aus der Hütte (`P4-02`) nehmen dem Spieler die Maloche ab: Sie fällen, sammeln ein und bringen das
Holz weg. Damit läuft die Kette aus Elfen, Polter, Holz-LKW und Sägewerk zum ersten Mal ohne den Spieler. Seine
Aufgabe wird zu entscheiden, wo gearbeitet wird.

## Entschieden (Alexandros, 21.12.2026)

- **Revier mit Fahne (E24):** Der Spieler steckt eine Fahne in den Wald, die Elfen arbeiten im Kreis darum.
- **Forst-Elf (E25)**, Einstellen und Lohn wie in `P4-02` (E29).
- Ist das Polter voll, wartet, wer Holz bringt (E27).

**O12 ist damit nicht entschieden.** Marco und Emre haben sich noch nicht eingetragen. Deshalb ist alles in
einem Commit und lässt sich als Ganzes zurücknehmen.

## So funktioniert es

1. Jede Hütte hat eine rote Fahne. Sie steht nach dem Bauen neben der Hütte, das Revier ist der gestrichelte
   Kreis darum. Eingestellte Elfen legen sofort los.
2. **E** an der Fahne nimmt sie auf, der Kreis wandert mit, **Linksklick** setzt sie. Ist die Hütte voll, geht
   das auch dort mit **E**. Versetzen ist gratis.
3. An der Fahne steht, wie viele Bäume im Revier noch zu holen sind, auch schon beim Aussuchen.
4. Ein Elf geht zum nächsten Baum, fällt ihn, wartet, bis er liegt, sammelt drei Stämme auf und bringt sie weg:
   ins Polter oder, solange es keins gibt, zur Zentrale. Dort werden sie sofort verkauft.
5. Liegen im Revier Stämme herum, auch vom Spieler, holen sie zuerst die.
6. Ist das Revier leer, gehen sie zur Hütte zurück, und eine Meldung mit Pfeil sagt es.

## Zahlen

Alle in `Balance.ELF_WORK`, leicht zu ändern.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Baum fällen | 18 s | Langsamer als die Nagelfeile (15 s): Selbst fällen lohnt sich weiter. Mit dem Umkippen rund 20 s wie im Entwurf |
| Tragen | 3 Stämme | Ein Baum je Runde, wie im Entwurf. So viel wie der Spieler mit bloßen Händen |
| Gehen | 3 m/s | Halb so schnell wie der Spieler |
| Revier | 20 m Radius | Rund 20 Bäume. Vier Elfen brauchen dafür rund fünf Minuten |

Gerechnet je Elf bei 5 € je Stamm: 15 s Weg je Runde bringen rund 25 € je Minute, 45 s Weg rund 14 €. Das sind die
Werte aus dem Entwurf. Nach 10 € Lohn bleibt also immer etwas übrig, aber weite Wege kosten.

Probelauf im Zeitraffer (zwölf Elfen, drei Reviere, ohne Polter, sechs Spielminuten): 61 Bäume, 183 Stämme, 915 €.
Kein Stamm ging verloren, kein Elf blieb hängen. Bei rund zwölf Bäumen je Minute ist der ganze Wald nach gut einer
halben Stunde weg, denn er wächst nicht nach. (Stand mit 380 Bäumen, seit `P4-11` sind es 2.000.)

## Aussehen, Animation, Ton

- Beim Gehen schwingen Beine und Arme, beim Fällen schwingt der Elf eine Axt, getragene Stämme liegen auf der
  Schulter. In der Pause sitzen alle wie bisher auf dem Baumstamm.
- Revier: roter Wimpel, kleine Tafel "Bäume: 12", gestrichelter roter Kreis im Schnee.
- Schläge und fallende Bäume sind mit der Entfernung leiser und ab 45 m still. Für Bäume, die der Spieler selbst
  fällt, ändert sich nichts.

## Was sich an der Übersicht ändert (`P4-05` neu angesehen)

| Fall | Vorher | Jetzt |
|------|--------|-------|
| Polter voll | Rot, keine Meldung | Rot und Meldung "Das Polter ist voll", sobald Elfen davor warten |
| Polter voll, der LKW holt dort ab | Rot | Gelb und still, das löst sich von selbst |
| Revier leer | Gab es nicht | Hütte rot, Meldung "Das Revier ist leer", Pfeil zur Fahne |
| Sägewerk oder LKW ohne Holz | Gelb und still | Bleibt so. Fehlt Holz, weil das Revier leer ist, nennt die neue Meldung den Grund |

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Alle Werte in der Tabelle oben.** Alexandros hat keine genannt.
2. **Eine Fahne je Hütte.** Bis zu drei Reviere, ohne Menü und ohne einzelne Elfen einzuteilen.
3. **Die Fahne steht zuerst an der Hütte.** So arbeiten die Elfen sofort, auch wenn man die Fahne übersieht.
4. **Ohne Polter geht das Holz zur Zentrale**, wie im Entwurf. Mit Polter immer dorthin, auch wenn es weiter weg ist.
   Der Verkauf durch Elfen zeigt keinen Zahltag, der käme sonst alle paar Sekunden.
5. **Goldene Tannen lassen sie stehen.** Der Fund gehört dem Spieler.
6. **Wer bei Pausenbeginn etwas trägt, bringt es noch weg.** Reicht das Geld dadurch wieder, geht es weiter.
7. **Man kann durch Elfen hindurchlaufen.** So versperrt keiner den Weg, und niemand wird überfahren.
8. **Wo die Elfen gerade sind, steht nicht im Spielstand.** Nach dem Laden starten sie an der Hütte. Verloren gehen
   höchstens die drei Stämme, die einer gerade trägt, wie schon bei Stämmen am Boden.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_elf_sim.gd`, `test_territory.gd` oder `test_flow_status.gd`.

- Reihenfolge: Hände voll heißt wegbringen, sonst Stämme holen, sonst fällen, sonst nach Hause.
- Wer schon etwas trägt, sammelt nur noch Stämme in der Nähe (8 m) und geht sonst los.
- Es zählt nur, was im Revier steht. Stämme zählen bis 8 m darüber hinaus, weil Bäume über den Rand kippen.
- Kein Baum und kein Stamm wird von zwei Elfen angesteuert, auch nicht aus zwei Hütten.
- Ist das Ziel unterwegs weg (der Spieler war schneller), sucht der Elf neu. Fällt der Spieler den Baum, an dem
  ein Elf arbeitet, holt der Elf die Stämme.
- Ins Polter kommt nur, was hineinpasst. Den Rest behält der Elf und wartet, kein Stamm geht verloren.
- In der Pause fällt und sammelt keiner. Wer nichts trägt, geht heim. Ist das Polter voll, geht er mit Ladung heim.
- Der Weg führt um Bäume, Felsen und Gebäude herum. Gibt es keinen, geht der Elf geradeaus.
- Ein Elf verdient auch bei 45 s Weg je Runde mehr, als er kostet.
- Die Fahne darf überall in der Welt stehen, nur nicht in einem Baum, einem Gebäude oder an der Zentrale.
- Die Fahne steht im Spielstand. In alten Spielständen steht sie an der Hütte.

## Technik

- `scripts/sim/elf_sim.gd` entscheidet, was ein Elf als Nächstes tut, und rechnet ihn weiter, ohne Szenen.
  `scripts/sim/territory.gd` kennt Fahne und Kreis.
- `scripts/elf_crew.gd` hängt an der Hütte, zeigt ihre Elfen und führt aus, was `ElfSim` sagt: Schläge, Aufheben,
  Abgeben. `scripts/elf_flag.gd` ist die Fahne, `scripts/walk_map.gd` sucht Wege.
- Die Wegsuche ist die des Holz-LKW (`TruckRoute`) mit weniger Abstand. Godots Navigationsnetz bräuchte nach jedem
  gefällten Baum eine neue Berechnung.
- `GameState.elf_status` sagt je Hütte, ob das Revier leer ist und wie viele Elfen am Polter warten. Es steht nicht im
  Spielstand.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig, die Elfen
stehen danach wieder vor der Hütte. Die Hütte (`P4-02`) lässt sich erst danach zurücknehmen.

## Nicht Teil dieser Aufgabe

Nachwachsender Wald. Elfen am Sägewerk oder Ladeplatz. Ausbau, bessere Werkzeuge oder Aufgaben je Elf. Entlassen.
Ausweichen untereinander.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest: Ein Elf fällt, trägt ins Polter, wartet davor, Revier leer meldet sich, Fahne versetzen hilft
- [x] Bildschirmfoto-Werkzeug hat "elfen_arbeit", "elfen_tragen", "fahne_setzen" und "revier_leer"
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Man versteht ohne Erklärung, was die Fahne tut
  - [ ] Das Tempo der Elfen fühlt sich nach Hilfe an, nicht nach Zuschauen oder Überholtwerden
  - [ ] Die beiden neuen Meldungen helfen und nerven nicht
