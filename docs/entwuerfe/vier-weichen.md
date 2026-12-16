# Vier Weichen, die das Spiel zusammenhalten

**Vorschlag vom 16.12.2026, noch nichts entschieden.** Ausgearbeitet von Claude im Auftrag
von Alexandros. Entschieden wird zu dritt, über die offenen Punkte O12 bis O16 in
[ENTSCHEIDUNGEN.md](../ENTSCHEIDUNGEN.md).

Dieselben Inhalte gibt es als Seite zum Durchklicken:
[vier-weichen.html](vier-weichen.html). Datei nach dem Pull im Browser öffnen (Doppelklick),
Varianten anklicken, unten die Auswahl kopieren.

## Worum es geht

Das Gerüst aus Stufen, Gebäuden und Fahrzeugen in [KONZEPT.md](../KONZEPT.md) steht. Was
fehlt, ist die Verbindung: Holz wird nur verkauft, Gebäude gibt es nur fürs Geld, die Helfer
kommen aus dem Laden. Vier Entscheidungen ändern das. Jede hat drei Varianten und eine Empfehlung.

Die Story bleibt offen (O1). Alles hier funktioniert mit jeder der zehn Story-Ideen.

## Was die Recherche sagt

| Befund | Was daraus folgt |
|--------|------------------|
| Holzfäller-Simulationen auf Steam sind meist gemischt bis schlecht bewertet. Kritik: Fehler, zäher Grind, unklare Ziele. Witzig ist keine. | Lieber wenig Umfang, dafür fehlerfrei und mit klaren Zielen. Humor ist die Lücke. |
| Kleine Aufbauspiele mit rund vier Stunden Spielzeit, echtem Ende und Preisen von 3 bis 6 € kommen gut an. Spieler loben ausdrücklich das Ende. | Passt zum Vorschlag in O6. Das Spiel braucht einen Schluss. |
| Gute Fabrikspiele lassen einen die Handarbeit spüren, bis man das Problem selbst benennen kann. Dann erst kommt die Maschine. | Leitlinie 2 im Konzept ("Engpass, dann Lösung") ist richtig und wird zur Reihenfolge der Freischaltungen. |
| Freischaltungen, die das Spiel verändern, wirken stärker als plus 10 Prozent. | Jede Stufe bringt eine neue Art zu spielen: schlagen, fahren, planen. |
| Trockener Humor funktioniert, wenn er genau ist und in der Mechanik steckt. Firmen-Satire gilt als abgenutzt, wenn sie nur zynisch ist. | Ton trocken und freundlich, niemand wird vorgeführt. |

Quellen stehen am Ende. Alle wurden nur als Suchergebnis gelesen, nicht im Volltext geprüft.

## Weiche 1 (O12): Wofür wird das Holz gebraucht?

Das ist keine Story-Frage, sondern der Kern der Mechanik. Die Story erklärt später nur, warum.

| Variante | So läuft es | Stärke | Schwäche |
|----------|-------------|--------|----------|
| A Nur fürs Geld | Alles wird an der Zentrale verkauft. Geld kauft Werkzeug, Maschinen und Gebäude. So ist es heute. | Einfach, nichts Neues zu bauen | Sägewerk und Hauswerk sind nur Preis-Vervielfacher. Nichts hängt zusammen. |
| **B Das Dorf wächst mit** | Helfer brauchen ein Dach. Jedes gebaute Haus bringt vier Elfen, die mitarbeiten. Das Dorf entsteht auf dem Kahlschlag. Bei jedem fertigen Haus wählt man: Elfen einziehen lassen oder verkaufen. | Ein geschlossener Kreis. Der Wald schrumpft, das Dorf wächst, beides sieht man. Jedes Gebäude hat einen Grund. | Häuser müssen früh erreichbar sein. Deshalb gibt es zuerst eine Blockhütte aus rohen Stämmen. |
| C Die Großbaustelle | Ein riesiges Bauwerk verlangt Lieferungen in Etappen: 200 Stämme, dann 1.000 Bretter, dann 50 Häuser. Was es ist, bestimmt die Story. | Sehr klares Ziel, man sieht das Bauwerk wachsen | Das Holz verschwindet in einem Loch. Helfer und Gebäude bleiben unverbunden. |

**Empfehlung: B.** Es ist die einzige Variante, bei der Fällen, Verarbeiten, Bauen und Helfer
ein Kreis sind. Die Großbaustelle aus C kann später die Schlussaufgabe werden, wenn die Story
eine braucht.

