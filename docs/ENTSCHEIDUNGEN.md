# Entscheidungen und offene Punkte

Stand: 16.12.2026. Diese Datei ist die verbindliche Liste. Wer etwas ändern will,
schreibt eine Anmerkung unter den Punkt oder öffnet einen Pull Request.

**Wichtig:** Die Entscheidungen unten hat Alexandros am 16.12.2026 allein und
freihändig getroffen, damit die Arbeit starten kann. Marco und Emre haben sie
noch nicht bestätigt. Anmerkungen sind ausdrücklich erwünscht.

## Getroffene Entscheidungen

| Nr. | Thema | Entscheidung | Begründung |
|-----|-------|--------------|------------|
| E1 | Ziel | Das Spiel soll auf Steam erscheinen. Das hat klare Priorität. | Großes Ziel des Teams |
| E2 | Engine | Godot 4 (aktuell 4.8) | Editor, Physik und Steam-Export sind eingebaut, kostenlos, MIT-Lizenz |
| E3 | Sprache | GDScript | Am besten in Godot eingebunden und dokumentiert |
| E4 | Kamera | Ego-Sicht | Passt zum Vorbild der großen 3D-Fabrikspiele |
| E5 | Spielgefühl | Aktiv spielen, bis die Fabrik die Arbeit abnimmt. Kein reines Idle-Spiel, vorerst kein Prestige. | Der Weg von Handarbeit zur Automation ist der Kern |
| E6 | Grafik | Low-Poly. Erst einfache Formen aus dem Code, später Asset-Packs mit freier Lizenz (CC0). | Schnell sichtbar, später hübsch |
| E7 | Spieler | Nur Einzelspieler | Hält den Aufwand klein |
| E8 | Zeitplan | Kein festes Datum. Das Team baut nebenbei. | Hobby-Projekt |
| E9 | Repo | Das 3D-Spiel liegt in diesem Repo im Ordner `game/`. | Alles an einem Ort |
| E10 | Branches | Gemeinsamer Arbeitsbranch `dev`. `main` bleibt vorerst beim 2D-Clicker, der weiter live geht. | Niemand zerschießt die Live-Seite |
| E11 | 2D-Clicker | Bleibt erst einmal unverändert auf `main`. | Funktioniert und ist online |
| E12 | Umsetzung | Der Code wird überwiegend mit KI-Werkzeugen geschrieben. | Erfahrung im Team: App-Entwicklung und viel Java, wenig Spiele-Entwicklung |
| E13 | Projektregeln | Die meisten Regeln aus `PROJECT_RULES.md` gelten auch für das 3D-Spiel, aber nicht alle. Welche genau, ist offen (siehe O3). | "Kein Build, keine Abhängigkeiten" passt nicht zu einer Engine |
| E14 | Browser-Prototyp | Der Three.js-Prototyp in `3d/` ist nur ein Anschauungsbeispiel und wird nicht weitergebaut. | Steam-Ziel spricht für Godot |
| E15 | Arbeitsweise | Erst klären und Beispiele zeigen, dann Spec, dann Tests, dann Code. Unit-Tests mit GUT, Rauchtest, Selberspielen. Details in [ARBEITSWEISE.md](ARBEITSWEISE.md). Das Klären und Beispiele-Zeigen ist Alexandros' Workflow, Marco und Emre handhaben das, wie sie wollen. (Alexandros, 16.12.2026) | Gute Erfahrung mit spec- und testgetriebener Arbeit bei einer früheren App |
| E16 | Projektregeln für das Spiel | `PROJECT_RULES.md` und `TECH_STACK.md` gelten nur für den 2D-Clicker. Für `game/` gilt, was in `AGENTS.md` steht. Von dort übernommen sind: ein Skript hat eine Aufgabe, Fehler werden behandelt statt verschluckt, das Commit-Format und feste Fertig-Kriterien. Löst O3 und ersetzt den offenen Teil von E13. (Alexandros, 16.12.2026) | "Gelten großteils" ist für Menschen und KI keine brauchbare Regel |
| E17 | KI-erzeugte Inhalte | Alles, was Spieler sehen, hören oder lesen und was mit KI erzeugt wurde (Bilder, Modelle, Ton, Musik, Story-Text, Übersetzung), wird in `game/assets/LIZENZEN.md` vermerkt. Code zählt nicht dazu. (Alexandros, 16.12.2026) | Steam fragt vor dem Release danach ([Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)) |
| E18 | Richtung | Es gibt mehrere Holzarten, nicht nur Tannen. Weihnachten ist ein Touch, der sehr gefällt, aber kein Korsett: Das Spiel soll das ganze Jahr über passen und spielbar sein. "Santas Tannenfabrik" ist nur ein Arbeitstitel (siehe O5). (Alexandros, 16.12.2026) | Ein reines Weihnachtsspiel verkauft sich nur im Dezember, und der Name legt das Spiel auf Tannen fest |
| E18 | Grafik-Treiber unter Windows | Direct3D 12 statt Vulkan (`rendering_device/driver.windows` in `project.godot`). (16.12.2026) | Godot empfiehlt das seit 4.6 und stellt neue Projekte so ein. Auf Alexandros' Intel-Grafik stürzte Vulkan mit "device was lost" ab, sobald zwei Godot-Fenster offen waren, mit Direct3D 12 nicht. |
| E19 | Licht-Stimmung | Goldene Abendsonne als Standard. Klarer Wintertag und blaue Stunde bleiben in `game/data/moods.gd` wählbar. (Alexandros, 16.12.2026) | Aus drei Bildern nebeneinander gewählt. Erste Stufe aus O17, kostet nichts. |
| E20 | Erstes Fahrzeug | Rückewagen mit Kran, weil man ihn aus der echten Forstarbeit kennt. Beladen wird zuerst von Hand, der Kran lädt später selbst. (Alexandros, 16.12.2026) | Fahrzeuge sollen sich an echten Maschinen orientieren. |
| E22 | Laden | Stufenleiter: je Reihe eine Kette aus Kreisen mit Icons, gekauft ist grün, kaufbar gold, der Rest gesperrt. Die Icons sind selbst gezeichnet und flach in zwei Tönen. (Alexandros, 17.12.2026) | Aus drei Entwürfen gewählt (Stufenleiter, Kacheln, Liste). Man sieht auf einen Blick, wo man steht und was als Nächstes kommt. |
| E23 | Belohnungsmomente | Zwei Dinge zusammen: Unter dem Kontostand steht immer das nächste Ziel aus dem Laden mit Balken ("Nächstes Ziel"), und beim Verkauf tickt der Erlös Schritt für Schritt aufs Konto mit der Summe am Ende ("Zahltag"). Prämien für Zwischenziele beim Fällen sind bewusst nicht gebaut, weil sie O14 vorgreifen. Die Einzelheiten hat Claude ohne Rückfrage nach eigener Empfehlung festgelegt, sie stehen mit dem Weg zurück in [specs/belohnung.md](specs/belohnung.md). (Alexandros, 17.12.2026: "mach einfach" auf die Empfehlung) | Aus drei Entwürfen. Beides macht spürbar, wofür man schuftet, ohne die Balance zu ändern. |
| E24 | Arbeiter steuern (`P4-01`) | Revier mit Fahne: Der Spieler steckt eine Fahne in den Wald, die Elfen arbeiten im Kreis darum. (Alexandros, 21.12.2026: "ja mach so wie du es empfiehslt" auf die fünf Empfehlungen, gilt für E24 bis E28) | Variante B aus drei Entwürfen (`docs/entwuerfe/phase4-automation/`). Der Weg entscheidet über den Ertrag, und es braucht kaum Menü. Spec: [specs/elfen.md](specs/elfen.md). |
| E25 | Aussehen der Elfen (`P4-01`) | Forst-Elf. (Alexandros, 21.12.2026) | Figur B aus drei Figuren. |
| E26 | Holz-LKW (`P4-03`) | Ein Ladeplatz: Der Spieler stellt ein Schild auf, der LKW fährt fest Ladeplatz, Sägewerk, Zentrale. (Alexandros, 21.12.2026) | Variante A. Eine einzige Entscheidung, keine freie Wegfindung. Ein Fahrplan kann später dazukommen. |
| E27 | Lager (`P4-04`) | Polter mit festen Plätzen (120, 240, 480). Ist es voll, wartet, wer Holz bringt, und kein Stamm geht verloren. Der Ausbau ist ein Kaufziel. (Alexandros, 21.12.2026) | Variante B. Das Sägewerk arbeitet schon so, und ein Stau wird verständlich. Spec: [specs/lager.md](specs/lager.md). |
| E28 | Übersicht (`P4-05`) | Lampen an den Gebäuden (A) und dazu eine Meldung mit Wegweiser, wenn etwas stockt (C). (Alexandros, 21.12.2026) | Kein Menü nötig, und man bekommt einen Stau auch aus der Ferne mit. Die Tafel (B) lohnt erst bei längeren Ketten. Spec: [specs/uebersicht.md](specs/uebersicht.md). |
| E29 | Elfen-Hütte (`P4-02`) | Hütten sind nur die Unterkunft. Jeder Elf wird einzeln gegen einen Preis eingestellt und bekommt einen festen Lohn. Fehlt das Geld, machen alle Pause, keiner kündigt. (Vorgabe von Alexandros, 21.12.2026. Marco und Emre haben sich zu O12 noch nicht eingetragen, deshalb leicht rücknehmbar gebaut.) | Man entscheidet selbst, wann welche Kosten dazukommen, und ein leeres Konto macht nichts kaputt. Preise und Lohn sind Vorschläge von Claude. Spec: [specs/elfenhuette.md](specs/elfenhuette.md). |
| E30 | Größe des Waldes (`P4-11`) | Rund 2.000 Bäume statt 380, der Wald wächst nicht nach. (Alexandros, 22.12.2026: "Ja mach mal mehr bäume") | Zwölf Elfen fällten den alten Wald in gut einer halben Stunde leer. Der ganze Wald soll fallen, deshalb kein Nachwachsen. |
| E31 | Baumarten und ihr Zweck (`P5-05`, `P5-07`, `P5-08`) | Vier Arten in weichen Gegenden, nach außen wertvoller, überall ein paar andere dazwischen. Damit jede Art gebraucht wird, gibt es Aufträge an der Zentrale, und Ausbauen kostet auch Holz. (Alexandros, 22.12.2026: "soll alles einen zweck haben sonstbaut man ja nur das teuer ab", zu Aufträgen und Holz fürs Ausbauen: "ja a und b ganz gut") | Abwechslung und ein Grund, weiter hinauszugehen, ohne dass nur noch Eichen zählen. Die Zahlen sind Vorschläge von Claude. O12 und O14 bleiben offen, die Aufträge schalten nichts frei. Specs: [specs/baumarten.md](specs/baumarten.md), [specs/auftraege.md](specs/auftraege.md). |
| E32 | Wie wir über offene Teamfragen entscheiden | Alexandros entscheidet das meiste selbst, Marco und Emre geben Rückmeldung, sobald sie das Spiel als Ganzes spielen. Alles ist noch MVP und wird dokumentiert. (Alexandros, 22.12.2026) | So bleibt nichts liegen. Weil alles dokumentiert und einzeln zurücknehmbar ist, geht nach der Rückmeldung nichts verloren. |
| E33 | Harvester: wer fährt (`P5-02`) | Erst der Spieler selbst, später setzt er einen eingestellten Elf ans Steuer, der im Revier der Fahne arbeitet. (Alexandros, 22.12.2026: "Ja genau wi du empfiehlst", gilt für E33 bis E36) | Variante C aus drei Entwürfen. Erst aktiv spielen, dann automatisieren (E5). |
| E34 | Skidder (`P5-02`) | **Vorläufig:** Der Harvester legt Bündel ab, der Skidder zieht ein ganzes Bündel auf kurzem Weg ins Polter. Der Rückewagen bleibt für weite Wege, Bretter und Verkauf. (Alexandros, 22.12.2026) | Variante A. Alexandros denkt noch darüber nach, wie nützlich der Rückewagen daneben ist. Deshalb hängen beide Rollen nur an Zahlen in `game/data/balance.gd` (`SKIDDER`, `VEHICLE`). |
| E35 | Fällen mit dem Harvester (`P5-02`) | Baum anschauen, ein Klick, den Rest macht die Maschine. (Alexandros, 22.12.2026) | Variante A. Schnell und ohne Übung, gut für hunderte Bäume. |
| E36 | Aussehen der Maschinen (`P5-02`) | Radharvester mit sechs Rädern, grün und gelb wie der Rückewagen. Skidder mit großen Rädern, Schild und Greifer. (Alexandros, 22.12.2026) | Variante A. Vorbild sind echte Forstmaschinen (E20). |
| E37 | Schreinerei: was sie baut (`P5-01`) | Das Holz entscheidet: Tanne wird ein Schaukelpferd, Kiefer ein Schrank, Birke ein Stuhl, Eiche ein Tisch. Immer acht Bretter einer Art, kein Menü. (Alexandros, 30.12.2026, gewählt im Auswahldialog, gilt für E37 bis E40) | Variante C aus drei Entwürfen. Jede Holzart bekommt ihren eigenen Zweck, ohne dass man etwas einstellt. |
| E38 | Fertighaus-Werk: wie ein Haus entsteht (`P5-01`) | Es wächst sichtbar auf dem Hof, aus 60 Brettern und 4 Möbeln. Eine Tafel zeigt von Anfang an, was noch fehlt. (Alexandros, 30.12.2026) | Variante A. Man sieht im Vorbeigehen, wie weit es ist, und es läuft ohne den Spieler. |
| E39 | Was mit dem fertigen Haus passiert (`P5-01`) | Der Spieler entscheidet: Ohne Zutun wird es verkauft, mit E behält er es und stellt es als Unterkunft für vier Elfen auf, höchstens dreimal. Eingestellt wird wie bisher einzeln. (Alexandros, 30.12.2026) | Variante C. Entspricht bei O12 der Wahl je Haus aus B, aber mit Einstellen gegen Geld (E29). Die Grenze von drei schont den Wald. |
| E40 | Aussehen von Schreinerei und Werk (`P5-01`) | Rot wie das Sägewerk, helle Rahmen, Schnee auf dem Dach, gelber Portalkran über dem Hof. (Alexandros, 30.12.2026) | Variante A. Man erkennt sofort, was zum Betrieb gehört. Der neue Look kommt mit `P6-01`. |
| E41 | Förderstrecken: was sie verbinden (`P5-03`) | Die ganze Kette: Polter, Sägewerk, Schreinerei, Fertighaus-Werk. Jede der drei Strecken kauft man einzeln. (Alexandros, 30.12.2026, gewählt im Auswahldialog, gilt für E41 bis E45) | Variante B aus drei Entwürfen. Das meiste bringt die erste Strecke, die übrigen lohnen sich mit mehr Elfen. |
| E42 | Förderstrecken bauen (`P5-03`) | Zwei Klicks: Start und Ziel anklicken. Der Preis steht vorher da, um Bäume und Gebäude geht die Strecke von selbst herum. (Alexandros, 30.12.2026) | Variante A. Kein genaues Zielen und nichts, was man verbauen kann. |
| E43 | Holz-LKW neben den Strecken (`P5-03`) | Er macht, was übrig ist: Wo eine Strecke liegt, lässt er die Finger davon. Er liefert, wo eine fehlt, und verkauft den Rest. (Alexandros, 30.12.2026) | Variante A. Gemessen brächte eine einzelne Strecke sonst weniger als gar keine. |
| E44 | Aussehen der Förderstrecken (`P5-03`) | Seilbahn: Das Holz hängt an Seilen zwischen Masten, LKW und Elfen gehen darunter durch. (Alexandros, 30.12.2026) | Variante C. So etwas gibt es im echten Forst (E20), und am Boden bleibt alles frei. Im Spiel heißt sie Seilbahn. |
| E45 | Sägewerk Stufe 4 (`P5-03`) | Doppelt so schnell wie Stufe 3, für 6.000 € und 30 Birkenstämme. (Alexandros, 30.12.2026) | Variante B. Ohne sie bremst ab etwa 40 Stämmen je Minute die Säge, und die Strecken brächten wenig. |
| E46 | Reihenfolge bis zum großen Test | Erst alle Mechaniken einbauen, dann das neue Design mit mindestens 30 Bildern pro Sekunde auf seinem Laptop, dazu eine deutlich lebhaftere Welt und Easter Eggs. Danach testet Alexandros selbst. (Alexandros, 30.12.2026) | Ob es Spaß macht, zeigt sich erst, wenn alles zusammen da ist. |
| E47 | Ziele im Spiel (`P5-04`) | Beförderungen: sieben Stellen vom Praktikum bis zum Vorstand. Oben links stehen immer zwei oder drei klare Aufgaben, sind alle geschafft, gibt es eine Beförderung mit Ton und kleiner Prämie. Keine Briefe, kein Ende, nichts wird gesperrt. (Alexandros, 31.12.2026: "ja hier dann eher wie empfohlen A", und auf die Frage, ob die Ziele auch ganz ohne Geschichte jetzt schon kommen sollen: Ja) | Variante A aus drei Entwürfen. Man weiß immer, was als Nächstes kommt, und kann trotzdem machen, was man will. Spec: [specs/befoerderungen.md](specs/befoerderungen.md). O14 bleibt offen, bis Marco und Emre sich eingetragen haben. |
| E48 | Story ganz ans Ende | Erst Gameplay und Spielgefühl, die Story kommt sehr weit hinten. Das ändert die Reihenfolge aus E46: Die Story ist keine der nächsten Mechaniken mehr, sondern der letzte Punkt. (Alexandros, 31.12.2026: "lass die story erst am ende machen gameplay und das sichs geil spielt wichtiger die story ist serh weit hinten in der order") | Ein Spiel, das sich gut anfühlt, trägt auch ohne Geschichte. O1 und O13 bleiben offen. |
| E49 | Sammelobjekte: was es ist (`P3-13`) | Ein festes Set aus zwölf Stück Weihnachtsschmuck, jedes hängt an einem Baum im Wald. Baum fällen, das Stück fällt in den Schnee, drüberlaufen. (Alexandros, 31.12.2026, gewählt im Auswahldialog) | Variante A aus drei Entwürfen. Gesammelt wird mit dem, was man ohnehin tut. Verloren geht nichts: Fällt ein Elf oder der Harvester den Baum, liegt das Stück am Stumpf und wartet. Spec: [specs/sammelobjekte.md](specs/sammelobjekte.md). |
| E50 | Sammelobjekte: wie man sie findet (`P3-13`) | Es funkelt von Weitem, und von Nahem klingelt es leise. Keine Karte, kein Hinweis auf einer Tafel. (Alexandros, 31.12.2026, gewählt im Auswahldialog) | Variante A. Finden soll eine Überraschung bleiben, oben links stehen schon genug Aufgaben. |
| E51 | Sammelobjekte: wo man sie ansieht (`P3-13`) | An einer eigenen kleinen Tanne neben der Zentrale. Sie steht am Anfang kahl da, jedes gefundene Stück hängt daran, ein Schild zählt mit. (Alexandros, 31.12.2026, gewählt im Auswahldialog) | Variante A. Man kommt bei jedem Verkauf daran vorbei und sieht das Set wachsen, ohne ein Menü zu öffnen. |
| E52 | Sammelobjekte: Belohnung (`P3-13`) | Sind alle zwölf da, gibt es die goldene Nagelfeile: ein Strich, und jeder Baum fällt, auch die Eiche. Sie ersetzt das Werkzeug in der Hand. Dazu geht am Baum die Lichterkette an. (Alexandros, 31.12.2026, gewählt im Auswahldialog) | Variante A. Das schwächste Werkzeug vom Anfang wird das stärkste. Harvester und Elfen bleiben nützlich, denn laufen und tragen muss man weiter. |
| E21 | Sägewerk und Bauen | Rote Sägehütte mit Förderband. Gebäude werden frei platziert, mit Umriss, auf gerodetem Boden. (Alexandros, 16.12.2026) | Aus drei Entwürfen gewählt. Frei platzieren passt zu einer Fabrik, die man selbst anlegt. |

