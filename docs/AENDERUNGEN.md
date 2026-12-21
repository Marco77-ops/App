# Änderungsprotokoll

Was wann auf `dev` gelandet ist und wie man es wieder zurücknimmt. Neueste Aufgabe oben.
Wer eine Aufgabe nach `dev` bringt, trägt sie hier in einem **eigenen Commit** ein. Dann lässt sich
der Commit der Aufgabe später ohne Konflikt zurücknehmen.

Zurücknehmen heißt: `git revert <Commit>` auf einem Branch von `dev`, Prüfbefehl laufen lassen, nach
`dev` bringen. Das legt einen neuen Commit an, der die Änderung aufhebt. Nichts geht verloren, und ein
Revert lässt sich selbst wieder zurücknehmen.

| Datum | Aufgabe | Commit | Was dazukam | Was bewusst wegblieb | Zurücknehmen |
|-------|---------|--------|-------------|----------------------|--------------|
| 21.12.2026 | `P4-05` Übersicht, was stockt | `07f07bb` | Signalsäule auf Sägewerk, Polter und Holz-LKW: Grün läuft, Gelb wartet, Rot steht. Steht das Sägewerk (Bretter voll, kein LKW) oder der LKW (Polter zu weit weg), kommen nach 3 s links eine kurze Meldung mit Ton und ein Pfeil mit Entfernung, der auch am Bildrand die Richtung zeigt. Läuft alles, bleibt der Bildschirm frei. Spec: `docs/specs/uebersicht.md`, Entscheidung E28. | Meldung bei fehlendem Holz und bei vollem Polter. Tafel mit der ganzen Kette. Zahlen wie "Bretter pro Minute". Elfen, Wald und Verkauf in der Übersicht. Einstellung zum Abschalten. | `git revert 07f07bb`. Spielstände sind nicht betroffen. Nur die Meldung abschalten: `ALERT_DELAY` in `game/data/balance.gd` auf `INF`. |
| 21.12.2026 | `P4-03` Holz-LKW mit Ladeplatz | `779bcbf` | Im Laden hinter dem Rückewagen für 3.500 €. Der Kauf stellt das Schild für den Ladeplatz auf, danach fährt der LKW von selbst Ladeplatz, Sägewerk, Zentrale: 60 Stämme je Fuhre, 240 Bretter zurück, 720 €. Er lädt aus dem Polter (bis 18 m) und vom Boden (bis 8 m), fährt um Bäume, Felsen und Gebäude herum und wartet, wenn der Spieler im Weg steht. **E** am Schild versetzt den Ladeplatz gratis. Ohne Sägewerk verkauft er die Stämme. Dazu: Der Rauchtest darf im Prüfbefehl länger laufen. Spec: `docs/specs/holz-lkw.md`, Entscheidung E26. | Elfen, die Holz bringen (`P4-01`). Lampe und Meldung bei Stau (`P4-05`). Fahrplan mit wählbaren Halten. Mehrere LKW, Ausbau, Anhänger, Mitfahren. Echtes Rangieren, er wendet auf der Stelle. | `git revert 779bcbf`. Spielstände bleiben gültig, der LKW samt Ladung ist danach weg. |
| 21.12.2026 | `P4-04` Lager als Puffer (Polter) | `47ff1cb` | Holzstapel mit festen Plätzen, im Laden für 600 €, frei platzierbar: 120 Plätze, Ausbau auf 240 (400 €) und 480 (1.500 €). **E** legt Stämme ab oder holt sie, auch vom und auf den Rückewagen. Schild mit Füllstand, voll ist rot. Dazu: Der Laden hat sechs Reihen, die Kreise sind etwas kleiner, "Schließen" steht oben. Neben einem Gebäude gilt E jetzt dem Rückewagen, wenn man ihn genauer ansieht. Stümpfe und Felsen haben wieder einen Deckel. Spec: `docs/specs/lager.md`, Entscheidung E27. | Elfen und LKW, die das Polter benutzen. Lampe und Meldung bei Stau (`P4-05`). Mehrere Polter, Versetzen, Abreißen. Bretter im Polter. | `git revert 47ff1cb`. Spielstände bleiben gültig, das Polter und die Stämme darin sind danach weg. |
| 21.12.2026 | Prüfbefehl (ohne Plan-Nummer) | `0a430ed` | `check.sh` wird jetzt rot, wenn eine Testdatei nicht kompiliert. GUT übersprang sie bisher und meldete trotzdem "bestanden". | | `git revert 0a430ed` |
| 21.12.2026 | Wahl zur Automation (`P4-01` bis `P4-05`) | `06b87dd` | Alexandros' Wahl aus den Entwürfen steht als E24 bis E28 in `docs/ENTSCHEIDUNGEN.md`, seine Meinung dazu, wie Elfen ins Spiel kommen, bei O12. Am Spiel ändert sich nichts. | O12 bleibt offen, bis Marco und Emre sich eingetragen haben. | `git revert 06b87dd` |
| 17.12.2026 | Entwürfe für `P4-01` bis `P4-05` | `8f5c374` | Nur Entwürfe, am Spiel ändert sich nichts: `docs/entwuerfe/phase4-automation/` mit je drei Varianten zum Durchklicken für Arbeiter, Holz-LKW, Lager und Übersicht, dazu drei Figuren für die Elfen. Jede Frage mit Empfehlung und dem, was sich bewährt hat. Hinweis im Plan vor `P4-01`. | Jede Entscheidung, die trifft das Team. Code, Spec und Tests zu den vier Aufgaben. Entwürfe für `P4-06` (folgt aus den vier) und `P4-07` (hängt an O5 und O8). | `git revert 8f5c374`. Betrifft nur `docs/`. |
| 17.12.2026 | `P4-10` Unlesbaren Spielstand aufheben | `06485cd` | Kann das Spiel einen Spielstand nicht lesen (kaputt oder aus einer anderen Fassung), bleibt die Datei vor dem ersten Speichern als `savegame_unlesbar_1.json` daneben liegen, statt überschrieben zu werden. Derselbe Inhalt nur einmal, höchstens 20 Kopien. Schutz für die Umbauten am Spielstand, die Phase 4 bringt. | Ein Hinweis im Spiel. Alte Spielstände umrechnen (`P7-06`). Umbau des Spielstands auf Version 2. Sicherungen lesbarer Spielstände. | `git revert 06485cd`. Spielstände bleiben gültig, schon angelegte Kopien bleiben liegen. |
| 17.12.2026 | `P4-08` Abkürzungen zum Testen | `784a502` | Testmodus für uns: **F1** schaltet ihn ein, dann gibt **1** 1.000 €, **2** spult vierfach vor, **3** und **4** laden die fertigen Spielstände "Stunde eins" und "Stunde zwei". Anzeige oben rechts in Pink. Ab der ersten Abkürzung speichert das Spiel in `savegame_test.json`, der echte Spielstand bleibt unberührt. Nur in Entwickler-Builds. Spec: `docs/specs/testabkuerzungen.md`. | Testspielstand nach dem Beenden weiterspielen. Eigene Vorlagen. Zeitsprung um einen festen Betrag. Weitere Abkürzungen (Bäume nachwachsen, springen). Ein Menü zum Anklicken. | `git revert 784a502`. Spielstände bleiben gültig, `savegame_test.json` bleibt liegen und stört nicht. Nur abschalten: `ENABLED` in `game/scripts/dev_tools.gd` auf `false`. |
| 17.12.2026 | `P4-09` Waldplan als Daten | `5af8b0f` | Vorarbeit ohne sichtbare Änderung: `game/scripts/sim/forest_plan.gd` rechnet allein aus dem Startwert der Welt aus, wo welcher Baum steht. `main.gd` pflanzt danach. Der Wald ist Baum für Baum derselbe wie vorher (verglichen für vier Startwerte), ein Unit-Test hält das fest. Grundlage für die Testspielstände (`P4-08`) und für Arbeiter (`P4-01`). | Eine Liste der noch stehenden Bäume in `GameState`. Bäume als MultiMesh. Alles, was man sieht. | `git revert 5af8b0f`. Spielstände bleiben gültig. Vorher `P4-08` zurücknehmen, falls es schon auf `dev` ist, die Testspielstände benutzen den Waldplan. |
| 17.12.2026 | `P3-11` Kran lädt selbst auf | `ab34ef2` | Steht der Rückewagen, holt der Kran jeden Stamm im Umkreis von 7 m auf die Ladefläche, einen alle halbe Sekunde, auch wenn der Spieler ausgestiegen ist. Ausleger schwenkt mit, der Stamm schwebt im Bogen. Zahlen in `Balance.VEHICLE`. Spec: `docs/specs/kran.md`. | Kran selbst steuern. Seil oder Greifer bis zum Boden. Abladen mit dem Kran. Ein Schalter für den Kran. Ein eigener Kran-Ton. | `git revert ab34ef2`. Spielstände bleiben gültig. Nur abschalten: `crane_reach` in `Balance.VEHICLE` auf 0. |
| 17.12.2026 | Entwürfe ins Repo (ohne Plan-Nummer) | `b71215f` | Die Entwürfe aus dem Chat liegen als Kopie unter `docs/entwuerfe/`: Hauptmenü, Laden und Belohnungsmomente zum Durchklicken (je Ordner `index.html` doppelt anklicken), dazu Roadmap und Best Practices als Markdown. Was wo liegt und was gewählt wurde: `docs/entwuerfe/README.md`. Am Spiel ändert sich nichts. | Die Laufzeit von Claudes Design-Fläche (fremder Code, gehört nicht ins Repo). An ihrer Stelle steht `dc-shim.js`, ein kleiner eigener Ersatz. Bewegen, Zoomen und Kommentieren der Zeichenfläche gibt es deshalb hier nicht. | `git revert b71215f`. Nimmt auch die drei Verweise in `docs/PLAN.md` und `docs/specs/belohnung.md` zurück, die Links zu claude.ai bleiben stehen. |
| 17.12.2026 | `P3-16` Schlitten abstellen | `8f89caa` | Taste R stellt den Schlitten samt Ladung ab und nimmt ihn aus der Nähe wieder. Hinweise unten im Bild, Zeile "Schlitten (abgestellt): 6 / 10" oben links, Ort und Ladung im Spielstand. Spec: `docs/specs/schlitten.md`. | Stämme vom Boden direkt auf den abgestellten Schlitten laden. Schlitten an den Rückewagen hängen. Ein Symbol, das zum vergessenen Schlitten führt. Frei belegbare Tasten. | `git revert 8f89caa`. Ein Spielstand mit abgestelltem Schlitten lädt danach normal, die Ladung auf dem Schlitten geht dabei verloren. |
| 17.12.2026 | `P3-10` Belohnungsmomente | `d73dddc` | Nächstes Ziel unter dem Kontostand (Icon, Balken, "45 / 60 €", gold und Ton bei "kaufbar"). Zahltag beim Verkauf (Erlös tickt in Schritten, Summe am Ende). Spec: `docs/specs/belohnung.md`, Entscheidung E23. | Prämien für Zwischenziele beim Fällen (greift O14 vor). Ziele außerhalb des Ladens. Der kleine Text "+15 €" beim Verkauf ist entfallen. | `git revert d73dddc`. Einzeln abschalten: siehe "Zurücknehmen" in der Spec. Danach in `docs/PLAN.md` den Haken bei P3-10 und in `docs/ENTSCHEIDUNGEN.md` E23 prüfen, der Revert nimmt beides mit zurück. |
| 17.12.2026 | `P3-15` Laden als Stufenleiter | `8f9b29f` | Laden mit fünf Reihen, Icons und Rückmeldung beim Kauf (E22). | Siehe `docs/PLAN.md` bei P3-15. | `git revert 8f9b29f`. Achtung: P3-10 benutzt `shop_model.gd` und die Icons aus diesem Commit, also vorher P3-10 zurücknehmen. |