```mermaid
flowchart LR
    F[Bäume fällen] -- Stämme --> S[Sägen und bauen]
    S -- Bretter --> H[Haus fertig]
    H -- "oder verkaufen: Geld" --> G((Kasse))
    H --> E[Elfen ziehen ein, 4 je Haus]
    E --> A[Elfen arbeiten mit]
    A -- mehr Holz pro Minute --> F
```

## Weiche 2 (O13): Welcher Humor-Ton?

Gewünscht ist: lustig, aber nicht blöd, nicht kindisch und nicht kitschig. Dieselben sechs
Momente, dreimal anders geschrieben.

| Moment | A Trocken-amtlich | B Lakonische Stimme | C Herzlich-schräg |
|--------|-------------------|---------------------|-------------------|
| Erster Auftrag | "Arbeitsauftrag 0001. Betreff: Wald. Umfang: alles. Werkzeug: siehe Hosentasche." | "Da ist der Wald. Der muss weg. Frag nicht." | "Huhu, ich bin Flöckchen aus der Personalabteilung! Siehst du den Wald? Der darf weg! Toi, toi, toi!" |
| Erster Baum mit der Nagelfeile | "Baum 1 von 2.000 gefällt. Dauer: 48 Sekunden. Bei diesem Tempo fertig in 27 Stunden. Pausen nicht eingerechnet." | "Ein Baum. Mit einer Nagelfeile. Ich sag dazu nichts." | "Juhu, dein erster Baum! Die anderen Tannen zittern schon!" |
| Die Axt im Laden | "Axt. Wie die Nagelfeile, nur ernst gemeint." | "Eine Axt. Darauf hätte man auch früher kommen können." | "Die Zack-Zack-Axt! Macht aus jeder Tanne Kleinholz!" |
| Der erste Elf fängt an | "Elf 0417 tritt den Dienst an. Qualifikation laut Akte: Schleifen binden. Wird angelernt." | "Das ist Finn. Finn hat noch nie einen Baum gefällt. Du bis heute Morgen auch nicht." | "Finn ist da und hat Plätzchen mitgebracht! Auf gute Zusammenarbeit!" |
| Sägewerk fertig | "Sägewerk in Betrieb. Gehörschutz wurde beantragt." | "Es ist laut. Das heißt, es läuft." | "Das Sägewerk schnurrt wie ein Kätzchen! Wie ein sehr großes." |
| Erfolg: Baum mit der Feile gefällt, obwohl der Harvester da ist | "Verhältnismäßigkeit" | "Alte Liebe" | "Feilen-Fan!" |

A: Die Verwaltung meint alles ernst. B: Der Chef kommentiert über Funk. C: Fröhliche Figuren
mit Macken. Die 27 Stunden sind gerechnet (2.000 Bäume mal 48 Sekunden). Solche echten Zahlen
machen den amtlichen Ton aus.

**Empfehlung: A als Grundton, dazu B sparsam** für die großen Momente, als eine einzige
wiederkehrende Stimme. C steht zum Vergleich da und zeigt die Grenze zu kindlich und kitschig.

Fünf Regeln, damit es nicht albern wird:

1. Die Welt meint alles ernst. Niemand zwinkert in die Kamera.
2. Witze stehen dort, wo man sowieso liest: Auftrag, Beschreibung, Erfolg, Schild. Sie halten
   das Spiel nie an.
3. Zwei Sätze sind die Obergrenze.
4. Komisch ist das Missverhältnis: winziges Werkzeug, riesiger Wald, sehr korrekte Verwaltung.
5. Keine Memes, keine Kalauer-Namen, kein Slapstick. Niemand wird vorgeführt, auch die Elfen nicht.

## Weiche 3 (O14): Wie wird der Spieler durchs Spiel geführt?

Im Plan steht bisher ein Fähigkeitenbaum (P3-06). Der sagt, was man verbessern kann, aber
nicht, was als Nächstes dran ist.

