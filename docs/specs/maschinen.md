# Spec: Harvester und Skidder

Aufgabe im Plan: `P5-02` · Stand: abgestimmt, Rolle des Skidders vorläufig · 22.12.2026 · Alexandros, Claude

## Wozu

Mit der Kettensäge läuft der Spieler von Baum zu Baum und sammelt jeden Stamm ein. Der Harvester nimmt ihm das Laufen
ab: hinfahren, anschauen, klicken, und das Holz liegt als sauberes Bündel da. Der Skidder zieht das ganze Bündel auf
einmal ins Polter. Später setzt der Spieler einen Elf ans Steuer des Harvesters, dann fällt die Maschine allein. So
führt der Weg wie überall im Spiel vom Selbermachen zur Automation (E5).

Gewählt aus den Entwürfen in `docs/entwuerfe/maschinen/` (Entscheidungen E33 bis E36).

## So funktioniert es

**Harvester**

1. Im Laden steht er in der Reihe der Werkzeuge hinter der Kettensäge. Nach dem Kauf steht er links hinter der Zentrale.
2. Davorstehen, hinschauen, **E**: einsteigen. Fahren wie mit dem Rückewagen.
3. Der Baum, den der Kran als Nächstes nimmt, trägt einen gelben Ring. Das ist der, zu dem man schaut, bis 10 m weit.
4. **Ein Linksklick**, den Rest macht die Maschine: greifen, sägen, kippen, entasten, ablegen. Wer die Taste hält, fällt
   gleich den nächsten. Solange der Kran arbeitet, steht die Maschine.
5. Die Stämme landen neben der Maschine auf einem Bündel, bis zu 20. Dann fängt sie ein neues an.

**Skidder**

1. Im Laden steht er in der Reihe "Transport", sobald der Rückewagen gekauft ist.
2. Mit dem Heck an ein Bündel fahren, **Linksklick**: Der Greifer nimmt alles, was um ihn herum liegt, bis 20 Stämme.
3. Das Bündel schleift hinterher, beladen fährt er langsamer.
4. Am Polter **Linksklick**: Das ganze Bündel liegt im Polter. Was nicht hineinpasst, bleibt am Greifer.
5. **G** legt das Bündel an Ort und Stelle ab, zum Beispiel neben dem Ladeplatz des LKW.

Er nimmt jeden Stamm, der am Boden liegt, egal wer gefällt hat. Man kann ihn also auch ohne Harvester benutzen.

**Elf am Steuer**

1. Am Harvester stehen und **F** drücken: Ein Elf aus der Hütte mit der nächsten Fahne setzt sich ans Steuer. Er fehlt
   dafür beim Tragen und kostet denselben Lohn wie vorher.
2. Der Harvester fährt selbst und fällt alles im Revier dieser Fahne, langsamer als der Spieler. Goldene Tannen lässt er
   stehen. Die Stämme holen die übrigen Elfen oder der Spieler mit dem Skidder.
3. Ist das Revier leer, wartet er. Die Meldung "Das Revier ist leer" kommt wie bisher.
4. **F** schickt den Elf zurück in die Hütte. Wer mit **E** einsteigt, löst ihn auch ab.

## Zahlen

Alles steht in `game/data/balance.gd` unter `HARVESTER` und `SKIDDER`. Die Zahlen sind gerechnet, nicht erspielt.

| Was | Wert | Warum dieser Wert |
|-----|------|-------------------|
| Preis Harvester | 12.000 € | Doppelt so teuer wie die letzte Stufe der Zentrale, das letzte große Ziel |
| Preis Skidder | 5.000 € | Zwischen Holz-LKW (3.500 €) und Harvester |
| Reichweite des Krans | 10 m | Wie bei echten Maschinen, von einem Platz aus sind mehrere Bäume erreichbar |
| Greifen, kippen | 0,4 s und 0,6 s | Gewählter Ablauf aus dem Entwurf |
| Sägen | 0,4 s bei der Tanne, 1,1 s bei der Eiche | Wächst mit der Wurzel der Härte |
| Entasten | 0,25 s je Stamm | Im selben Takt fallen die Stämme aufs Bündel |
| Ein Baum | Tanne 2,2 s, Eiche 3,1 s | Die Kettensäge braucht 1 s und 8 s, dazu kommen Laufen und Einsammeln |
| Pause des Elfs zwischen zwei Bäumen | 4 s | Zusammen mit dem Fahren etwa 8 Bäume in der Minute, der Spieler schafft etwa 15 |
| Bündel | 20 Stämme | Eine Fuhre für den Skidder |
| Skidder | 20 Stämme, greifen 2 s, ablegen 1 s | Der Rückewagen nimmt 60, braucht aber 0,5 s je Stamm |
| Tempo Skidder | 10 m/s leer, 7 m/s beladen | Bis etwa 40 m Weg ist er schneller als der Rückewagen (15 m/s), darüber langsamer |

