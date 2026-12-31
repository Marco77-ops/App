# Santas Tannenfabrik — Godot-Projekt

Das eigentliche Spiel für Steam. Engine: **Godot 4.8**, Sprache: **GDScript**.

## Loslegen, Schritt für Schritt

Für alle, die Godot noch nie benutzt haben. Dauert beim ersten Mal etwa zehn Minuten.
Die Befehle sind für Windows in PowerShell gedacht.

**1. Git und Godot installieren** (einmalig)

```
winget install Git.Git
winget install GodotEngine.GodotEngine
```

Wichtig ist die Standard-Version von Godot **4.8**, nicht die .NET-Version. Ohne winget gibt es
beides unter https://git-scm.com und https://godotengine.org/download.

**2. Das Repo holen und auf den Arbeitsstand wechseln**

```
git clone https://github.com/Marco77-ops/App.git
cd App
git switch dev
```

Wer das Repo schon hat, macht stattdessen `git fetch` und `git switch dev`. Das Spiel liegt
auf `dev` im Ordner `game/`. Auf `main` liegt nur der alte 2D-Clicker.

**3. Das Projekt in Godot öffnen**

1. Godot starten (im Startmenü nach "Godot" suchen). Es erscheint die Projektverwaltung.
2. Auf "Importieren" klicken (englisch "Import") und die Datei `App\game\project.godot` wählen.
3. Bestätigen. Beim ersten Öffnen liest Godot alle Dateien ein, das dauert bis zu einer Minute.

**4. Spielen**

Im Editor **F5** drücken oder oben rechts auf den Abspielknopf klicken. Das Spiel startet im
Hauptmenü. **F8** oder das Schließen des Fensters beendet es. Die Steuerung steht unten.

**5. Prüfen, ob alles heil ist**

Im Ordner `App`:

```
game\tools\check.ps1
```

Am Ende muss `PRUEFUNG: BESTANDEN` stehen. Meldet PowerShell, dass Skripte deaktiviert sind,
geht derselbe Befehl in Git Bash (Rechtsklick im Ordner, "Open Git Bash here"):
`bash game/tools/check.sh`.

**6. Etwas ändern**

1. Vorher den neuesten Stand holen: `git pull`.
2. In `docs/PLAN.md` eine offene Aufgabe aussuchen und den eigenen Namen dahinter schreiben.
3. Einen Branch anlegen, zum Beispiel `git switch -c p1-10-schneemann`.
4. Ein KI-Werkzeug im Ordner `App` starten. Es liest `AGENTS.md` und kennt damit die Regeln.
   Wer von Hand arbeitet, liest `AGENTS.md` einmal selbst, das sind zwei Bildschirmseiten.
5. Prüfbefehl laufen lassen, committen, pushen, auf GitHub einen Pull Request nach `dev` öffnen.

### Godot in fünf Zeilen für Leute mit Java-Erfahrung

| Godot | Entspricht ungefähr |
|-------|---------------------|
| Szene (`.tscn`) | Ein Baum aus Bausteinen (Knoten), wie ein Layout aus verschachtelten Komponenten. Szenen lassen sich in andere Szenen einsetzen |
| Skript (`.gd`) | Eine Klasse, die an genau einem Knoten hängt. `_ready()` läuft beim Start, `_process(delta)` in jedem Bild |
| Signal | Ein Ereignis mit Zuhörern, wie ein Listener |
| Autoload (`GameState`, `Settings`) | Ein Singleton, das immer geladen ist |
| `res://` und `user://` | Der Projektordner `game/` und der Ordner für Spielstände unter `%APPDATA%` |

### Wenn etwas hakt

- **Godot zeigt viele rote Fehler direkt nach dem Öffnen:** einmal schließen und neu öffnen.
  Beim ersten Mal ist der Import noch nicht fertig.
- **Nach einem `git pull` fehlt etwas oder sieht alt aus:** Godot schließen, neu öffnen.
- **Der Ordner `game/.godot/` ist kaputt oder weg:** einfach löschen, Godot baut ihn neu.
- **Der Prüfbefehl findet Godot nicht:** die Umgebungsvariable `GODOT` auf den vollen Pfad
  des Programms setzen.

## Steuerung