## Ohne Rückfrage entschieden

Entscheidungen, die eine KI getroffen hat, während niemand zum Fragen da war. Jede lässt sich einzeln
ändern, ohne die Aufgabe zurückzunehmen. Die Liste mit Begründung steht in der jeweiligen Spec.

- `P4-05`: fünf Punkte, siehe "Ohne Rückfrage entschieden" in `docs/specs/uebersicht.md`
  (Meldung nur, wenn der Spieler gebraucht wird, fehlendes Holz ist gelb und still, volles Polter rot ohne
  Meldung, Lampe des LKW auf dem Fahrerhaus, keine Tafel "Du schaust gerade auf").
- `P4-03`: acht Punkte, siehe "Ohne Rückfrage entschieden" in `docs/specs/holz-lkw.md`
  (Preis und Platz im Laden, kein eigenes Lager am Ladeplatz, getrennter Platz für Stämme und Bretter, ohne
  Sägewerk direkt zur Zentrale, Umfahren statt Schneise, Warten auf den Spieler, Versetzen gratis, Wenden auf
  der Stelle).
- `P4-04`: sechs Punkte, siehe "Ohne Rückfrage entschieden" in `docs/specs/lager.md`
  (Bauen kostet 600 €, nur ein Polter, nur Stämme, E legt erst ab und holt dann, "Nächstes Ziel" schlägt es erst
  mit dem Rückewagen vor, der Laden ist etwas dichter).
