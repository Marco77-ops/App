# Spec: Aufträge an der Zentrale

Aufgabe im Plan: `P5-07` · Stand: gebaut · 22.12.2026

## Wozu

Damit jede Baumart gebraucht wird und man nicht nur die teuerste fällt: Eine Art ist immer gerade doppelt so viel wert.

## Entschieden (Alexandros, 22.12.2026, E31)

"soll alles einen zweck haben sonstbaut man ja nur das teuer ab". Zum Vorschlag "Die Zentrale will immer etwas Bestimmtes,
zum Beispiel 30 Birkenstämme: 480 € statt 240 €": "ja a und b ganz gut".

## So funktioniert es

- Ab der Handsäge hängt an der Zentrale immer genau ein Auftrag: eine Art und eine Zahl von Stämmen.
- Er steht auf der Tafel neben der Tür und klein unter dem nächsten Ziel: "Auftrag: 12 / 30 Birke, +240 €".
- Annehmen oder abgeben muss man nichts. Alles, was verkauft wird, zählt von selbst: aus der Hand, vom Rückewagen, vom LKW
  und von den Elfen. Der normale Preis kommt sofort wie immer.
- Ist die Zahl voll, kommt der Bonus dazu, mit kurzer Meldung und Ton. Danach hängt ein neuer Auftrag da, immer für eine
  andere Art.

## Zahlen

In `Balance.ORDER_*` und in `Balance.TREE_KINDS` (`"order_from"`).

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Bonus | so viel wie die Stämme roh wert sind | Zusammen das Doppelte, wie im Vorschlag |
| Stämme je Auftrag | 6, 12, 20, 30, 45, ab dann 60 | Am Anfang zwei Gänge mit bloßen Händen, später eine LKW-Fuhre |
| Erster Auftrag | mit der Handsäge | Die ersten Minuten bleiben ruhig, und das Zeitziel bis zur Handsäge bleibt gültig |
| Eiche | erst ab der Axt | Mit der Handsäge dauert ein Baum fast eine Minute |

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_orders.gd`.

- Bretter zählen mit: vier Bretter sind ein Stamm. Sonst brächte das Sägewerk die Aufträge zum Stehen.
- Andere Arten zählen nicht. Was über die Zahl hinausgeht, wird normal bezahlt und nicht in den nächsten Auftrag gerechnet.
- Der Bonus steigt wie jeder Preis mit der Ausbaustufe der Zentrale.
- Der nächste Auftrag will eine andere Art, solange es eine andere gibt.
- Verlangt wird nur, wovon noch mindestens doppelt so viel im Wald steht. Steht nirgends mehr genug, gibt es keinen Auftrag.
- Derselbe Spielstand bekommt denselben nächsten Auftrag. Neu laden würfelt nicht.
- Der Auftrag und sein Stand stehen im Spielstand. Fehlt er (älterer Spielstand) oder ist er kaputt, gibt es einen neuen.
- Steht beim Laden kein Baum der verlangten Art mehr, gibt es ebenfalls einen neuen Auftrag. So bleibt niemand hängen.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Bonus am Ende statt doppelter Preis je Stamm.** Der Betrag ist derselbe, aber es gibt einen Moment zum Freuen.
2. **Bretter zählen mit.**
3. **Aufträge erst ab der Handsäge**, Eichen ab der Axt.
4. **Eine Zeile in der Anzeige.** Nur an der Zentrale wüsste man im Wald nicht, was gesucht wird.
5. **Kein Zeitdruck und kein Ablehnen.** Wer nicht will, ignoriert den Auftrag und verliert nichts.

## Nicht Teil dieser Aufgabe

Mehrere Aufträge zur Auswahl. Aufträge, die etwas freischalten (O14 bleibt offen). Schwankende Preise. Eigenes Symbol je
Baumart.

## Zurücknehmen

`git revert` auf den Commit der Aufgabe (steht in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig. Nur abschalten:
`ORDER_FROM_TOOL` in `game/data/balance.gd` auf eine Zahl über der letzten Werkzeugstufe.

## Fertig, wenn

- [x] Unit-Tests und Rauchtest sind grün, Bilder angesehen
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Man versteht ohne Erklärung, was der Auftrag will
  - [ ] Man geht dafür wirklich mal zu einer anderen Art
  - [ ] Der Bonus fühlt sich lohnend an, aber nicht wie Pflicht