- **WASD** laufen, **Shift** rennen, **Maus** umsehen
- **Linke Maustaste halten**: Baum fällen
- Über Stämme laufen sammelt sie ein, im gelben Ring werden sie verkauft
- **E** im Ring: Laden öffnen und schließen
- **G**: getragene Stämme ablegen
- **R**: Schlitten samt Ladung abstellen. Wer danebensteht, nimmt ihn mit **R** wieder
- **Rückewagen** (im Laden kaufen): davorstehen und hinschauen, dann lädt **E** getragene Stämme auf
  oder steigt ein. Im Fahrzeug: **W/S** Gas und Bremse, **A/D** lenken, **E** aussteigen.
  Wer mit Ladung in den gelben Ring fährt, verkauft sie.
  Steht der Rückewagen, lädt sein Kran von selbst auf, was im Umkreis von 7 m am Boden liegt.
- **Sägewerk** (im Laden wählen): Der Umriss zeigt den Bauplatz, grün heißt frei. **Linksklick** baut,
  **Mausrad** dreht, **Rechtsklick** bricht ab. Am Sägewerk gibt **E** Stämme ab oder nimmt Bretter mit.
- **Polter** (im Laden wählen, bauen wie das Sägewerk): Lager für Stämme. **E** legt ab, was du trägst und was
  der daneben geparkte Rückewagen geladen hat. Hat niemand Stämme dabei, holt **E** welche heraus
- **Holz-LKW** (im Laden nach dem Rückewagen): Beim Kauf stellst du das Schild für den Ladeplatz auf, am besten
  neben dem Polter. Der LKW fährt dann von selbst Ladeplatz, Sägewerk, Zentrale. Er lädt aus dem Polter und
  Stämme, die am Ladeplatz am Boden liegen. **E** am Schild versetzt den Ladeplatz. Stehst du ihm im
  Weg, wartet er kurz und fährt dann um dich herum
- **Harvester** (im Laden hinter der Kettensäge): einsteigen mit **E**. Der Baum, zu dem du schaust, trägt einen gelben
  Ring, ein **Linksklick** fällt ihn, und die Stämme liegen als Bündel daneben. **F** am Harvester setzt einen Elf aus
  einer Hütte ans Steuer. Er fällt dann allein im Revier der Fahne. Noch einmal **F** schickt ihn zurück
- **Skidder** (im Laden nach dem Rückewagen): mit dem Heck an Stämme heranfahren, **Linksklick** greift bis zu 20 auf einmal.
  Am Polter zieht **Linksklick** das ganze Bündel hinein, **G** legt es an Ort und Stelle ab
- **Schreinerei** (im Laden hinter dem Sägewerk): Acht Bretter einer Art werden ein Möbelstück, und das Holz entscheidet,
  welches: Tanne ein Schaukelpferd, Kiefer ein Schrank, Birke ein Stuhl, Eiche ein Tisch. **E** legt Bretter ab oder nimmt
  Möbel mit. Der Holz-LKW fährt sie auch von selbst an
- **Fertighaus-Werk** (im Laden nach der Schreinerei): Aus 60 Brettern und vier Möbeln wächst auf dem Hof ein Haus, die Tafel
  zeigt, was noch fehlt. Ein Tieflader holt es ab und bringt Geld. Mit **E** behältst du es stattdessen, noch einmal **E**
  nimmt das zurück. Ist es fertig, stellst du es mit **E** selbst auf: Platz für vier Elfen, höchstens drei Häuser
- **Seilbahn** (im Laden beim Polter): bringt Ware von selbst weiter, vom Polter zum Sägewerk, von dort zur Schreinerei und zum
  Fertighaus-Werk. Ein Gebäude anschauen und **Linksklick**, dann das nächste anschauen: Strecke und Preis erscheinen, noch ein
  **Linksklick** baut sie. Dieselben zwei Klicks reißen sie wieder ab, das Geld kommt zurück. **Rechtsklick** bricht ab
- **Elfenhütte** (im Laden wählen, bauen wie das Sägewerk): Platz für vier Elfen. **E** an der Hütte stellt einen
  ein. Jede Minute geht Lohn ab, zum ersten Mal, wenn die Elfen genug Holz dafür gebracht haben. Fehlt
  das Geld, machen alle Pause, bis es da ist
