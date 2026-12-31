# Spec: Sammelobjekte

Aufgabe im Plan: `P3-13` · Stand: gebaut · 31.12.2026

## Wozu

Ein Grund, sich im Wald umzusehen, auch dort, wo man gerade nicht fällen müsste. Und ein Ziel, das nichts mit Geld zu tun
hat und trotzdem mit etwas endet, das sich gut anfühlt.

## Entschieden (Alexandros, 31.12.2026, E49 bis E52)

Gewählt im Auswahldialog aus je drei Varianten, die Entwürfe liegen in `docs/entwuerfe/sammelobjekte/`:

- **Was:** Weihnachtsschmuck in Bäumen, ein festes Set aus zwölf Stück
- **Finden:** Es funkelt von Weitem, und von Nahem klingelt es leise
- **Ansehen:** an einer eigenen kleinen Tanne neben der Zentrale
- **Belohnung:** die goldene Nagelfeile

## So funktioniert es

- In zwölf Bäumen hängt je ein Schmuckstück: Kugel, Strohstern, Glocke, Zuckerstange, Nussknacker, Lebkuchen, Kerze,
  Geschenk, Schneemann, Socke, Gurke und Stern.
- Man sieht es funkeln, wenn kein anderer Baum davorsteht. In der Nähe klingelt es, je näher, desto öfter.
- Man fällt den Baum wie jeden anderen. Das Stück fällt neben den Stumpf in den Schnee und funkelt weiter.
- Drüberlaufen oder drüberfahren hebt es auf. Es braucht keinen Platz auf dem Schlitten.
- Ein Ton und eine kurze Tafel: "Nussknacker, 5 von 12". Das Spiel läuft weiter.
- Ab da hängt es an der kleinen Tanne rechts vor der Zentrale. Am Anfang ist sie kahl, das Schild davor zählt mit.
- Beim zwölften Stück geht dort die Lichterkette an, eine Fanfare ertönt, und man hat die **goldene Nagelfeile** in der
  Hand. Ein Strich damit fällt jeden Baum.

## Zahlen

In `Balance.TRINKETS` und `Balance.GOLD_FILE`.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Stücke | 12 | Ein Set, das man noch überblickt |
| Erstes Stück | rund 19 m von der Mitte | Die Lichtung ist 13 m groß. Man kommt in den ersten Minuten daran vorbei |
| Übrige elf | von 40 bis 130 m, der Rand ist bei 140 m | Sie ziehen den Spieler nach und nach nach außen, durch alle vier Baumarten |
| Abstand untereinander | mindestens 20 m | Zwei auf einem Haufen wären schnell weg und langweilig |
| Funkeln | bis 45 m | Weiter sieht man zwischen den Bäumen ohnehin selten |
| Klingeln | ab 22 m | Man hört es, bevor man direkt davorsteht |
| Liegt mindestens | 1 s | Beim Fällen steht man daneben und sähe es sonst nie im Schnee |
| Aufheben | 2 m | Etwas mehr als bei Stämmen (1,8 m), es liegt nur eins da |
| Goldene Nagelfeile | 1.000 Schaden, dreimal pro Sekunde | Die dickste Eiche hat 480. Der Rest ist Reserve, falls Bäume härter werden |
| Tafel | 3 Sekunden | Kürzer als eine Beförderung, denn es kommt zwölfmal |

## Aussehen, Animation, Ton

- Die Stücke sind im Code gebaut (`trinket_model.gd`), rund 60 cm groß und damit größer als echter Schmuck. Sonst sähe man
  sie im Baum nicht.
- Sie hängen auf der Seite, die zur Zentrale zeigt, am Rand der Krone. Der Baum wackelt beim Fällen, das Stück mit.
- Fallen: eine gute halbe Sekunde, Schnee spritzt, ein kurzes Klingeln.
- Funkeln: ein paar flache, warmgelbe Sterne, die sich immer zur Kamera drehen und auf Entfernung größer werden.
- Die Tafel zeigt das Stück, wie es sich dreht, daneben Name und Zahl. Sie wartet, bis Zahltag, Beförderung und Laden
  vorbei sind.
- Alle Töne entstehen wie bisher im Code (`sfx.gd`).

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_trinkets.gd` oder `test_trinket_views.gd`.

- Wo die Stücke hängen, ergibt sich allein aus dem Startwert der Welt, mit eigenem Zufall. Der Wald bleibt, wie er war.
- Zwölf verschiedene Bäume, nie ein goldener. Das erste ist immer die Kugel und hängt an einer Tanne, der Stern hängt am
  weitesten draußen.
- Solange der Baum steht, kann man das Stück nicht aufheben.
- Wer den Baum fällt, ist egal: Spieler, Elf oder Harvester. Das Stück liegt danach am Stumpf und bleibt liegen.
- Liegt dort schon etwas im Weg oder wird später darüber gebaut, rutscht es an die nächste freie Stelle.
- Jedes Stück zählt einmal.
- Mit elf Stücken bleibt das Werkzeug, wie es ist. Mit zwölf ist es die goldene Nagelfeile.
- Gekaufte Werkzeuge gehen dabei nicht verloren: Der Harvester und die Beförderungen hängen weiter an der Werkzeugstufe.
- Der Spielstand merkt sich nur die gefundenen Stücke. Wo die übrigen liegen, folgt aus Startwert und gefällten Bäumen.
- Alte Spielstände haben noch nichts gefunden. Ist ein Baum mit einem Stück schon gefällt, liegt es am Stumpf.
- Unbekannte und doppelte Einträge im Spielstand fallen weg.
- Ein neues Spiel beginnt ohne Stücke.

## Ohne Rückfrage entschieden

- Der Stern hängt immer ganz außen, damit er meistens spät kommt und als Letztes auf die Spitze passt. Findet man ihn
  früher, sitzt er eben schon oben.
- Die kleine Tanne kann man nicht fällen, und sie zählt nicht zu den 2.000 Bäumen. LKW, Elfen und Seilbahnen gehen um sie
  herum.
- Die Kamera im Hauptmenü beginnt ihre Runde etwas weiter vorn (`menu.gd`). Vorher startete sie genau hinter der Tanne.
- Im Testmodus gibt **8** das nächste Stück, denn für die goldene Nagelfeile müsste man sonst jedes Mal alle zwölf suchen.

## Nicht Teil dieser Aufgabe

- Ein Hinweis, wo die übrigen Stücke sind, und eine Karte
- Geschichte zu den Stücken (E48)
- Prämien je Stück, Beförderungen, Steam-Erfolge
- Echte Modelle und Töne (`P6-01`, `P3-14`)

## Zurücknehmen

`git revert` des Commits aus `docs/AENDERUNGEN.md`. Spielstände bleiben gültig, das Feld `trinkets` wird dann übergangen.
Nur die Belohnung abschalten: in `GameState.current_tool()` die Zeile mit `GOLD_FILE` entfernen.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest ist erweitert und grün
- [ ] Checkliste zum Selberspielen:
  - [ ] Fällt das erste Stück in den ersten Minuten auf?
  - [ ] Findet man ein Stück, wenn man es klingeln hört?
  - [ ] Ist das Klingeln nach einer Weile lästig?
  - [ ] Macht die goldene Nagelfeile Spaß, oder fehlt danach die Mühe?
