# Spec: Schreinerei und Fertighaus-Werk

Aufgabe im Plan: `P5-01` · Stand: gebaut, Selberspielen steht aus · 30.12.2026

## Wozu

Bretter sind nicht mehr das Ende der Kette. Die Schreinerei macht daraus Möbel, das Fertighaus-Werk aus Brettern und
Möbeln ein Haus. Beide verdoppeln den Wert von dem, was hineingeht. Beim fertigen Haus entscheidet der Spieler: viel
Geld oder Platz für vier weitere Elfen.

## Gewählt (Alexandros, 30.12.2026, E37 bis E40)

Vorlage: `docs/entwuerfe/schreinerei/index.html`.

1. **Schreinerei C, das Holz entscheidet.** Kein Menü. Tanne wird ein Schaukelpferd, Birke ein Stuhl, Kiefer ein
   Schrank, Eiche ein Tisch.
2. **Hausbau A, wächst auf dem Hof.** Man sieht im Vorbeigehen, wie weit es ist. Eine Tafel zeigt von Anfang an, was
   das ganze Haus braucht und was schon da ist.
3. **Fertiges Haus C, du entscheidest.** Ohne Zutun wird es verkauft. Mit **E** behält man es und stellt es selbst auf,
   höchstens dreimal.
4. **Aussehen A, rot wie das Sägewerk.** Rote Wände, helle Rahmen, Schnee auf dem Dach, gelber Portalkran über dem Hof.

## So funktioniert es

1. Im Laden stehen beide in der Reihe "Produktion" hinter dem Sägewerk. Die Schreinerei gibt es, sobald ein Sägewerk
   steht, das Werk, sobald eine Schreinerei steht. Gebaut wird wie immer mit dem Umriss, bezahlt beim Bauen.
2. **Schreinerei:** Liegen acht Bretter einer Art da, wird daraus in zehn Sekunden ein Möbelstück. Mit **E** legt man
   Bretter ab oder nimmt fertige Möbel mit. Möbel lassen sich verkaufen oder ins Werk bringen.
3. **Fertighaus-Werk:** Es verbaut ein Brett nach dem anderen. Erst liegt der Boden, dann stehen die Wände, dann kommt
   das Dach, zum Schluss kommen vier Möbel hinein. Fehlt etwas, wartet das halbe Haus, bis es kommt.
4. Ist das Haus fertig, holt es nach zehn Sekunden ein Tieflader ab, und das Geld kommt mit dem Zahltag.
5. Mit **E** am Werk merkt man das Haus für sich vor, auch während es noch wächst. Dann holt es niemand ab. Ist es fertig,
   nimmt man es mit **E** und stellt es auf wie ein Gebäude. Es kostet nichts und ist eine Unterkunft mit vier Plätzen,
   in der man Elfen einstellt wie in der Hütte.
6. **Der Holz-LKW** fährt vom Sägewerk zur Schreinerei, dann zum Werk, dann zur Zentrale. Er lädt ab, was dort gebraucht
   wird, nimmt Möbel mit und verkauft den Rest.

## Zahlen (alle in `Balance`)

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Schreinerei | 3.000 € | Aus dem Entwurf |
| Fertighaus-Werk | 10.000 € | Aus dem Entwurf |
| Ein Möbelstück | 8 Bretter einer Art, 10 s | Aus dem Entwurf. 48 Bretter in der Minute |
| Preis je Möbel | Tanne 48 €, Kiefer 64 €, Birke 80 €, Eiche 240 € | Doppelter Wert der 8 Bretter |
| Ein Haus | 60 Bretter und 4 Möbel, 60 s | Aus dem Entwurf |
| Abschnitte | Boden 15 Bretter in 15 s, Wände 21 in 20 s, Dach 24 in 15 s, 4 Möbel in 10 s | Aus dem Entwurf |
| Preis je Haus | doppelter Wert von allem, was drinsteckt, 744 € aus Tanne | Aus dem Entwurf |
| Wartezeit bis zum Verkauf | 10 s | Reicht, um danebenzustehen und E zu drücken |
| Davon ist der Tieflader da | die letzten 6 s | Reicht für hinfahren, aufladen und wegfahren |
| Eigene Häuser | höchstens 3, je 4 Plätze | Mit 12 Elfen reicht der Wald gerechnet 4 Stunden, mit 24 noch 2 |
| Platz in der Schreinerei | 64 Bretter, 12 Möbel | Ab 29 Brettern sind immer 8 von einer Art dabei, Reste verstopfen sie also nie |
| Platz im Werk | 120 Bretter, 8 Möbel | Zwei Häuser |
| Platz für ein Möbelstück | so viel wie 2 Stämme | Es besteht aus 8 Brettern, und die brauchen genauso viel |
| Möbel auf dem LKW | 12, eigener Platz | So viele, wie die Schreinerei lagert |

