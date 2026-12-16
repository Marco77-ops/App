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

## Offene Punkte

Bitte Anmerkungen direkt unter den jeweiligen Punkt schreiben, mit Namen.

### O1 Story: Warum holzt man alles ab?

Zehn Vorschläge stehen in [KONZEPT.md](KONZEPT.md). Der Vorschlag "Santa ist pleite"
ist abgelehnt. Die Entscheidung fällt gemeinsam und blockiert Phase 1 bis 4 nicht.

- Anmerkungen:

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

### O5 Name des Spiels

Arbeitstitel ist "Santas Tannenfabrik". Für Steam sollte der Name auch auf
Englisch funktionieren.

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

Marco und Emre: Seid ihr mit E1 bis E17 einverstanden?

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