## Aussehen, Animation, Ton

- Harvester (Variante A): sechs Räder, grün mit gelbem Kran, passend zum Rückewagen. Sitzt ein Elf am Steuer, sieht man ihn.
- Skidder: vier große Räder, Schild vorn, hinten ein Bogen mit Greifer. Das Bündel hängt vorn am Greifer und schleift hinten.
- Der Kran streckt sich zum Baum, der Baum kippt am Kran zur Seite und wird beim Entasten Stück für Stück kürzer.
- Ton: vorhandene Töne (Säge, Knacken, Aufschlag, Motor). Alles entsteht im Code, wie die übrigen Fahrzeuge.

## Regeln und Sonderfälle

Jede Zeile ist ein Unit-Test in `test_machines.gd` oder `test_harvester_sim.gd`.

- Kaufen geht nur mit genug Geld und nur einmal. Den Harvester gibt es nach der Kettensäge, den Skidder nach dem Rückewagen.
- Ein Baum zählt in dem Moment als gefällt, in dem er durchgesägt ist. Danach kommen genau so viele Stämme, wie die Art hat.
- Fällt jemand anders den Baum vorher, bricht der Kran ab und es passiert nichts.
- Gewählt wird der Baum in Reichweite, der am genauesten in Blickrichtung steht. Neben der Blickrichtung zählt nichts.
- Ein Bündel liegt nie auf einem Baum, solange es daneben Platz gibt. Nach 20 Stämmen beginnt ein neues.
- Der Skidder nimmt die nächsten Stämme zuerst und nie mehr, als an den Greifer passen. Jede Art bleibt, was sie ist.
- Am Polter geht Abladen vor Greifen. Ist das Polter voll, bleibt das Bündel am Greifer.
- Holz am Skidder zählt beim Ausbauen mit, wie das auf dem Rückewagen.
- Ohne Elf in einer Hütte bleibt der Platz am Steuer leer, und eine kurze Meldung sagt warum.
- Der Elf am Steuer zählt bei Lohn und Plätzen weiter zu seiner Hütte, läuft aber nicht mehr mit.
- Fehlt der Lohn, steht auch der Harvester.
- Steht der Spieler vor dem Harvester, wartet der Elf kurz und fährt dann um ihn herum.
- Der Spielstand kennt Ort, Ladung und Fahrer. Ältere Spielstände laden ohne Maschinen. Kaputte Werte werden begrenzt.
- Stämme, die am Boden liegen, stehen jetzt im Spielstand (höchstens 600). Sonst wäre nach dem Beenden jedes Bündel weg.

## Ohne Rückfrage entschieden, leicht zurückzunehmen

1. **Alle Preise und Zahlen** in der Tabelle oben.
2. **Der Skidder nimmt jeden Stamm am Boden**, nicht nur Bündel vom Harvester. So ist er schon vorher nützlich, und seine
   Rolle lässt sich allein über Zahlen ändern.
3. **Der Elf kommt aus einer Hütte** und kostet nichts extra. Alternative wäre ein eigener Fahrer aus dem Laden.
4. **Taste F** für den Elf, damit E beim Einsteigen bleibt.
5. **Der Harvester steht im Laden bei den Werkzeugen.** Bei "Transport" war kein Platz mehr, und fällen tut er ja.
6. **Der Spieler darf mit dem Harvester goldene Tannen fällen**, der Elf nicht (wie bei den Elfen zu Fuß).
7. **Stämme am Boden werden gespeichert.** Vorher gingen sie beim Beenden verloren.
8. **Ein dritter Testspielstand "Stunde drei"** mit beiden Maschinen, zum Ausprobieren über den Testmodus.

## Nicht Teil dieser Aufgabe

Elfen am Steuer von Skidder oder Rückewagen. Mehrere Harvester. Ausbau, Reparatur, Sprit. Verkaufen mit dem Skidder an
der Zentrale. Ganze Bäume ziehen. Eigene Töne. Neue Modelle aus Blender, die kommen mit `P6-01`.

## Zurücknehmen

`git revert` auf die Commits der Aufgabe (stehen in `docs/AENDERUNGEN.md`). Spielstände bleiben gültig, die Maschinen und
ihre Ladung sind danach weg. Nur den Skidder anders einsetzen: `SKIDDER` in `game/data/balance.gd`.

## Fertig, wenn

- [ ] Unit-Tests für alle Regeln sind grün
- [ ] Rauchtest ist erweitert und grün
- [ ] Bilder angesehen
- [ ] Checkliste zum Selberspielen (Alexandros):
  - [ ] Der Harvester fühlt sich stärker an als die Kettensäge
  - [ ] Ein Bündel mit dem Skidder zu holen macht Spaß, und man versteht, wann man lieber den Rückewagen nimmt
  - [ ] Man sieht, was der Elf am Steuer gerade tut