- **Fahne der Elfen**: Im roten Kreis darum fällen die Elfen und bringen das Holz ins Polter, ohne Polter zur
  Zentrale. **E** an der Fahne oder an der vollen Hütte nimmt sie auf, **Linksklick** setzt sie
- **Lampen** auf allen Gebäuden und dem LKW: Grün läuft, Gelb wartet, Rot steht. Steht eine Maschine und braucht
  dich, erscheint links eine kurze Meldung, und ein Pfeil zeigt hin
- **Ausbauen** im Laden: Die Zentrale zahlt je Stufe besser, das Sägewerk sägt je Stufe schneller, das Polter
  bekommt mehr Plätze. Meistens kostet das auch Stämme einer bestimmten Baumart. Sie zählen, wenn sie im
  Polter, auf dem Rückewagen, auf dem abgestellten Schlitten oder in der Hand sind
- **Baumarten**: In der Mitte stehen vor allem Tannen, weiter außen Birken, Kiefern und Eichen. Jede Art hat eigene Härte
  und eigene Preise, und das Holz behält sie bis zum Verkauf
- **Beförderungen**: Oben links stehen deine Stelle und ihre Aufgaben, zum Beispiel "25 Bäume fällen (18)". Sind alle
  geschafft, wirst du befördert, ab der vierten Stelle mit Prämie. Es gibt sieben Stellen vom Praktikum bis zum Vorstand.
  Gesperrt ist nichts, du kannst jederzeit alles kaufen und bauen
- **Aufträge**: Ab der Handsäge will die Zentrale immer eine bestimmte Baumart. Was du verkaufst, zählt von selbst, auch
  vom LKW und als Bretter. Ist die Zahl voll, gibt es einen Bonus
- **Christbaumschmuck**: In zwölf Bäumen hängt je ein Schmuckstück. Es funkelt von Weitem und klingelt, wenn du nah dran bist.
  Baum fällen, über das Stück laufen, und es hängt an der kleinen Tanne neben der Zentrale. Für alle zwölf gibt es die
  goldene Nagelfeile, die jeden Baum mit einem Strich fällt
- **Goldene Tannen** stehen selten und zufällig im Wald und bringen beim Fällen einen Bonus
- **Esc**: Pause (Weiter, Einstellungen, Zum Hauptmenü, Beenden)
- **Esc** gibt die Maus frei, ein Klick fängt sie wieder ein

### Testmodus (nur für uns, Spieler bekommen ihn nicht)

**F1** schaltet ihn ein und aus, oben rechts stehen dann die Tasten: **1** gibt 1.000 €, **2** spult
vierfach vor, **3** lädt den fertigen Spielstand "Stunde eins", **4** "Stunde zwei",
**5** "Stunde drei" (mit Harvester und Skidder), **6** "Stunde vier" (mit Schreinerei und Fertighaus-Werk),
**7** "Stunde fünf" (mit Seilbahnen). **8** gibt das nächste Schmuckstück. Ab der ersten Abkürzung speichert das Spiel in `savegame_test.json`. Der echte Spielstand bleibt, wie er war, und ist
nach einem Neustart wieder da. Einzelheiten und wie man das für eine Veröffentlichung abschaltet:
`docs/specs/testabkuerzungen.md`.

## Aufbau