## Aussehen, Animation, Ton

- Vorlage sind die Bilder `aussehen_a`, `haus_1` bis `haus_5` und `moebel_*` in `docs/entwuerfe/schreinerei/bilder/`.
- Vor der Schreinerei liegen links die Bretter und rechts die fertigen Möbel. In der offenen Werkstatt steht auf der
  Werkbank das Stück, an dem gerade gebaut wird. Ein Schild zeigt einen Stuhl.
- Auf dem Hof des Werks wächst das Haus unter dem Kran: Dielen, Wände, Sparren und Dach, zuletzt Tür, Licht und
  Schornstein. Davor steht die Tafel mit zwei Balken, Bretter und Möbel.
- Ein blauer Tieflader fährt vor dem Verkauf rückwärts auf den Hof und nimmt das Haus mit.
- Auf dem LKW, dem Rückewagen, dem Schlitten und im Arm sieht man die Möbel.
- Lampen wie an den übrigen Gebäuden. Töne sind die vorhandenen, echte kommen mit `P3-14`.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_carpentry.gd`, `test_house_works.gd`, `test_cargo.gd`, `test_goods_truck.gd`,
`test_goods_model.gd`, `test_goods_views.gd`, `test_house_model.gd` oder, wo es um Bestehendes geht, in der Datei dafür.

**Schreinerei**

- Acht Bretter einer Art werden in zehn Sekunden ein Möbelstück derselben Art. Mit sieben passiert nichts.
- Acht Bretter gemischt reichen nicht. Liegen mehrere Arten bereit, kommt die wertvollste zuerst dran.
- Ist kein Platz für fertige Möbel, wartet sie.
- Volle Lager mit allen vier Arten bleiben nie stecken.
- Ein Möbelstück ist doppelt so viel wert wie seine Bretter.
- Stämme nimmt sie nicht an, das Werk auch nicht.

**Fertighaus-Werk**

- Ein Haus braucht zusammen 60 Bretter und 4 Möbel und dauert 60 Sekunden.
- Mit 15 Brettern liegt der Boden, dann wartet der Bau. Kommt mehr, geht es dort weiter.
- Möbel kommen erst hinein, wenn alle Bretter verbaut sind.
- Die Tafel zählt Verbautes und Vorrat zusammen, aber nie mehr, als ein Haus braucht.
- Ein fertiges Haus wird nach zehn Sekunden verkauft, zum doppelten Wert von allem, was drinsteckt, mal dem Faktor der
  Zentrale. Danach fängt das nächste an. Solange es dasteht, wird nicht weitergebaut.
- Solange der Holz-LKW am Werk steht oder dorthin fährt, wartet der Tieflader. Ist er schon auf dem Hof, holt er das
  Haus zu Ende ab, und der Holz-LKW fährt erst danach los. So fahren sie nie ineinander.
- Wo Hof, Ausfahrt und Werkstatt sind, verschwinden beim Bauen Felsen und Baumstümpfe.
- Ein vorgemerktes Haus wird nicht verkauft. Vormerken lässt sich bis zur Fertigstellung zurücknehmen.
- Aufstellen macht den Hof frei und kostet nichts. Bricht man ab, bleibt das Haus stehen.
- Ein aufgestelltes Haus hat vier leere Plätze. Elfen darin zählen beim Lohn und arbeiten wie die aus der Hütte.
- Nach drei eigenen Häusern lässt sich keins mehr vormerken.

**Tragen, Fahren, Verkaufen**

- Ein Möbelstück braucht den Platz von zwei Stämmen. In die Hände passt eins, auf den großen Schlitten 15.
- Möbel gehen beim Abstellen des Schlittens und beim Aufladen auf den Rückewagen mit.
- An der Zentrale bringen Möbel ihren Preis mal dem Faktor der Zentrale.
- Verkaufte Möbel und Häuser zählen für Aufträge so viele Bretter, wie drinstecken.

**Holz-LKW**

- Ohne die neuen Gebäude fährt er seine alte Runde.
- An der Schreinerei behält er die Bretter, die dem Haus auf dem Hof noch fehlen. Den Rest lädt er dort ab.
- Er nimmt fertige Möbel mit, lädt sie im Werk ab und verkauft, was dort nicht mehr hineinpasst.
- Hat er an einem der beiden nichts zu tun, fährt er daran vorbei. Ist er danach leer, fährt er gleich zum Ladeplatz.

**Übersicht und Spielstand**

- Ist das Möbellager voll und gibt es keinen LKW, wird die Lampe rot und eine Meldung kommt. Mit LKW nicht.
- Wartet ein vorgemerktes Haus auf seinen Besitzer, sagt das eine Meldung.
- Möbel, das halbe Haus, die Vormerkung und die eigenen Häuser stehen im Spielstand. Alte Spielstände laden wie bisher,
  kaputte Werte werden auf die Grenzen gekürzt.

## Gemessen: Ein LKW reicht

Gerechnet nur mit Tanne und ohne Bäume im Weg, Einnahmen je Minute:

| Stämme je Minute (Elfen etwa) | nur Sägewerk | mit Schreinerei | mit Werk |
|---|---|---|---|
| 11 (4) | 144 € | 176 € | 266 € |
| 21 (8) | 240 € | 304 € | 576 € |
| 32 (12) | 384 € | 486 € | 782 € |
| 40 (15) | 480 € | nicht gemessen | 889 € |

Bis dahin bleibt nichts liegen. Ab etwa 50 Stämmen je Minute staut es sich, aber ohne die neuen Gebäude genauso, dort ist
der LKW selbst die Grenze. Bei 32 Stämmen entstehen rund 0,8 Häuser je Minute. Ist jeder fünfte Stamm eine Eiche, bringt
das 1.880 € statt 782 €. Der Unit-Test `test_one_truck_is_enough_for_twelve_elves` hält das fest.

Zum Testen: F1, dann **6** lädt "Stunde vier" mit beiden Gebäuden und einem halben Haus (`testabkuerzungen.md`).

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Von beiden Gebäuden gibt es je eins, ohne Ausbaustufen.** Der LKW kennt je Art nur ein Gebäude, wie beim Sägewerk.
2. **Vormerken geht schon während des Baus.** Sonst müsste man genau in den zehn Sekunden danebenstehen.
3. **Ein fertiges, vorgemerktes Haus lässt sich nicht mehr zurückgeben,** nur aufstellen. Das spart eine zweite Taste.
4. **Das Haus geht beim Holz vor.** Bekäme die Schreinerei zuerst, entstünde mit wenig Holz nie ein Haus.
5. **Möbel und Häuser zählen für Aufträge.** Sonst käme mit der ganzen Kette kein Auftrag mehr von selbst voran.
6. **Der Faktor der Zentrale gilt auch für Möbel und Häuser.** Sonst lohnte sich die Kette mit ausgebauter Zentrale nicht.
7. **Beide arbeiten ohne eigene Elfen.** Die Figuren davor sind Dekoration und kosten keinen Lohn, wie beim Sägewerk.
8. **Der Laden legt beide zum Sägewerk,** die Reihe heißt jetzt "Produktion". Eine siebte Reihe passt nicht ins Bild.
9. **Das Werk braucht mehr Platz als andere Gebäude,** weil der Hof und die Ausfahrt frei sein müssen.
10. **Der Tieflader ist nur Bild.** Er braucht keinen Weg durch den Wald und kostet nichts.
11. **"Stunde vier" als Testspielstand,** damit niemand für den Test 13.000 € verdienen muss.

## Nicht Teil dieser Aufgabe

Förderstrecken (`P5-03`), neue Grafik (`P6-01`), echte Töne (`P3-14`), Ausbaustufen, ein zweiter LKW, eigene Häuser
verkaufen oder abreißen.

## Zurücknehmen

`git revert` auf die Commits der Aufgabe (stehen in `docs/AENDERUNGEN.md`). Ein Spielstand mit den neuen Gebäuden lädt
danach weiter, sie werden mit einer Warnung übersprungen.

## Fertig, wenn

- [x] Unit-Tests für alle Regeln sind grün
- [x] Rauchtest baut beide Gebäude, liefert, baut ein Haus, behält es und stellt es auf
- [x] Gemessen, ob ein LKW für die ganze Kette reicht (ja, siehe oben)
- [x] Bildschirmfoto-Werkzeug hat Aufnahmen von beiden Gebäuden, den Bauabschnitten und einem eigenen Haus
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Ohne Erklärung ist klar, dass das Holz bestimmt, was gebaut wird
  - [ ] Die Tafel zeigt verständlich, was dem Haus noch fehlt
  - [ ] Man merkt, dass man ein Haus behalten kann, und es klappt beim ersten Versuch
  - [ ] Verkaufen und Behalten fühlen sich beide lohnend an
  - [ ] Der LKW steht nicht im Weg und kommt überall durch
  - [ ] Das Spiel läuft auf dem Laptop noch flüssig