| Variante | So läuft es | Stärke | Schwäche |
|----------|-------------|--------|----------|
| **A Adventskalender plus Baum** | 24 Türchen sind 24 Meilensteine. Ein Türchen geht auf, wenn das Ziel erreicht ist, nicht nach Uhrzeit. Hinter jedem steckt etwas Neues. Verbesserungen hängen als Kugeln an einem echten Weihnachtsbaum in der Zentrale. Das ist der Fähigkeitenbaum aus dem Plan. | Man weiß immer, was als Nächstes kommt. Rund alle zehn Minuten etwas Neues bei vier Stunden Spielzeit. Türchen 24 ist das Ende. | Die Reihenfolge ist fest. Freiheit gibt es beim Baum, nicht beim Kalender. |
| B Nur der Fähigkeitenbaum | Ein großer Baum mit allen Freischaltungen und Verbesserungen. Der Spieler wählt frei. | Viel Freiheit | Neue Spieler wissen nicht, wohin. Kein Takt für die Story, kein klarer Schluss. |
| C Das Auftragsbuch | An der Zentrale hängen Bestellungen: 40 Bretter für einen Glühweinstand, 6 Balken für eine Brücke. Erfüllte Aufträge schalten Neues frei. | Kurze Ziele, Produkte haben Abnehmer | Wird schnell zur Liste zum Abarbeiten und braucht sehr viele gute Aufträge. |

**Empfehlung: A.** Der Kalender führt, der Baum verbessert. Beides ist Weihnachten ohne Kitsch,
weil es Werkzeuge sind und keine Deko. Aufträge aus C können später dazukommen.

Ein Beispiel für die 24 Türchen. Reihenfolge und Zahlen sind ein erster Wurf und kommen
später in eine Spec. Die Türchen mit Elfen und Häusern setzen Weiche 1 B voraus.

| Türchen | Was den Spieler nervt | Was aufgeht |
|---------|-----------------------|-------------|
| 1 | Start | Nagelfeile, erster Baum, Verkauf |
| 2 | Jeder Baum dauert ewig | Handsäge |
| 3 | Drei Stämme tragen ist wenig | Rodelschlitten |
| 4 | Immer noch zu langsam | Axt |
| 5 | Langholz bringt wenig | Sägebock: Stämme ablängen |
| 6 | Du bist allein | Blockhütte, der erste Elf trägt |
| 7 | Dicke Bäume halten zu viel aus | Kettensäge |
| 8 | Stämme bringen zu wenig | Sägewerk, Bretter |
| 9 | Der Weg wird weit | Rückewagen zum Fahren |
| 10 | Ein Elf reicht nicht | Haus für vier Elfen, die fällen |
| 11 | Alles ist Standard | Der Baum in der Zentrale: Kugeln |
| 12 | Holz liegt überall herum | Sammelplatz und Lager |
| 13 | Späne türmen sich | Heizwerk, Wärme |
| 14 | Fahren frisst deine Zeit | Holz-LKW mit fester Route |
| 15 | Häuser stehen leer da | Schreinerei, Möbel |
| 16 | Um vier ist es dunkel | Lichterketten, Nachtschicht |
| 17 | Stämme liegen tief im Wald | Skidder |
| 18 | Häuser von Hand dauern | Fertighaus-Werk |
| 19 | Elfen fällen zu langsam | Harvester |
| 20 | LKW stauen sich | Förderstrecken |
| 21 | Dünne Tannen sind fast weg | Altwald mit dicken Fichten |
| 22 | Du teilst jeden Elf selbst ein | Vorarbeiter verteilen die Arbeit |
| 23 | Das Dorf hat keine Mitte | Dorfplatz und Markt |
| 24 | Ein Baum fehlt | Der letzte Baum |

## Weiche 4 (O15): Wie tief geht die Produktkette?

Mehr Waren heißt mehr zu tun, aber auch mehr Balance-Arbeit. Gesucht ist der beste Punkt für
ein Spiel von zwei bis vier Stunden.

| Variante | Umfang | Stärke | Schwäche |
|----------|--------|--------|----------|
| A Schlank | 3 Waren, 2 Gebäude: Stamm, Bretter, Haus | Schnell gebaut, sofort verstanden | Nach dem Hauswerk kommt nichts Neues. Nur ein Weg, nichts zu entscheiden. |
| **B Nichts wird weggeworfen** | 9 Waren, 5 Gebäude. Jeder Rest hat einen Zweck: Späne heizen, Tannengrün wird zu Adventskränzen, Möbel machen ein Haus bezugsfertig. | Jedes neue Gebäude löst ein Problem, das das vorige erzeugt hat. Lässt sich stufenweise bauen: erst A, dann das Heizwerk, dann der Rest. | Mehr Zahlen, die zueinander passen müssen |
| C Tief | Wie B, dazu Papier und Geschenkpapier, Pellets, Holzkohle, Strom, drei Holzarten und Güteklassen. Über 15 Waren. | Futter für dreißig Stunden und für Tüftler | Sprengt den ersten Release. Jede Ware braucht Modell, Lager, Transport und Balance. |