| Pfad | Inhalt |
|------|--------|
| `project.godot` | Projekteinstellungen, Startszene, Autoload |
| `scenes/main.tscn` | Hauptszene: Licht, Boden, Zentrale, Verkaufszone, Spieler, HUD |
| `scenes/player.tscn` | Spielfigur mit Kamera und Werkzeug |
| `scenes/fir_tree.tscn` | Ein Baum, die Art steht in `kind` |
| `scenes/log.tscn` | Ein Stamm (Physik-Objekt) |
| `scripts/game_state.gd` | Autoload `GameState`: Geld, Werkzeuge, alle Spielzahlen, Signale |
| `scripts/main.gd` | Pflanzt den Wald nach dem Waldplan, Verkaufszone, Schnee |
| `scripts/sim/` | Reine Rechnung ohne Szenen: `factory_sim.gd` rechnet Gebäude weiter, `forest_plan.gd` legt aus dem Startwert der Welt fest, wo welcher Baum steht, `truck_sim.gd` und `truck_route.gd` rechnen Runde und Strecke des Holz-LKW, `flow_status.gd` sagt, was läuft, wartet oder steht, `crew.gd` zählt Elfen, Plätze und Lohn, `elf_sim.gd` und `territory.gd` rechnen Arbeit und Revier der Elfen, `wood.gd` merkt sich, welche Art Holz wo liegt, `orders.gd` rechnet die Aufträge, `career.gd` die Beförderungen, `trinkets.gd` legt fest, wo der Schmuck hängt und liegt, `house_sim.gd` baut und verkauft das Fertighaus, `ropeway_sim.gd` und `ropeway_route.gd` rechnen Ware und Strecke der Seilbahn, `cargo.gd` rechnet, was wie viel Platz braucht und wert ist |
| `scripts/player.gd` | Steuerung, Fällen, Einsammeln, Kamerawackeln |
| `scripts/tool_view.gd` | Werkzeug in der Hand: Aussehen und Schlag-Animation |
| `scripts/fir_tree.gd` | Schaden, Umkippen mit Physik, Stämme erzeugen |
| `scripts/low_poly.gd` | Baut Bäume, Stümpfe, Felsen und Berge als Low-Poly-Meshes im Code |
| `scripts/scenery.gd` | Kulisse: Berge am Horizont, Felsen |
| `scripts/sfx.gd` | Autoload `Sfx`: Töne, im Code erzeugt |
| `scripts/fx.gd` | Autoload `Fx`: Späne und Schneewolken |
| `data/texte.csv` | **Alle Texte im Spiel**, eine Spalte pro Sprache. Im Code steht nur `tr("SCHLUESSEL")` |
| `scripts/texts.gd` | Lädt die Texte beim Start |
| `data/moods.gd` | Licht-Stimmungen (Sonne, Himmel, Nebel), angewendet von `scripts/atmosphere.gd` |
| `data/balance.gd` | **Alle Spielzahlen:** Preise, Schaden, Lebenspunkte, Kapazitäten |
| `scripts/save_file.gd` | Liest und schreibt JSON-Dateien für Spielstand und Einstellungen |
| `scripts/input_setup.gd` | Tastenbelegung |
| `scripts/hud.gd` | Anzeige |
| `scripts/goal_model.gd`, `scripts/goal_view.gd` | Nächstes Ziel unter dem Kontostand: was es ist und wie es aussieht |
| `scripts/career_view.gd`, `scripts/task_mark.gd`, `scripts/promotion_view.gd` | Stelle und Aufgaben oben links, Kreis und Haken davor, Tafel einer Beförderung |
| `scripts/trinket.gd`, `scripts/trinket_field.gd`, `scripts/trinket_model.gd`, `scripts/sparkle.gd` | Schmuckstücke im Wald: ein Stück, alle zusammen, ihr Aussehen und das Funkeln |
| `scripts/trinket_tree.gd`, `scripts/trinket_view.gd` | Die Tanne neben der Zentrale mit Schild und Lichterkette, und die Tafel nach einem Fund |
| `scripts/payout.gd`, `scripts/payout_view.gd` | Zahltag beim Verkauf: Schritte ausrechnen und anzeigen |
| `scripts/signal_lamp.gd` | Signalsäule auf Gebäuden und LKW |
| `scripts/alert_view.gd`, `scripts/waypoint.gd` | Meldung, wenn etwas steht, und wo der Pfeil dazu auf dem Bildschirm sitzt |
| `scripts/menu.gd` | Hauptmenü über der lebenden Welt, Pause, Einstellungen |
| `scripts/settings.gd` | Autoload `Settings`: Lautstärke, Maus, Vollbild, Schatten, eigene Datei |
| `scripts/carry_view.gd` | Zeigt getragene Stämme im Arm oder auf dem Schlitten, der hinterhergezogen wird oder abgestellt ist |
| `scripts/building.gd` | Gemeinsames aller Gebäude: Nähe, Hinweis, Taste E, Rückewagen daneben |
| `scripts/sawmill.gd`, `scripts/storage.gd` | Sägewerk und Polter: Modell und Anzeige. Was E am Polter tut, steht in `scripts/storage_model.gd` |
| `scripts/carpentry.gd`, `scripts/house_works.gd` | Schreinerei und Fertighaus-Werk: Modell und Anzeige. Was E dort tut, steht in `scripts/goods_model.gd` |
| `scripts/house_model.gd`, `scripts/furniture_model.gd`, `scripts/low_loader.gd` | Das Haus in jedem Bauabschnitt, die vier Möbel und der Tieflader, der das Haus abholt |
| `scripts/ropeway.gd`, `scripts/ropeway_hook.gd`, `scripts/ropeway_mode.gd` | Seilbahn: Masten und Seile, die Haken mit der Ware, und das Bauen mit zwei Klicks |
| `scripts/elf_house.gd` | Ein behaltenes Haus, eine Unterkunft wie die Elfenhütte |
| `scripts/blocks.gd`, `scripts/sign_bar.gd` | Bauteile für Modelle: viele Klötze als ein Mesh, Balken mit Text für Schilder |
| `scripts/elf_hut.gd`, `scripts/elf_view.gd` | Elfenhütte und die Figur des Forst-Elfs: Modell und Anzeige |
| `scripts/elf_crew.gd`, `scripts/elf_flag.gd`, `scripts/walk_map.gd` | Elfen bei der Arbeit, die Fahne ihres Reviers und ihre Wege um Hindernisse |
| `scripts/drivable.gd` | Gemeinsames aller Fahrzeuge zum Selberfahren: einsteigen, Gas, Lenkung, Kamera, Bauteile |
| `scripts/vehicle.gd`, `scripts/harvester.gd`, `scripts/skidder.gd` | Rückewagen, Harvester und Skidder: Modell und Arbeit |
| `scripts/truck.gd`, `scripts/loading_spot.gd` | Holz-LKW und das Schild am Ladeplatz: Modell und Anzeige |
| `scripts/shop.gd` | Laden an der Zentrale als Stufenleiter mit Icons und Rückmeldung beim Kauf, zeigt nur an |
| `scripts/shop_model.gd` | Was der Laden zeigt: Reihen, Stufen und ihr Zustand (gekauft, kaufbar, zu teuer, gesperrt) |
| `assets/icons/` | Icons für den Laden als SVG, selbst gezeichnet (siehe `assets/LIZENZEN.md`) |
| `scripts/dev_tools.gd`, `scripts/dev_overlay.gd` | Testmodus: Regeln der Abkürzungen (Geld, Vorspulen, fertige Spielstände) und ihre Tasten und Anzeige. Nur in Entwickler-Builds |
| `tests/smoke_test.tscn` | Rauchtest der Kernschleife |
| `tests/chain_test.tscn` | Kettentest: fünf Spielminuten zuschauen, das Geld muss von allein steigen |

