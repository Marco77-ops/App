# Santas Tannenfabrik 3D: Roadmap, Technik und Story-Ideen

Dec 16, 2026 · @Alexandros Aidinidis

## Kurzfassung

Das Ziel ist ein Low-Poly-Holzfäller-Spiel in Ego-Sicht für Steam, das von mühsamer Handarbeit zur vollautomatischen Holzfabrik führt. Empfohlen wird Godot 4 für das richtige Spiel. Der Browser-Prototyp dient nur dazu, die Idee schnell zu sehen.

**Verbindlich ist das Repo.** Der ausführliche Plan, die getroffenen Entscheidungen und die offenen Punkte liegen auf dem Branch `dev` in `docs/PLAN.md`, `docs/ENTSCHEIDUNGEN.md` und `docs/KONZEPT.md`. Entschieden sind dort unter anderem Godot 4.8 mit GDScript, Ego-Sicht und der Ordner `game/` für das Spiel. Dieses Dokument ist der erste Entwurf dazu.

- **Stand im Repo:** Auf `main` liegt der 2D-Clicker “Santas Tannenfabrik”. Auf dem Branch `claude/project-thread-4vnhp1` liegt im Ordner `3d/` ein spielbarer 3D-Prototyp mit Three.js.
- **Prototyp starten:** Im Repo `python -m http.server 4173` ausführen und `http://localhost:4173/3d/` öffnen.
- **Nächste Entscheidung:** Engine festlegen (Abschnitt Technik) und eine Story wählen (Abschnitt Story-Ideen).

## Technik: Three.js oder Godot

Für ein Steam-Spiel in Ego-Sicht ist Godot 4 die bessere Wahl. Three.js eignet sich für den schnellen Browser-Prototyp, der schon im Repo liegt.

**Three.js** ist eine JavaScript-Bibliothek, die 3D-Grafik im Browser zeichnet. Sie ist kein fertiger Spielbaukasten. Physik, Kollision, Speichern, Menüs und Ton baut man selbst oder holt sie aus weiteren Bibliotheken. Auf Steam kommt so ein Spiel nur verpackt in ein Desktop-Fenster.

**Godot 4** ist eine kostenlose Spiel-Engine mit eigenem Editor. Man baut Szenen per Maus zusammen und schreibt die Logik in Skripten. Physik, Kollision, Animation, Ton, Menüs und der Export als Windows-Programm für Steam sind schon eingebaut.

| Kriterium | Three.js | Godot 4 |
| --- | --- | --- |
| Was es ist | Grafik-Bibliothek für den Browser | Komplette Spiel-Engine mit Editor |
| Sprache | JavaScript oder TypeScript | GDScript (ähnlich Python) oder C# (ähnlich Java) |
| Steam | Nur über Umweg, viel Eigenbau | Direkt vorgesehen |
| Ego-Sicht mit Physik und Fahrzeugen | Alles selbst bauen | Fertige Bausteine |
| Schnell etwas zeigen | Sehr schnell, ein Link reicht | Etwas Einarbeitung, dann schnell |
| Zu dritt über Git | Problemlos, alles ist Code | Gut, Szenen sind Textdateien, Absprache nötig |
| Kosten | Kostenlos | Kostenlos, keine Umsatzbeteiligung |

**Empfehlung zur Sprache in Godot:** GDScript. Es ist am besten in den Editor eingebunden und am besten dokumentiert. C# liegt näher an eurer Java-Erfahrung, kann aber in Godot 4 nicht als Browser-Version exportiert werden. Wenn eine Browser-Demo egal ist, ist C# eine gute zweite Wahl.

Unity wäre eine weitere Option mit C#. Für drei Leute, die nebenbei bauen, ist Godot leichter und ohne Lizenzfragen.