**Empfehlung: B, in Stufen gebaut.** C bleibt als Vorrat für Erweiterungen nach dem Release.

Kette B. Eckige Kästen sind Gebäude, runde sind Waren:

```mermaid
flowchart LR
    Baum([Baum]) --> Stamm([Stamm]) --> SW[Sägewerk]
    Baum --> Gruen([Tannengrün]) --> KB[Kranzbinderei] --> Kranz([Adventskranz])
    SW --> Bretter([Bretter])
    SW --> Balken([Balken])
    SW --> Spaene([Späne]) --> HW[Heizwerk] --> Waerme([Wärme: alle Gebäude schneller])
    Bretter --> SCH[Schreinerei] --> Moebel([Möbel])
    Bretter --> HAUS[Hauswerk]
    Balken --> HAUS
    Moebel --> HAUS
    HAUS --> Haus([Haus])
```

Das Sägewerk macht aus Stämmen Bretter oder Balken, Späne fallen immer an. Der Adventskranz
ist ein früher Nebenverdienst.

### Ein Baum, durchgerechnet

Beispielzahlen für Kette B. Die 5 € je Stamm und drei Stämme je Baum sind die heutigen Werte
im Spiel (`game/data/balance.gd`), der Rest ist ein Vorschlag.

| Stufe | Ein Baum bringt | Rechnung |
|-------|-----------------|----------|
| Von Hand | 15 € | 3 Stämme zu je 5 € |
| Mit Sägewerk | 36 € | Je Stamm 4 Bretter in 8 Sekunden, ein Brett bringt 3 €. Dazu 3 Sack Späne. |
| Mit Hauswerk | 80 € | Ein Haus braucht 40 Bretter (10 Stämme), 8 Balken (4 Stämme) und 4 Möbel (1 Stamm). Das sind 15 Stämme, also 5 Bäume. Verkauft bringt es 400 €, oder 4 Elfen ziehen ein. |
| Mit Heizwerk | +25 % Tempo | Die 3 Sack Späne heizen eine Minute lang. So lange arbeiten alle Gebäude ein Viertel schneller. |

Jede Stufe macht einen Baum gut doppelt so viel wert. Das ist der Sprung, den man spüren soll.

## Was noch geht (O16)

Weitere Ideen, jeweils mit dem, woran sie hängen, und einem Vorschlag, wann sie kommen.