## Spielstand

Das Spiel speichert automatisch alle 20 Sekunden, nach jedem Verkauf und Kauf und
beim Schließen. Die Datei liegt unter
`%APPDATA%\Godot\app_userdata\Santas Tannenfabrik\savegame.json`. Ein neues Spiel
startet man im Hauptmenü. Die Einstellungen liegen daneben in `settings.json`,
der Spielstand des Testmodus in `savegame_test.json`.

Kann das Spiel einen Spielstand nicht lesen (Datei kaputt oder aus einer anderen Fassung des Spiels),
fängt es neu an. Die alte Datei bleibt dann als `savegame_unlesbar_1.json` daneben liegen, bevor
sie überschrieben wird.

## Tests und Werkzeuge

Ein Befehl prüft Import, Unit-Tests (GUT, unter `tests/unit/`), Rauchtest und Kettentest:

```
bash game/tools/check.sh          # Windows in PowerShell: game\tools\check.ps1
```

Am Ende steht `PRUEFUNG: BESTANDEN`. Vor jedem Pull Request ausführen.

Bilder fester Situationen (Hauptmenü, Wald, Laden, Pause und so weiter) nimmt dieser
Befehl auf. Er öffnet kurz ein Spielfenster und legt die Bilder nach `game/screenshots/`:

```
bash game/tools/screenshots.sh    # Windows in PowerShell: game\tools\screenshots.ps1
```

`bash game/tools/godot.sh --path game` startet das Spiel, ohne dass man den langen
Programmnamen von Godot kennen muss.

Wie Tests und Specs zusammengehören, steht in `docs/ARBEITSWEISE.md`.
Was schon fertig ist und was als Nächstes kommt, steht in [docs/PLAN.md](../docs/PLAN.md).