## Entscheidungsliste für uns drei

Alle offenen Punkte auf einen Blick, mit Empfehlung. Abhaken, sobald ihr drei euch einig seid.
Die Einzelheiten und die Zeilen für eure Namen stehen weiter unten beim jeweiligen Punkt.
Nichts davon bremst die laufende Arbeit am MVP.

**Vor Phase 3 klären** (bestimmt, was als Nächstes gebaut wird):

- [ ] **O9 Bestätigung:** Marco und Emre sind mit E1 bis E18 einverstanden, darunter Godot, Ego-Sicht und die Regeln fürs 3D-Spiel (E16). Empfehlung: bestätigen oder einzelne Punkte nennen.
- [ ] **O12 Wofür das Holz gebraucht wird.** Empfehlung: B, das Dorf wächst mit.
- [ ] **O14 Wie der Spieler geführt wird.** Empfehlung: A, Meilensteine als Türchen plus Baum. Dabei E18 beachten: Das muss auch im Juli passen.
- [ ] **O15 Wie tief die Produktkette geht.** Empfehlung: B, in Stufen gebaut.
- [ ] **O10 Wie Szenen entstehen.** Empfehlung: Variante 2, Mischform.
- [ ] **O17 Optik und Assets.** Empfehlung: erst Licht und Stimmung, dann freie Packs zur Probe.