Quellen: [Vergleich der Web-Exporte](https://app.cinevva.com/guides/unity-godot-playcanvas-web), [Diskussion im Three.js-Forum](https://discourse.threejs.org/t/why-isnt-threejs-considered-a-serious-game-development-option-main-shortcomings/63807). Beide wurden nur als Suchergebnis gelesen, nicht im Volltext geprüft.

## Spielkonzept

Der Spieler fällt jeden Baum eines riesigen Waldes, erst quälend langsam von Hand und am Ende mit einer Fabrik, die fast alles allein erledigt. Jede neue Maschine löst einen Engpass, den man vorher selbst gespürt hat.

**Kernschleife:** Fällen, Einsammeln, Zuschneiden, Verkaufen, Aufrüsten.

| Stufe | Was der Spieler tut | Was ihn nervt | Was es löst |
| --- | --- | --- | --- |
| 1 Handarbeit | Fällt mit Nagelfeile, trägt 3 Stämme | Jeder Baum dauert ewig | Handsäge, Axt, Kettensäge |
| 2 Schleppen | Trägt Langholz zur Zentrale | Zu wenig Tragekraft | Rodelschlitten, großer Schlitten |
| 3 Erste Helfer | Stellt Elfen ein, die fällen | Stämme bleiben überall liegen | Rückewagen, Holz-LKW |
| 4 Verarbeitung | Baut ein Sägewerk | Langholz bringt wenig Geld | Bretter, Balken, Hackschnitzel |
| 5 Maschinen | Kauft Skidder und Harvester | Elfen sind zu langsam | Maschinen fällen und entasten in Sekunden |
| 6 Fabrik | Verkettet Produktionshäuser | Wege und Lager werden knapp | Förderbänder, Lager, Fahrrouten |
| 7 Imperium | Erschließt neue Waldgebiete | Der Wald ist leer | Nächstes Gebiet mit neuen Baumarten |

**Gebäude mit Sinn:** Jedes Gebäude hat eine Aufgabe in der Kette und ein eigenes Upgrade.

- **Zentrale:** Verkauf und Laden. Upgrades erhöhen die Verkaufspreise.
- **Sägewerk:** Macht aus Langholz Bretter. Upgrades machen es schneller und sparsamer.
- **Schreinerei:** Macht aus Brettern Spielzeug und Möbel.
- **Fertighaus-Werk:** Macht aus Brettern und Balken Häuser, das teuerste Produkt.
- **Elfen-Unterkunft:** Mehr Plätze für Elfen. Upgrades machen Elfen schneller.
- **Werkstatt und Garage:** Schaltet Fahrzeuge frei und verbessert sie.
- **Lager:** Puffert Holz, damit die Kette nicht stockt.

**Fahrzeuge:** Rodelschlitten, Rentier-Gespann, Rückewagen, Skidder, Harvester, Holz-LKW. Jedes hat Stufen für Tempo, Ladung und Reichweite.

**Weihnachts-Touch:** Elfen als Arbeiter, Rentiere als erste Zugtiere, Lichterketten und Zuckerstangen als Upgrade-Optik, Schnee und Winterwald als Kulisse.

**Spielgefühl:** Aktiv statt Idle. Der Spieler läuft selbst durch den Wald und baut. Die Fabrik nimmt ihm Arbeit ab, ersetzt ihn aber erst spät.

## Trends im Genre

Idle- und Incremental-Spiele wachsen auf Steam stark, und die Ecke mit Ressourcen-Management wächst am schnellsten. Ein Tag-Tracker zählt 940 neue Idle-Spiele im Jahr 2025 und 1.566 bis September 2026. Die Zahlen stammen von Tracking-Seiten und sind nur grob.

Es gibt mehrere neue Holzfäller- und Sägewerk-Spiele mit dem Bogen von der Axt zur vollen Lieferkette. Keins der gefundenen verbindet das mit Weihnachts-Humor. Das ist die Lücke für dieses Spiel.

**Zur Kamera:** Ego-Sicht passt zum Vorbild der großen 3D-Fabrikspiele und macht das Fällen körperlich spürbar. Ob sie besser ankommt als die Sicht von oben, ließ sich nicht belegen. Sie kostet mehr Arbeit, weil alles aus der Nähe gut aussehen muss.

**Mechaniken zum Übernehmen:**

- **Kurze aktive Anfangsphase.** Jeder Schlag fühlt sich gut an, mit Wackeln, Ton und Spänen, bevor die erste Automation kommt.
- **Sichtbarer Fähigkeitenbaum** statt langer Shop-Listen.
- **Sichtbare Lieferkette.** Stämme liegen wirklich herum, Fahrzeuge fahren sie wirklich.
- **Engpass, dann Lösung.** Jedes Gebäude behebt ein Problem, das der Spieler vorher selbst hatte.
- **Die Welt als Fortschrittsanzeige.** Der Kahlschlag wächst sichtbar.
- **Kurzer, günstiger erster Release.** Viele erfolgreiche Spiele im Genre sind klein, kosten wenig und haben nur ein oder zwei Kernmechaniken.

Quellen: [steampageanalyzer.com](https://www.steampageanalyzer.com/niches/idler), [AppMagic](https://appmagic.rocks/research/idle-steam-games-2026), [PC Gamer](https://pcgamer.com/gaming-industry/steam-week-in-review-54-idle-games-released-on-steam-last-week-and-many-look-eerily-similar). Alle wurden nur als Suchergebnis gelesen, nicht im Volltext geprüft.

## Zehn Story-Ideen: Warum holzt man alles ab?

Zehn Vorschläge zur Auswahl. Die Entscheidung kann warten, sie ändert an den ersten Phasen der Roadmap nichts.

1. **Der Wunschzettel-Tippfehler.** Ein Kind wünscht sich “alle Bäume der Welt”. Der Weihnachtsmann nimmt Wunschzettel wörtlich, Vertrag ist Vertrag.
2. **Die Wette mit dem Osterhasen.** Santa hat am Stammtisch gewettet, dass er bis Heiligabend den ganzen Wald schafft. Der Hase schaut regelmäßig vorbei und lästert.
3. **Der verlorene Schlittenschlüssel.** Er liegt irgendwo im Wald. Statt zu suchen, entscheidet Santa: Dann kommt der Wald eben weg.
4. **Rudolphs Navi.** Die Bäume stören das Signal von Rudolphs roter Nase. Ohne freie Sicht kein Weihnachten.
5. **Der Praktikant.** Der Spieler ist Santas neuer Praktikant und hat die Anweisung “Hol mal einen Baum” grob missverstanden. Niemand stoppt ihn, weil die Zahlen so gut aussehen.
6. **Die Geschenkpapier-Krise.** Das Papier ist alle, acht Milliarden Geschenke warten. Papier wird aus Holz gemacht, also los.
7. **Der Grinch-Trick.** Der Grinch hat die Geschenke gestohlen und in genau einem Baum versteckt. Welcher es ist, weiß keiner. Im letzten Baum liegen sie.
8. **Elfen-Gewerkschaft.** Die Elfen streiken, bis jede Elfe ein eigenes Holzhaus hat. Es gibt sehr viele Elfen.
9. **Santas Midlife-Crisis.** Nach 1.700 Jahren Geschenke will Santa Bau-Tycoon werden. Der Spieler ist sein erster und einziger Angestellter.
10. **Die Tannen haben angefangen.** Eine Tanne ist letztes Jahr auf den Schlitten gefallen. Santa nimmt das persönlich, und zwar gegenüber allen Tannen.

Ideen 2, 5 und 7 liefern nebenbei eine Figur oder ein Ziel, das durchs ganze Spiel trägt: den lästernden Hasen, den ahnungslosen Chef, das Geschenkversteck im letzten Baum.

## Roadmap

Acht Phasen führen vom Prototyp zum Steam-Release. Es gibt kein festes Datum, das Team baut nebenbei. Jede Phase endet mit etwas Spielbarem, das man den anderen zeigen kann.

1. **Phase 0, Prototyp (erledigt).** Browser-Prototyp in `3d/` zeigt den ganzen Bogen im Kleinen: Fällen, Tragen, Verkaufen, Elfen, LKW, Sägewerk.
2. **Phase 1, Fundament.** Engine festlegen, Godot-Projekt im Repo anlegen, Ordnerstruktur und Regeln für die Zusammenarbeit über Git klären. Alle drei bauen eine Mini-Szene, um die Engine zu lernen.
3. **Phase 2, Kernschleife in Ego-Sicht.** Laufen, Baum fällen mit vier Werkzeugen, Stämme mit echter Physik aufheben und tragen, an der Zentrale verkaufen, Speichern und Laden. Ziel: Die ersten zehn Minuten machen Spaß.
4. **Phase 3, Transport und Verarbeitung.** Schlitten, Sägewerk, Bretter als zweites Produkt, erstes fahrbares Fahrzeug, Fähigkeitenbaum.
5. **Phase 4, Automation.** Elfen als Arbeiter mit Aufgaben, Rückewagen und Holz-LKW auf Routen, Lager, erste Produktionskette ohne Zutun des Spielers.
6. **Phase 5, Fabrik und Welt.** Schreinerei und Fertighaus-Werk, Harvester und Skidder, Story und Ziele, zweites Waldgebiet.
7. **Phase 6, Feinschliff.** Asset-Packs statt Code-Formen, Ton und Musik, Balance, Einstellungen, Tutorial, Performance bei tausenden Bäumen.
8. **Phase 7, Steam.** Steam-Seite mit Trailer früh online stellen, um Wunschlisten zu sammeln. Dann Demo, Playtests, Early Access oder Release.

**Wichtig für die Reihenfolge:** Phase 2 entscheidet über alles. Wenn das Fällen von Hand sich nicht gut anfühlt, hilft keine Fabrik. Die Steam-Seite kostet einmalig 100 US-Dollar Gebühr und kann schon während Phase 4 online gehen.

## Offene Entscheidungen für das Team

- [ ] Engine: Godot 4 für das Steam-Spiel, ja oder nein?
- [ ] Sprache in Godot: GDScript oder C#?
- [ ] Story: Welche der zehn Ideen, oder eine Mischung?
- [ ] Repo: Kommt das Godot-Projekt in dieses Repo oder in ein neues?
- [ ] Was passiert mit dem 2D-Clicker auf `main`: bleibt er als Browser-Minispiel online?
- [ ] Gelten Marcos Projektregeln (kein Build, keine Abhängigkeiten) weiter nur für den 2D-Clicker?
- [ ] Wer übernimmt was: Spiellogik, Welt und Modelle, Menüs und Ton?
