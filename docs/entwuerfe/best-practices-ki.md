# Spieleentwicklung mit KI: Best Practices und Abgleich mit dem Repo

Dec 16, 2026 · @Alexandros Aidinidis

## Kurzfassung

Das Fundament ist gut und deckt sich in den wichtigsten Punkten mit den offiziellen Empfehlungen: ein kurzer Einstieg in `AGENTS.md`, prüfbare Testbefehle, Spec vor Test vor Code, automatischer Testlauf. Es fehlen vor allem drei Dinge: Die KI kann ihr Ergebnis nicht ansehen, die Doku fängt an, sich zu widersprechen, und für die Fabrik-Phasen gibt es noch kein Zielbild der Architektur.

Geprüft wurde der Stand von `dev` am 16.12.2026 (Commit `6a967b3`). Umgesetzt sind seitdem Paket A (ohne A8), B1 und B2. Die Punkte aus Paket C stehen als offene Punkte O10, O11 und O17 und als Aufgaben im Plan.

Die fünf Änderungen mit der größten Wirkung:

1. **Ein Prüfbefehl für alle.** Ein Skript startet Import, Unit-Tests und Rauchtest und meldet bestanden oder nicht. Doku, KI und GitHub nutzen dasselbe Skript. Heute stehen die Befehle an vier Stellen und stimmen nicht ganz überein.
2. **Die KI bekommt Augen.** Ein kleines Werkzeug startet das Spiel, fährt feste Kamerapunkte ab und speichert Bilder. Damit kann die KI Menüs, Wald und Gebäude selbst ansehen, bevor ein Mensch spielt.
3. **`AGENTS.md` schärfen.** Den Satz “die Regeln aus `PROJECT_RULES.md` gelten großteils auch hier” durch eine klare Aussage ersetzen, einen Abschnitt “Fallen” ergänzen und Doppeltes streichen.
4. **Szenen-Regel entscheiden.** Die Regel sagt “Szenen im Editor ändern”, gebaut wird aber fast alles im Code. Eins von beiden muss sich ändern.
5. **Vor Phase 3 ein Zielbild.** Eine Seite `docs/ARCHITEKTUR.md` legt fest, wie Gebäude, Arbeiter und Waren als Daten aussehen. Dazu `P2-08` (Zahlen in Daten-Dateien) vorziehen.

Punkte 1 bis 3 sind klein und stören niemanden. Punkte 4 und 5 sind Entscheidungen für euch drei.

## Was schon gut ist

Diese Punkte würde ich so lassen. Die rechte Spalte nennt, womit sie sich decken.