**Kann warten, sollte aber nicht liegen bleiben:**

- [ ] **O13 Humor-Ton.** Empfehlung: A trocken-amtlich, B sparsam.
- [ ] **O16 Weitere Ideen einsortieren.** Empfehlung: die Einteilung aus dem Vorschlag übernehmen.
- [ ] **O5 Name.** "Santas Tannenfabrik" ist nur Arbeitstitel. Empfehlung: drei bis fünf Vorschläge sammeln, die auf Deutsch und Englisch funktionieren und zu E18 passen.
- [ ] **O4 Englisch.** Empfehlung: Deutsch zuerst, Englisch vor der Steam-Seite. Technisch ist es vorbereitet.
- [ ] **O2 Wer übernimmt was.** Empfehlung: je eine Person für Spiellogik, Welt und Modelle, Menüs und Ton.
- [ ] **O11 Ordner aufräumen.** Empfehlung: beides machen, den Clicker-Umzug zusammen mit O7.

**Erst später nötig:**

- [ ] **O1 Story.** Kommt ganz ans Ende (E48). Entscheidung zu dritt, bevor sie gebaut wird. Drei ausgearbeitete Entwürfe liegen in `docs/entwuerfe/story/`.
- [ ] **O6 Umfang und Preis.** Empfehlung: klein und günstig, zwei bis vier Stunden Spielzeit.
- [ ] **O7 Wann `dev` nach `main` kommt.** Empfehlung: nach Phase 2, sobald der Testlauf so angepasst ist, dass `game/` die Live-Seite nicht stört.
- [ ] **O8 Steam-Konto.** Erst ab Phase 4 nötig.