- `P4-10`: zwei Punkte. Die Aufgabe stand nicht im Plan, sie schützt Spielstände vor den Umbauten in Phase 4.
  Und es gibt keinen Hinweis im Spiel, die Kopie entsteht still (nur eine Warnung im Protokoll).
- `P4-08`: sieben Punkte, siehe "Ohne Rückfrage entschieden" in `docs/specs/testabkuerzungen.md`
  (Tasten F1 und 1 bis 4, erst einschalten und dann wirken die Tasten, eigene Datei für den Testspielstand,
  Inhalt der beiden Spielstände ist geschätzt, Vorspulen macht alles schneller, Texte des Testmodus stehen
  im Code statt in `texte.csv`, `P4-09` ist dazugekommen).
- `P4-09`: ein Punkt. Die Aufgabe stand nicht im Plan. Sie ist dazugekommen, weil die Testspielstände aus
  `P4-08` wissen müssen, wo Bäume stehen. Am Spiel ändert sie nichts.
- `P3-11`: sechs Punkte, siehe "Ohne Rückfrage entschieden" in `docs/specs/kran.md`
  (Kran arbeitet ohne Taste, auch wenn der Spieler ausgestiegen ist, nur im Stand, nimmt jeden Stamm in
  Reichweite, auch mit G abgelegte, 7 m und 0,5 s je Stamm sind geschätzt, nur Stämme und keine Bretter).
- `P3-16`: sechs Punkte, siehe "Ohne Rückfrage entschieden" in `docs/specs/schlitten.md`
  (dass der Schlitten gemeint war, Taste R, Hinweis steht dauerhaft unten, Ladung bleibt auf dem Schlitten,
  Nehmen nur aus der Nähe, kein Symbol zum Wiederfinden). Die Aufgabe stand im Plan als "erst nachfragen".
- `P3-10`: fünf Punkte, siehe "Ohne Rückfrage entschieden" in `docs/specs/belohnung.md`
  (welches Ziel gezeigt wird, kaufbares Ziel bleibt stehen, "+15 €" entfällt, Pulsieren nur dreimal,
  Platz der Anzeige).
