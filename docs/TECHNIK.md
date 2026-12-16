# Technik und Marktlage

Stand: 16.12.2026. Hintergrund zu den Entscheidungen E1 bis E3 in
[ENTSCHEIDUNGEN.md](ENTSCHEIDUNGEN.md).

## Three.js oder Godot

Für ein Steam-Spiel in Ego-Sicht ist Godot 4 die bessere Wahl. Three.js eignete
sich für den schnellen Browser-Prototyp in `3d/`.

**Three.js** ist eine JavaScript-Bibliothek, die 3D-Grafik im Browser zeichnet.
Sie ist kein fertiger Spielbaukasten. Physik, Kollision, Speichern, Menüs und
Ton baut man selbst oder holt sie aus weiteren Bibliotheken. Auf Steam kommt so
ein Spiel nur verpackt in ein Desktop-Fenster.

**Godot 4** ist eine kostenlose Spiel-Engine mit eigenem Editor. Man baut Szenen
per Maus zusammen und schreibt die Logik in Skripten. Physik, Kollision,
Animation, Ton, Menüs und der Export als Windows-Programm für Steam sind
eingebaut.

| Kriterium | Three.js | Godot 4 |
|-----------|----------|---------|
| Was es ist | Grafik-Bibliothek für den Browser | Komplette Spiel-Engine mit Editor |
| Sprache | JavaScript oder TypeScript | GDScript (ähnlich Python) oder C# (ähnlich Java) |
| Steam | Nur über Umweg, viel Eigenbau | Direkt vorgesehen |
| Ego-Sicht mit Physik und Fahrzeugen | Alles selbst bauen | Fertige Bausteine |
| Schnell etwas zeigen | Sehr schnell, ein Link reicht | Etwas Einarbeitung, dann schnell |
| Zu dritt über Git | Problemlos, alles ist Code | Gut, Szenen sind Textdateien, Absprache nötig |
| Kosten | Kostenlos | Kostenlos, keine Umsatzbeteiligung |

**Sprache in Godot:** GDScript. Es ist am besten in den Editor eingebunden und
am besten dokumentiert. C# liegt näher an Java, kann aber in Godot 4 nicht als
Browser-Version exportiert werden.

Unity wäre eine weitere Option mit C#. Für drei Leute, die nebenbei bauen, ist
Godot leichter und ohne Lizenzfragen.

## Was im Genre gerade läuft

Idle- und Incremental-Spiele wachsen auf Steam stark, und die Ecke mit
Ressourcen-Management wächst am schnellsten. Ein Tag-Tracker zählt 940 neue
Idle-Spiele im Jahr 2025 und 1.566 bis September 2026. Die Zahlen stammen von
Tracking-Seiten und sind nur grob.

Es gibt mehrere neue Holzfäller- und Sägewerk-Spiele mit dem Bogen von der Axt
zur vollen Lieferkette. Keins der gefundenen verbindet das mit Weihnachts-Humor.
Das ist die Lücke für dieses Spiel.

**Zur Kamera:** Ego-Sicht passt zum Vorbild der großen 3D-Fabrikspiele und macht
das Fällen körperlich spürbar. Ob sie besser ankommt als die Sicht von oben,
ließ sich nicht belegen. Sie kostet mehr Arbeit, weil alles aus der Nähe gut
aussehen muss.

Welche Mechaniken wir daraus übernehmen, steht in [KONZEPT.md](KONZEPT.md).

## Quellen

Alle wurden nur als Suchergebnis gelesen, nicht im Volltext geprüft.

- https://www.steampageanalyzer.com/niches/idler
- https://appmagic.rocks/research/idle-steam-games-2026
- https://pcgamer.com/gaming-industry/steam-week-in-review-54-idle-games-released-on-steam-last-week-and-many-look-eerily-similar
- https://app.cinevva.com/guides/unity-godot-playcanvas-web
- https://discourse.threejs.org/t/why-isnt-threejs-considered-a-serious-game-development-option-main-shortcomings/63807