O3 ist mit E16 entschieden und steht nur noch zum Nachlesen unten.

## Offene Punkte

Bitte Anmerkungen direkt unter den jeweiligen Punkt schreiben, mit Namen.

### O1 Story: Warum holzt man alles ab?

Zehn Vorschläge stehen in [KONZEPT.md](KONZEPT.md). Der Vorschlag "Santa ist pleite"
ist abgelehnt. Die Entscheidung fällt gemeinsam und blockiert Phase 1 bis 4 nicht.

- Alexandros (16.12.2026): Bleibt offen, es bleibt bei den zehn Ideen. Vieles wirkt schnell
  kitschig, das soll die Story nicht sein. Welche vier Fragen die Story beantworten muss,
  steht in [entwuerfe/vier-weichen.md](entwuerfe/vier-weichen.md).
- Hinweis: Grinch und Rudolph sind geschützte Figuren. Die Ideen 4 und 7 brauchen für Steam
  eigene Namen. Das ist eine Einschätzung, keine Rechtsberatung.
- Alexandros (31.12.2026), nachdem er die Entwürfe in `docs/entwuerfe/story/` gesehen hat: "lass die story erst am ende
  machen gameplay und das sichs geil spielt wichtiger die story ist serh weit hinten in der order" (E48). Dazu, wie das
  Spiel ausgeht: "kein plan". Eine Geschichte ist damit nicht gewählt.