| Idee | Was es ist | Woran es hängt | Vorschlag |
|------|------------|----------------|-----------|
| Fundsachen in Bäumen | In manchen Bäumen steckt etwas: ein Handschuh, ein Wunschzettel von 1962, ein Drachen. Alles landet im Fundbüro an der Zentrale. | Macht auch den 900. Baum zu einer kleinen Überraschung | Erster Release |
| Die Nagelfeile bleibt | Sie verschwindet nie aus dem Inventar. Später hängt sie gerahmt in der Zentrale. | Verbindet Anfang und Ende, trägt den Millionärs-Bogen | Erster Release |
| Die Zentrale wächst mit | Erst Bretterbude, dann Kontor, dann Hauptverwaltung mit Fahnenmast | Den Aufstieg sieht man am eigenen Gebäude, nicht nur am Kontostand | Erster Release |
| Baumarten mit Härte | Dünne Tannen am Rand, alte Fichten in der Mitte, eine Riesentanne. Dicke Bäume brauchen besseres Werkzeug und geben mehr Stämme. | Gibt Werkzeug-Stufen und Waldgebieten einen Grund | Erster Release |
| Deko mit Zweck | Lichterketten beleuchten die Nachtschicht, Zuckerstangen sind Wegmarken für LKW, eine Glocke läutet den Schichtwechsel | Weihnachts-Optik, die etwas tut. Nichts ist nur Schmuck. | Erster Release |
| Der fehlende Weihnachtsbaum | Am Ende steht alles, nur für den Dorfplatz gibt es weit und breit keine Tanne mehr. Letzte Aufgabe: eine pflanzen. | Ein Schluss mit Pointe, der zu jeder Story passt | Erster Release |
| Kunden von außen | Ab der Mitte bestellen Auswärtige: ein Ferienhaus, eine Brücke, 200 Adventskränze | Ziele für das Geld, Abnehmer für alles, was das Dorf nicht braucht | Später |
| Tag, Nacht und Wetter | Um vier wird es dunkel, im Schneesturm sieht man wenig. Ohne Licht ruht die Arbeit. | Hängt an Lichterketten und Heizwerk | Später |
| Kantine mit Holzofen | Kakao und Plätzchen machen Elfen schneller. Der Ofen frisst Brennholz. | Zweiter Verbraucher für Holz, Regler für das Tempo der Elfen | Später |
| Baumschule nach dem Ende | Nach dem letzten Baum wird neu gepflanzt, in Reihen. Daraus wird der Endlos-Modus: Weihnachtsbäume ziehen und verkaufen. | Weiterspielen nach dem Schluss, ohne Prestige-Neustart | Später |
| Besuch vom Prüfer | Ab und zu kommt jemand vom Arbeitsschutz und zählt Helme. Wer besteht, bekommt einen Bonus. | Kleine Ereignisse, die den amtlichen Humor tragen | Später |
| Bedürfnisse für jeden Elf | Hunger, Schlaf und Laune pro Elf verwalten | Viel Aufwand, lenkt vom Holz ab. Die Kantine reicht als einfacher Ersatz. | Raus |
| Schwankende Marktpreise | Preise für Holz und Bretter ändern sich laufend | Macht die Wirkung von Verbesserungen unklar. Feste Preise sind besser lesbar. | Raus |
| Zeitdruck bis Heiligabend | Eine echte Frist, nach der das Spiel verloren ist | Passt nicht zum entspannten Aufbauen. Türchen gehen nach Ziel auf, nicht nach Uhr. | Raus |
| Stromnetz mit Leitungen | Gebäude brauchen Strom, der über Masten verteilt wird | Ein eigenes Spiel im Spiel. Wärme aus dem Heizwerk erfüllt denselben Zweck einfacher. | Raus |

## Und die Story?

Bleibt offen und wird zu dritt entschieden (O1). Die zehn Ideen stehen unverändert in
[KONZEPT.md](../KONZEPT.md). Die Story muss am Ende nur vier Fragen beantworten:

1. Warum muss wirklich jeder Baum weg?
2. Wer ist der Spieler, und warum fängt er mit einer Nagelfeile an?
3. Warum brauchen die Helfer Häuser? (Falls Weiche 1 auf B bleibt.)
4. Was passiert, wenn der letzte Baum fällt?

Hinweis: Grinch und Rudolph sind geschützte Figuren. Die Ideen 4 und 7 brauchen für Steam
eigene Namen. Weihnachtsmann, Osterhase, Elfen und Rentiere sind frei. Das ist eine
Einschätzung, keine Rechtsberatung.

## Wie es weitergeht

1. Marco, Emre und Alexandros tragen ihre Wahl unter O12 bis O16 ein.
2. Was entschieden ist, wandert als E-Nummer in die Entscheidungen und wird in
   [KONZEPT.md](../KONZEPT.md) und [PLAN.md](../PLAN.md) eingearbeitet.
3. Zahlen und Reihenfolge der Türchen bekommen eine Spec unter `docs/specs/`.

## Quellen

Alle wurden nur als Suchergebnis gelesen, nicht im Volltext geprüft.

- Bewertungen von Holzfäller-Simulationen: https://store.steampowered.com/app/763100,
  https://store.steampowered.com/app/267610/Woodcutter_Simulator_2013,
  https://gamebrain.co/game/lumberjacks-dynasty,
  https://www.thexboxhub.com/lumberjacks-dynasty-review/
- Kurze Aufbauspiele mit Ende und kleinem Preis: https://www.wasdland.com/games/short/,
  https://itch.io/post/12875461, https://appmagic.rocks/research/idle-steam-games-2026
- Engpass vor Lösung, Automation:
  https://leafwing-studios.github.io/Emergence/high-level/genre-analysis.html,
  https://supercraft.host/article/factorio-automation-constraints/
- Freischaltungen und Tempo:
  https://dev.to/aguier/i-built-7-idle-games-in-30-days-what-i-learned-about-incremental-design-5d3f,
  https://bugnet.io/blog/how-to-design-a-games-progression-pacing
- Humor und Satire in Spielen:
  https://www.pcgamer.com/corporate-satire-in-games-isnt-funny-anymore,
  https://www.nme.com/features/corporate-criticism-and-satire-are-rife-in-games-these-days-but-to-what-end-3003503