| Was | Im Repo | Deckt sich mit |
| --- | --- | --- |
| Ein Einstieg für alle Werkzeuge | `AGENTS.md` mit rund 90 Zeilen, `CLAUDE.md` enthält nur `@AGENTS.md` | Genau der dokumentierte Weg für Claude Code, Ziel sind unter 200 Zeilen ([Claude Code: Memory](https://code.claude.com/docs/en/memory.md)). Codex, Cursor, Gemini CLI und Copilot lesen `AGENTS.md` direkt ([agents.md](https://agents.md/)) |
| Prüfbare Befehle mit erwarteter Ausgabe | Drei Testbefehle, Erfolg heißt `All tests passed!` und `RAUCHTEST: BESTANDEN` | “Give Claude a check to run”: etwas, das bestanden oder nicht bestanden meldet ([Claude Code: Best Practices](https://code.claude.com/docs/en/best-practices.md)) |
| Klare Grenzen | Tabelle “Darf geändert werden?”, `main` und `3d/` sind tabu | Einschätzung: Verbote sind für KI wertvoller als Stilregeln |
| Spec, dann Test, dann Code | `docs/ARBEITSWEISE.md`, Vorlage unter `docs/specs/`, “Fertig, wenn” im Plan | Best Practices: erst klären und Spec schreiben, dann in frischer Sitzung bauen |
| Logik getrennt von Darstellung | Regeln in `GameState`, Unit-Tests mit GUT | Macht Logik überhaupt erst automatisch prüfbar |
| Ehrliche dritte Teststufe | “Selbst spielen” für Aussehen und Gefühl | Einschätzung: Kein Test merkt, ob sich ein Axtschlag gut anfühlt |
| Entscheidungen mit Nummern | E1 bis E15, O1 bis O9, “nicht neu aufrollen” | Best Practices: Entscheidungen, die nicht im Code stehen, gehören in die Anweisungen |
| Aufgaben mit Nummern | `P2-03` in Plan, Branch und Commit | Einschätzung: macht jede Änderung rückverfolgbar |
| Godot-Hygiene | `.godot/` und `*.translation` ignoriert, Zeilenenden auf LF, Fremdes unter `addons/`, Namen in snake\_case, Typangaben im Code | Entspricht der Godot-Doku zu [Versionskontrolle](https://docs.godotengine.org/en/4.8/tutorials/best_practices/version_control_systems.html) und [Projektaufbau](https://docs.godotengine.org/en/4.8/tutorials/best_practices/project_organization.html) |
| Lizenzen von Anfang an | `game/assets/LIZENZEN.md` | Erspart später das Suchen vor dem Steam-Release |

## Was fehlt oder hakt

Zwölf Befunde, die wichtigsten zuerst. Jeder nennt die Stelle im Repo.

| Nr. | Befund | Fundstelle | Warum es stört |
| --- | --- | --- | --- |
| 1 | Die KI sieht das Spiel nicht | Rauchtest läuft mit `--headless`, dabei wird nichts gezeichnet | Menüs, Wald und Gebäude prüft nur ein Mensch. Fehler im Aussehen fallen spät auf |
| 2 | Testbefehle stehen an vier Stellen | `AGENTS.md`, `docs/ARBEITSWEISE.md`, `game/README.md`, `.github/workflows/game-tests.yml` | Sie weichen schon ab: Nur GitHub startet den Rauchtest mit `--quit-after 4000` |
| 3 | Eine Regel ist unklar | `AGENTS.md`: `PROJECT_RULES.md` gilt “großteils auch hier”, welche Teile ist offen (O3) | Bei unklaren oder widersprüchlichen Regeln wählt ein Modell laut Doku willkürlich |
| 4 | Regel und Praxis widersprechen sich | Regel: “Szenen möglichst im Godot-Editor ändern”. Praxis: `menu.gd` hat 386 Zeilen und erzeugt 26 Knoten im Code, `shop.gd` 17 | Kein Mensch kann ein Menü im Editor zurechtrücken. Jede KI muss raten, welcher Weg gilt |
| 5 | Erste veraltete Stellen | `game/README.md` sagt unter “Stand”, Speichern fehle noch, beschreibt aber weiter oben den Spielstand. O9 und `P1-07` nennen “E1 bis E14”, es gibt E15 | Veraltete Anweisungen sind schlimmer als fehlende, weil sie in die falsche Richtung schicken |
| 6 | Die Start-README beschreibt nur den 2D-Clicker | `README.md` im Hauptordner, auch auf `dev` | Wer das Repo auf GitHub öffnet, sieht das Godot-Spiel nicht |
| 7 | Doppelte und ableitbare Inhalte | Doku-Tabelle in `AGENTS.md` und in `ARBEITSWEISE.md`. `game/README.md` listet 20 Dateien einzeln auf | Dateilisten kann jedes Modell selbst lesen. Sie veralten bei jeder neuen Datei |
| 8 | Drei Dateien, an die alle ran müssen | `game/scripts/game_state.gd` (alle Zahlen, Speichern und Tastenbelegung in 219 Zeilen), `game/scenes/main.tscn`, `docs/PLAN.md` | Heute arbeiten drei KI-Sitzungen gleichzeitig in einem Ordner. Es gibt keine Regel dafür |
| 9 | Typangaben sind nicht erzwungen | `game/project.godot` enthält keine Warn-Einstellungen, GitHub prüft weder Stil noch Typen | Die Warnung für fehlende Typen ist in Godot ab Werk aus. Bisher hält sich der Code freiwillig daran |
| 10 | Ein alter Spielstand wird verworfen | `load_game()` in `game_state.gd`: Passt die Versionsnummer nicht, startet ein neues Spiel | Jetzt egal. Ab der ersten öffentlichen Demo verlieren Spieler so ihren Fortschritt |
| 11 | KI-erzeugte Inhalte werden nicht erfasst | `game/assets/LIZENZEN.md` hat dafür keine Spalte | Steam fragt vor dem Release danach, siehe Abschnitt “Belegte Best Practices” |
| 12 | Kein Zielbild für die Fabrik | Es gibt keine Architektur-Seite. Phase 3 und 4 bringen Gebäude, Fahrzeuge und Arbeiter | Ohne Vorgabe erfindet jede Sitzung ein eigenes Muster. Der Hauptordner mischt außerdem Clicker-Dateien (`js/`, `css/`, `scripts/`, `images (1).jpg`) mit dem Spiel |

## Änderungsvorschlag

Drei Pakete, geordnet nach Risiko. Paket A sind reine Doku-Korrekturen, Paket B kleine neue Werkzeuge, Paket C Entscheidungen für das Team. Keine bestehende Datei wird in A oder B verschoben oder umbenannt.

### Paket A: Doku richtigstellen

| Nr. | Änderung | Datei | Löst Befund |
| --- | --- | --- | --- |
| A1 | Satz zu `PROJECT_RULES.md` ersetzen: “gilt nur für den 2D-Clicker, für `game/` gilt diese Datei”. Fehlerbehandlung und Commit-Format stehen dann direkt in `AGENTS.md`. Das entscheidet O3 so, wie dort schon vorgeschlagen | `AGENTS.md`, `docs/ENTSCHEIDUNGEN.md` | 3 |
| A2 | Neuer Abschnitt “Fallen”: Godot-API im Zweifel in der 4.8-Doku nachschlagen statt aus dem Gedächtnis, `.tscn` nach jeder Textänderung mit Import und Rauchtest prüfen, Tests fassen nie den echten Spielstand an. Hier landet künftig alles, was man einer KI zweimal sagen musste | `AGENTS.md` | 7 |
| A3 | Neue Regel für gleichzeitiges Arbeiten: pro Aufgabe ein eigener Git-Worktree, wer `main.tscn` oder `game_state.gd` anfasst, schreibt es im Plan hinter die Aufgabe | `AGENTS.md` | 8 |
| A4 | Doku-Tabelle nur noch in `AGENTS.md`, `ARBEITSWEISE.md` verweist darauf | `docs/ARBEITSWEISE.md` | 7 |
| A5 | “E1 bis E14” auf “E1 bis E15” korrigieren | `docs/ENTSCHEIDUNGEN.md`, `docs/PLAN.md` | 5 |
| A6 | Abschnitt “Stand” streichen und auf den Plan verweisen, Dateiliste auf die fünf wichtigsten Einstiege kürzen | `game/README.md` | 5, 7 |
| A7 | Spalte “Mit KI erzeugt? Womit?” ergänzen | `game/assets/LIZENZEN.md` | 11 |
| A8 | Drei Zeilen ganz oben: Das Steam-Spiel liegt in `game/`, Einstieg ist `AGENTS.md` | `README.md` | 6 |

A5 und A6 berühren Dateien, an denen gerade der Spielcode-Thread arbeitet. Sie kommen erst, wenn dessen Stand auf `dev` liegt. A8 ändert Marcos README und braucht sein Okay.

### Paket B: Werkzeuge

| Nr. | Änderung | Neue Datei | Löst Befund |
| --- | --- | --- | --- |
| B1 | Ein Prüfbefehl: findet Godot selbst (auch den langen Windows-Namen), startet Import, Unit-Tests und Rauchtest, endet mit Fehlercode bei Rot. Doku und GitHub rufen nur noch dieses Skript auf | `game/tools/check.ps1` und `game/tools/check.sh` | 2 |
| B2 | Bildschirmfoto-Werkzeug: startet das Spiel mit Fenster, fährt eine Liste fester Kamerapunkte ab (Hauptmenü, Laden, Wald, Zentrale) und speichert Bilder. Die KI sieht sie an und legt sie dem Menschen vor | `game/tools/screenshots.gd` mit Szene | 1 |
| B3 | Fehlende Typangabe wird zum Fehler (Warnung `UNTYPED_DECLARATION`), `addons/` bleibt ausgenommen | Einstellung in `game/project.godot` | 9 |
| B4 | Balance als Test: Ein Skript spielt die ersten zehn Minuten nur mit Zahlen durch und prüft zum Beispiel “Axt nach 4 bis 7 Minuten erreichbar”. Gehört zu `P2-07` | `game/tests/unit/test_balance.gd` | neu |
| B5 | Stil-Prüfung auf GitHub mit `gdformat` und `gdlint`. Vorher testen, ob das Werkzeug Godot 4.8 schon versteht | Schritt in `game-tests.yml` | 9 |

B3 ändert `project.godot` und gehört deshalb in den Spielcode-Thread. B1 und B2 sind neue Dateien und stören niemanden.

Nur für Claude Code, von jedem selbst einzurichten: eine Erlaubnisliste für die drei Testbefehle, damit nicht jedes Mal nachgefragt wird, und ein Kurzbefehl wie `/pruefen`, der B1 startet. Das sind Sicherheits-Einstellungen, die lege ich nicht selbst an.

### Paket C: Entscheidungen für das Team

**C1 Szenen-Regel.** Drei Wege, wie Szenen entstehen:

| Variante | So läuft es | Vorteil | Nachteil |
| --- | --- | --- | --- |
| 1 Alles aus Code | Wie heute: Skripte erzeugen Menüs und Modelle | KI arbeitet schnell, kaum Konflikte in Szenen-Dateien | Niemand kann im Editor etwas verschieben, Skripte werden lang |
| 2 Mischform (Empfehlung) | Logik und Erzeugtes (Wald, Formen) bleibt Code. Menüs, Anzeigen und Gebäude werden `.tscn`. Die KI darf `.tscn` als Text schreiben und prüft mit B1 und B2 | Menschen können im Editor nachbessern, Skripte bleiben kurz | Szenen-Dateien brauchen Absprache, wer gerade dran ist |
| 3 Szenen nur von Hand im Editor | Wie die Regel heute wörtlich lautet | Sauberste Szenen | Passt nicht zu E12, weil die KI fast alles baut |

**C2 Zielbild vor Phase 3.** Eine Seite `docs/ARCHITEKTUR.md` mit höchstens zwei Bildschirmseiten: wie Gebäude, Waren und Arbeiter als Daten beschrieben werden, wie die Fabrik pro Zeitschritt rechnet, wie der Spielstand aufgebaut ist. Entsteht nach eurer Arbeitsweise mit Varianten und Beispiel.

**C3 `GameState` entlasten.** `P2-08` vorziehen, bevor `P2-07` an den Zahlen dreht. Speichern und Tastenbelegung bekommen eigene Skripte. Danach arbeiten zwei Leute seltener in derselben Datei.

**C4 Ordner nach Mechanik ab Phase 3.** Statt alles in `scripts/` und `scenes/` bekommt jede Mechanik einen Ordner mit Szene, Skript und Daten, zum Beispiel `game/buildings/sawmill/`. Der Umzug der bestehenden Dateien passiert einmal, an einem Tag, an dem sonst niemand am Spiel arbeitet.

**C5 Hauptordner aufräumen.** Den 2D-Clicker in einen Ordner `clicker/` legen, zusammen mit O7. Das ändert Marcos Live-Seite und ist seine Entscheidung.

**C6 Spielstände übernehmen.** Vor der ersten öffentlichen Demo bekommt `load_game()` eine Umrechnung alter Versionen statt des Neustarts.

## Belegte Best Practices

Diese Aussagen stehen so in den verlinkten Seiten, die am 16.12.2026 im Volltext gelesen wurden.

| Aussage | Quelle | Was das hier heißt |
| --- | --- | --- |
| Die Anweisungsdatei soll unter 200 Zeilen bleiben. Längere Dateien werden schlechter befolgt | [Claude Code: Memory](https://code.claude.com/docs/en/memory.md) | `AGENTS.md` passt. Neue Regeln nur aufnehmen, wenn dafür etwas anderes rausfliegt |
| Hinein gehört, was ein Modell nicht aus dem Code lesen kann: Prüfbefehle, irreführende Stellen, Entscheidungen, alles zweimal Korrigierte. Aufbau und Dateilisten gehören raus | [Claude Code: Best Practices](https://code.claude.com/docs/en/best-practices.md) | Begründet A2, A4 und A6 |
| Widersprechen sich zwei Anweisungen, wählt das Modell möglicherweise willkürlich | [Claude Code: Memory](https://code.claude.com/docs/en/memory.md) | Begründet A1 und C1 |
| Anweisungen sind Kontext, kein Zwang. Was nie passieren darf, sichert man technisch ab | [Claude Code: Memory](https://code.claude.com/docs/en/memory.md) | “`main` nie direkt ändern” steht nur als Satz da. Ein Branch-Schutz auf GitHub erzwingt es |
| Dem Modell eine Prüfung geben, die bestanden oder nicht bestanden meldet: Test, Build, Stil-Prüfung oder ein Bildschirmfoto neben dem Entwurf. Als Beleg den Befehl mit Ausgabe oder das Bild verlangen | [Claude Code: Best Practices](https://code.claude.com/docs/en/best-practices.md) | Tests sind da. Das Bild fehlt, siehe B2 |
| Zwischen Aufgaben neu anfangen. Nach zwei gescheiterten Korrekturen ist eine frische Sitzung mit besserem Auftrag fast immer besser als ein dritter Versuch | [Claude Code: Best Practices](https://code.claude.com/docs/en/best-practices.md) | Eine Plan-Aufgabe, eine Sitzung |
| Parallele Sitzungen bekommen je einen eigenen Git-Worktree. Eine zweite Sitzung ist der einfachste unabhängige Prüfer | [Claude Code: Best Practices](https://code.claude.com/docs/en/best-practices.md) | Begründet A3 |
| Liegt in einem Unterordner eine eigene `AGENTS.md`, gilt die nächstgelegene. Was im Chat steht, geht immer vor | [agents.md](https://agents.md/) | Später möglich: eine eigene Datei in `game/`, wenn die Hauptdatei zu lang wird |
| Dateien möglichst nah an der Szene ablegen, zu der sie gehören. Ordner und Dateien in snake\_case | [Godot 4.8: Project organization](https://docs.godotengine.org/en/4.8/tutorials/best_practices/project_organization.html) | Begründet C4 |
| Git LFS muss stehen, bevor die ersten großen Dateien im Repo landen. Unter Windows `core.autocrlf` auf `input` stellen | [Godot 4.8: Version control systems](https://docs.godotengine.org/en/4.8/tutorials/best_practices/version_control_systems.html) | Vor `P6-01` (Asset-Packs) entscheiden. Die Zeilenenden regelt schon `game/.gitattributes` |
| Typangaben machen GDScript schneller. Die Warnung `UNTYPED_DECLARATION` ist ab Werk aus. Warnungen lassen sich in den Projekteinstellungen einzeln zu Fehlern machen | [Godot 4.8: Static typing](https://docs.godotengine.org/en/4.8/tutorials/scripting/gdscript/static_typing.html), [Warning system](https://docs.godotengine.org/en/4.8/tutorials/scripting/gdscript/warning_system.html) | Begründet B3 |
| Autoloads passen für Systeme mit breiter Zuständigkeit, die ihre eigenen Daten verwalten. Nachteil ist der globale Zugriff: Jede Stelle im Code kann sie verändern. Für geteilte Daten nennt die Doku Resources als Alternative | [Godot 4.8: Autoloads versus regular nodes](https://docs.godotengine.org/en/4.8/tutorials/best_practices/autoloads_versus_regular_nodes.html) | `GameState` als Drehscheibe ist in Ordnung. Die Zahlen gehören in Daten-Dateien, siehe C3 |
| Steam fragt vor dem Release nach KI-Inhalten, die mit dem Spiel ausgeliefert und von Spielern konsumiert werden, etwa Grafik, Ton, Erzähltext und Übersetzung. Effizienzgewinne durch Werkzeuge sind laut Seite nicht der Fokus | [Steamworks: Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey) | Dass der Code mit KI entsteht, ist nicht das Thema der Abfrage. Story-Texte, Bilder, Musik oder Übersetzungen aus KI müsst ihr beschreiben können, siehe A7 |

Diese Punkte stammen nur aus Suchergebnissen und sind nicht im Volltext geprüft:

- Godot zeichnet im Modus `--headless` nichts, Bildschirmfotos brauchen ein Fenster oder einen virtuellen Bildschirm ([Godot-Forum](https://ask.godotengine.org/150510/godot-headless-not-same-godot-window-cant-render-the-backend)). Deshalb läuft B2 zuerst nur lokal.
- `gdformat` und `gdlint` aus dem [GDScript Toolkit](https://github.com/Scony/godot-gdscript-toolkit) prüfen Stil und Format für Godot 4. Ob die aktuelle Fassung 4.8 vollständig versteht, ist offen.
- GitClear misst seit 2024 mehr kopierten Code und weniger Umbau in Projekten mit KI-Hilfe ([Bericht 2026](https://www.gitclear.com/write_only_mode_ai_research)). Der Anbieter verkauft Analyse-Werkzeuge, die Methode ist umstritten.
- Es gibt mehrere Godot-MCP-Server, über die eine KI den Editor steuern und Bilder aufnehmen kann. Deren Angaben stammen von den Projekten selbst.

## Eigene Einschätzung

Diese Punkte sind Erfahrung und Urteil von Claude, keine belegten Fakten.

- **Rückkopplung schlägt Doku.** Jede Sache, die die KI selbst prüfen kann, spart euch eine Runde. Deshalb würde ich B1, B2 und B4 vor jeder weiteren Doku-Arbeit bauen.
- **Godot-Wissen der Modelle ist lückenhaft.** Modelle mischen Godot 3 und 4 und kennen die neueste Version oft nicht sicher. Der Import fängt Tippfehler ab, aber kein falsches Verhalten. Daher die Regel, in der 4.8-Doku nachzuschlagen.
- **Deutsch in der Doku ist kein Problem.** Aktuelle Modelle arbeiten damit so gut wie mit Englisch. Englische Bezeichner im Code und deutsche Texte passen.
- **Kein Godot-MCP-Server im Moment.** Das ist fremder Code mit Zugriff auf eure Rechner und muss dreimal eingerichtet werden. B2 bringt den größten Teil des Nutzens ohne dieses Risiko.
- **Aufgaben in Phase 3 sind zu groß für eine Sitzung.** `P3-02` (Fahrzeug) und `P3-03` (Bausystem) würde ich beim Start in je drei bis fünf Aufgaben mit eigener Spec teilen. Die Aufgaben in Phase 2 haben die richtige Größe.
- **Zweite Sitzung als Prüfer.** Bei größeren Mechaniken liest eine frische Sitzung die Änderung gegen die Spec, bevor sie nach `dev` geht. Wer baut, übersieht die eigenen Fehler.
- **Abkürzungen zum Testen.** Vor Phase 4 braucht ihr Hilfen wie “Geld geben”, “Zeit vorspulen” und fertige Spielstände für Stunde eins und zwei. Sonst spielt jeder Mensch und jeder Rauchtest jedes Mal von der Nagelfeile an.
- **Spielgefühl aufschreiben.** Was ihr beim Spielen merkt, steht am besten in einem Satz unter der Aufgabe im Plan. Die KI kann es nicht fühlen, aber lesen.
- **`export_presets.cfg` gehört später ins Repo.** `game/.gitignore` schließt die Datei aus. Für automatische Steam-Builds in Phase 7 muss sie drin sein. Zugangsdaten stehen laut Godot-Doku seit 4.1 nicht mehr in dieser Datei.
- **Rein KI-erzeugte Bilder und Musik sind rechtlich unsicher.** Ob sie urheberrechtlich geschützt sind, ist je nach Land offen. Das wurde hier nicht geprüft. Es spricht dafür, bei Asset-Packs mit CC0 zu bleiben.

Was ich bewusst nicht vorschlage: weitere Doku-Dateien über `ARCHITEKTUR.md` hinaus, eine eigene `AGENTS.md` pro Ordner, eine Umstellung der Doku auf Englisch oder einen großen Ordner-Umbau, solange drei Sitzungen gleichzeitig im Repo arbeiten.

## Quellen

Im Volltext gelesen am 16.12.2026:

- [Claude Code: Memory](https://code.claude.com/docs/en/memory.md). Die ersten rund 40.000 von 55.000 Zeichen wörtlich, der Rest als Zusammenfassung
- [Claude Code: Best Practices](https://code.claude.com/docs/en/best-practices.md)
- [agents.md](https://agents.md/)
- [Godot 4.8: Version control systems](https://docs.godotengine.org/en/4.8/tutorials/best_practices/version_control_systems.html)
- [Godot 4.8: Project organization](https://docs.godotengine.org/en/4.8/tutorials/best_practices/project_organization.html)
- [Godot 4.8: Static typing](https://docs.godotengine.org/en/4.8/tutorials/scripting/gdscript/static_typing.html)
- [Godot 4.8: Warning system](https://docs.godotengine.org/en/4.8/tutorials/scripting/gdscript/warning_system.html)
- [Godot 4.8: Autoloads versus regular nodes](https://docs.godotengine.org/en/4.8/tutorials/best_practices/autoloads_versus_regular_nodes.html)
- [Steamworks: Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)

Nur als Suchergebnis gelesen:

- [Godot-Forum zu `--headless`](https://ask.godotengine.org/150510/godot-headless-not-same-godot-window-cant-render-the-backend)
- [GDScript Toolkit](https://github.com/Scony/godot-gdscript-toolkit)
- [GitClear: AI Code Quality in 2026](https://www.gitclear.com/write_only_mode_ai_research)
- [PC Gamer zur Steam-Abfrage, Januar 2026](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/)