- Marco:
- Emre:

### O2 Wer übernimmt was?

Noch unklar und laut Alexandros nachrangig, weil der Code überwiegend mit KI entsteht.
Sinnvoll wäre trotzdem je eine verantwortliche Person für Spiellogik, Welt und
Modelle sowie Menüs und Ton, damit Entscheidungen nicht liegen bleiben.

- Anmerkungen:

### O3 Welche Projektregeln gelten für das 3D-Spiel?

Vorschlag: SOLID, ein Skript pro Aufgabe, Fehlerbehandlung, Commit-Format und
Definition of Done gelten weiter. Die Regeln zu HTML, Inline-Skripten und
"kein Build" gelten nur für den 2D-Clicker.

- Entschieden mit E16 (Alexandros, 16.12.2026). Marco und Emre bestätigen das über O9.
- Anmerkungen:

### O4 Sprache im Spiel

Steam erwartet in der Praxis Englisch. Vorschlag: Texte von Anfang an über
Übersetzungsdateien führen, Deutsch und Englisch.

- Anmerkungen:
  - Alexandros, 16.12.2026: Deutsch zuerst. Englisch kommt später dazu, falls nötig, sinnvoll ist es
    schon. Technisch ist das vorbereitet (`game/data/texte.csv`, eine Spalte pro Sprache).

### O5 Name des Spiels

Arbeitstitel ist "Santas Tannenfabrik". Für Steam sollte der Name auch auf
Englisch funktionieren.

- Alexandros (16.12.2026): Der Name gefällt mir nicht, er bleibt nur Arbeitstitel.
- Hinweis: Der neue Name sollte zu E18 passen, also weder nur Tannen noch nur Weihnachten meinen.
- Anmerkungen:

### O6 Umfang und Preis des ersten Releases

Vorschlag: klein und günstig starten, ein Waldgebiet, Spielzeit zwei bis vier
Stunden, dann ausbauen.

- Anmerkungen:

### O7 Wann kommt `dev` nach `main`?

Vorschlag: sobald Phase 2 fertig ist. Vorher muss die CI-Pipeline angepasst
werden, damit der Ordner `game/` die Live-Seite nicht stört.

- Anmerkungen:

### O8 Steam-Konto

Wer legt das Steamworks-Konto an und zahlt die einmalige Gebühr von
100 US-Dollar? Erst ab Phase 4 nötig.

- Anmerkungen:

### O9 Bestätigung durch das Team

Marco und Emre: Seid ihr mit E1 bis E18 einverstanden?

- Marco:
- Emre:

### O10 Wie entstehen Szenen: im Editor, als Text oder aus Code?

Die Regel hieß bisher "Szenen möglichst im Godot-Editor ändern". Gebaut wird aber fast
alles im Code, zum Beispiel erzeugt `menu.gd` das ganze Menü in 386 Zeilen. Drei Wege:

| Variante | So läuft es | Vorteil | Nachteil |
|----------|-------------|---------|----------|
| 1 Alles aus Code | Wie heute: Skripte erzeugen Menüs und Modelle | KI arbeitet schnell, kaum Konflikte in Szenen-Dateien | Niemand kann im Editor etwas verschieben, Skripte werden lang |
| 2 Mischform | Logik und Erzeugtes (Wald, Formen) bleibt Code. Menüs, Anzeigen und Gebäude werden `.tscn`. Die KI darf `.tscn` als Text schreiben und prüft danach mit Import, Rauchtest und Bildschirmfoto | Menschen können im Editor nachbessern, Skripte bleiben kurz | Szenen-Dateien brauchen Absprache, wer gerade dran ist |
| 3 Szenen nur von Hand im Editor | Wie die alte Regel wörtlich lautet | Sauberste Szenen | Passt nicht zu E12, weil die KI fast alles baut |

Vorschlag: Variante 2. Bis zur Entscheidung fragt die KI vor einer neuen Szene nach.

- Anmerkungen:

### O11 Ordner aufräumen

Zwei Umzüge, die bestehende Dateien verschieben und deshalb abgesprochen sein müssen:

1. **Im Spiel nach Mechanik statt nach Dateityp**, ab Phase 3. Jede Mechanik bekommt einen
   Ordner mit Szene, Skript und Daten, zum Beispiel `game/buildings/sawmill/`. Die
   Godot-Doku empfiehlt, Dateien nah an ihrer Szene abzulegen. Der Umzug passiert einmal,
   an einem Tag, an dem sonst niemand am Spiel arbeitet.
2. **Den 2D-Clicker in einen Ordner `clicker/`**, zusammen mit O7. Im Hauptordner liegen
   sonst `js/`, `css/`, `scripts/` und `index.html` neben dem Spiel. Das ändert Marcos
   Live-Seite und ist seine Entscheidung.

- Anmerkungen:

### O12 bis O16: Vier Weichen für das Konzept

Das Konzept hat ein gutes Gerüst, aber die Teile hängen noch nicht zusammen: Holz wird nur
verkauft, Gebäude gibt es nur fürs Geld. Dazu liegt ein ausgearbeiteter Vorschlag mit
Varianten, Beispielen und Recherche vor (Claude im Auftrag von Alexandros, 16.12.2026):

- Zum Lesen: [entwuerfe/vier-weichen.md](entwuerfe/vier-weichen.md)
- Zum Durchklicken: `docs/entwuerfe/vier-weichen.html` nach dem Pull im Browser öffnen

Alexandros entscheidet diese Punkte nicht allein. Bitte jeweils Buchstabe und Namen eintragen.
Die Punkte blockieren Phase 2 nicht. O12, O14 und O15 sollten vor Phase 3 geklärt sein, weil
sie bestimmen, welche Gebäude gebaut werden.

### O12 Wofür wird das Holz gebraucht?

| Variante | Kurz |
|----------|------|
| A Nur fürs Geld | Alles wird verkauft, wie heute |
| B Das Dorf wächst mit | Jedes gebaute Haus bringt vier Elfen, die mitarbeiten. Das Dorf entsteht auf dem Kahlschlag. Je Haus die Wahl: einziehen lassen oder verkaufen. |
| C Die Großbaustelle | Ein riesiges Bauwerk verlangt Lieferungen in Etappen |

Vorschlag: B, weil nur dort Fällen, Verarbeiten, Bauen und Helfer ein Kreis sind.

- Marco:
- Emre:
- Alexandros (21.12.2026), dazu, wie die Elfen ins Spiel kommen: "man baut hütten für die aber die
  spawnen nicht durch das aufbauen der hütte sondern man muss die eben auch einstellen für einen
  bestimmten preis und die kriegen halt nen fixen lohn irgendwie so". Also abweichend von B: Die Hütte ist
  nur die Unterkunft, jeder Elf wird einzeln gegen einen Preis eingestellt und bekommt danach einen festen Lohn.
  Das ist seine Meinung. O12 bleibt offen, bis Marco und Emre sich eingetragen haben.
  Gebaut ist es so schon (`P4-02`, E29), als ein Commit, der sich zurücknehmen lässt.
  Seit dem 30.12.2026 kommt mit E39 die Wahl je Haus dazu: verkaufen oder als Unterkunft aufstellen (`P5-01`).
  Marco und Emre fehlen hier weiter.

### O13 Welcher Humor-Ton?

| Variante | Beispiel: der erste Baum mit der Nagelfeile |
|----------|---------------------------------------------|
| A Trocken-amtlich | "Baum 1 von 2.000 gefällt. Dauer: 48 Sekunden. Bei diesem Tempo fertig in 27 Stunden. Pausen nicht eingerechnet." |
| B Lakonische Stimme | "Ein Baum. Mit einer Nagelfeile. Ich sag dazu nichts." |
| C Herzlich-schräg | "Juhu, dein erster Baum! Die anderen Tannen zittern schon!" |

Vorschlag: A als Grundton, B sparsam für große Momente. Dazu fünf Regeln gegen Albernheit,
siehe Vorschlag.

- Marco:
- Emre:
- Alexandros (31.12.2026): "später klären"

### O14 Wie wird der Spieler durchs Spiel geführt?

| Variante | Kurz |
|----------|------|
| A Adventskalender plus Baum | 24 Türchen als Meilensteine, die nach Ziel aufgehen, nicht nach Uhrzeit. Verbesserungen hängen als Kugeln an einem Weihnachtsbaum in der Zentrale (das ist der Fähigkeitenbaum aus P3-06). |
| B Nur der Fähigkeitenbaum | Freie Wahl, wie bisher geplant |
| C Das Auftragsbuch | Bestellungen an der Zentrale schalten Neues frei |

Vorschlag: A. Man weiß immer, was als Nächstes kommt, und Türchen 24 ist das Ende.

- Marco:
- Emre:
- Alexandros (31.12.2026): Beförderungen statt Türchen, siehe E47. Zur Wahl standen Beförderungen, 24 Türchen und nur der
  Wald als Ziel (`docs/entwuerfe/story/`, Frage 3). Gebaut ist es so schon (`P5-04`), als ein Commit, der sich zurücknehmen
  lässt. Vom Fähigkeitenbaum (`P3-06`) ist damit nichts entschieden.

### O15 Wie tief geht die Produktkette?

| Variante | Umfang |
|----------|--------|
| A Schlank | 3 Waren, 2 Gebäude: Stamm, Bretter, Haus |
| B Nichts wird weggeworfen | 9 Waren, 5 Gebäude: dazu Balken, Späne fürs Heizwerk, Tannengrün für Adventskränze, Möbel |
| C Tief | Über 15 Waren mit Papier, Pellets, Strom, Holzarten |

Vorschlag: B, in Stufen gebaut. Erst A, dann das Heizwerk, dann der Rest.

- Marco:
- Emre:
- Alexandros (30.12.2026): Mit E37 und E38 sind Möbel und Häuser gewählt (`P5-01`), also mehr als A. Heizwerk, Balken
  und Tannengrün aus B sind damit nicht entschieden.

### O16 Weitere Ideen: Was kommt wann?

15 Ideen mit Vorschlag "Erster Release", "Später" oder "Raus" stehen im Vorschlag unter
"Was noch geht", zum Beispiel Fundsachen in Bäumen, Deko mit Zweck und die Baumschule nach
dem Ende. Bitte eintragen, was ihr anders einsortieren würdet.

- Marco:
- Emre:
- Alexandros:

### O17 Optik und Assets: Wie wird das Spiel schöner?

Der Stil ist Low-Poly (E6). Offen ist, wie es sauberer und schöner wird und woher die Modelle
kommen. Der Vorschlag mit Kosten, Lizenzen und Beispielbildern steht in
[entwuerfe/optik-und-assets.md](entwuerfe/optik-und-assets.md).

| Weg | Kurz | Kosten |
|-----|------|--------|
| A Weiter aus Code | Wie heute, bleibt klobig | 0 € |
| B Freie Packs (CC0) | Fertige Modelle von Kenney, Quaternius oder KayKit, dürfen ins öffentliche Repo | 0 €, Zusatzpakete rund 10 bis 15 $ |
| C Kaufpacks | Großer Katalog aus einem Guss, darf aber nicht in ein öffentliches Repo | Rund 50 $ pro Pack |
| D KI-erzeugte Modelle | Genau das fehlende Modell, muss bei Steam angegeben werden | Ab 19 € im Monat |
| E Selbst modellieren oder beauftragen | Eigener Stil, dauert oder kostet am meisten | Offen |

Vorschlag: in Stufen. Erst Licht und Stimmung verbessern (kostet nichts, wirkt sofort), dann
die freien Packs als Bilder nebeneinander ausprobieren und eine Familie als Stil-Vorgabe
wählen. Was es dort nicht gibt, bleibt Code. C und D nur, wenn B nicht reicht.

- Marco:
- Emre:
- Alexandros: Entwurf mit Blender-Modellen und neuem Licht (`docs/entwuerfe/stilbilder/`) ist "echt cool", umgesetzt wird er erst im passenden Schritt, `P6-01` (22.12.2026)
