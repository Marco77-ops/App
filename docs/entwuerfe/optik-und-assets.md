# Optik und Assets: Wie wird das Spiel schöner?

**Vorschlag vom 16.12.2026, noch nichts entschieden.** Ausgearbeitet von Claude im Auftrag
von Alexandros. Entschieden wird zu dritt, über den offenen Punkt O17 in
[ENTSCHEIDUNGEN.md](../ENTSCHEIDUNGEN.md).

## Worum es geht

Der Stil ist gesetzt: Low-Poly, erst Formen aus dem Code, später Asset-Packs mit freier
Lizenz (E6). Offen ist, wie das Spiel sauberer und schöner wird und welchen Weg ihr bei den
Modellen geht. Kurz gesagt: erst das Licht, dann freie Packs, Kaufen und KI-Modelle nur im Notfall.

## Zwei Hebel, die man trennen muss

| Hebel | Was dazugehört | Kosten | Wirkung |
|-------|----------------|--------|---------|
| 1 Licht und Stimmung | Farbpalette, Himmel, Nebel in der Ferne, weiche Schatten, leichtes Leuchten, Farbabstimmung des ganzen Bildes | 0 €, alles in Godot eingebaut | Groß. Dieselben Modelle sehen danach deutlich besser aus |
| 2 Modelle | Bäume, Gebäude, Fahrzeuge, Figuren, Werkzeuge | 0 € bis einige hundert € | Groß, aber erst sichtbar, wenn Hebel 1 stimmt |

Einschätzung: Der größte Sprung für das wenigste Geld ist Hebel 1. Er ist nötig, egal
welche Modelle später kommen, und kann sofort passieren. Godot bringt Nebel, Leuchten,
Schatten in Ecken, Farbabstimmung und mehrere Arten der Helligkeitsumrechnung mit
([Godot-Doku](https://docs.godotengine.org/en/4.8/tutorials/3d/environment_and_post_processing.html)).

## Fünf Wege zu Modellen

| Weg | Was es ist | Kosten | Darf es in ein Steam-Spiel? | Darf es ins Repo? | Vorteil | Nachteil |
|-----|------------|--------|-----------------------------|-------------------|---------|----------|
| A Weiter aus Code | Wie heute: die KI baut Formen als Code | 0 € | Ja, alles gehört euch | Ja | Einheitlich, jede KI kann es ändern, keine Lizenzfragen | Bleibt klobig. Fahrzeuge, Figuren und Animationen sind so kaum gut zu machen |
| B Freie Packs (CC0) | Fertige Low-Poly-Modelle, die jeder frei nutzen darf | 0 €, Zusatzpakete rund 10 bis 15 $ | Ja, auch kommerziell und ohne Namensnennung | Ja | Sofort hübsch, große Auswahl, kein Risiko | Viele Spiele nutzen dieselben Packs. Packs verschiedener Leute passen nicht von selbst zusammen |
| C Kaufpacks | Große Kataloge im einheitlichen Stil, zum Beispiel Synty | Rund 50 $ pro Pack (nur als Suchergebnis gelesen) | Ja, laut Lizenz für jedes Spiel und jede Engine | **Nein.** Die Dateien dürfen nicht außerhalb des Teams geteilt werden, das Repo ist öffentlich | Sehr großer Katalog aus einem Guss, auch Fahrzeuge und Figuren | Offiziell nur für Unity und Unreal unterstützt. Repo müsste privat werden oder die Modelle außerhalb liegen |
| D KI-erzeugte Modelle | Dienste wie Meshy machen aus Text oder Bild ein 3D-Modell | Ab 19 € im Monat | Ja im Bezahl-Tarif, die Modelle gehören dann euch. Steam verlangt aber, dass ihr das angebt (E17) | Ja im Bezahl-Tarif | Genau das Modell, das fehlt | Qualität für sauberes Low-Poly ist unsicher und braucht Nacharbeit. Ob KI-Modelle urheberrechtlich geschützt sind, ist offen |
| E Selbst modellieren oder beauftragen | Blender lernen oder jemanden bezahlen | Blender kostet nichts, eure Zeit schon. Preise für Aufträge wurden nicht recherchiert | Ja | Ja | Eigener Stil, den sonst niemand hat | Dauert am längsten oder kostet am meisten |

### Die freien Packs im Einzelnen

Alle drei stehen unter CC0. Anklicken zeigt Vorschaubilder.

| Pack | Inhalt | Kosten | Passt zu |
|------|--------|--------|----------|
| [Kenney Holiday Kit](https://kenney.nl/assets/holiday-kit) | 100 Modelle, Weihnachten, Bäume, Hütte, zuletzt erneuert im Dezember 2024 | 0 € | Zentrale, Deko, Weihnachts-Touch |
| [Kenney Nature Kit](https://kenney.nl/assets/nature-kit) | 330 Modelle, Bäume, Felsen, Pflanzen | 0 € | Wald, verschiedene Baumarten, Kulisse |
| [Quaternius Stylized Nature MegaKit](https://quaternius.com/packs/stylizednaturemegakit.html) | 116 Naturmodelle, ein Teil kostenlos | 0 €, der Rest über Unterstützer-Tarife | Wald mit mehr Details |
| [KayKit Forest Nature Pack](https://kaylousberg.itch.io/kaykit-forest) | Über 100 Modelle kostenlos, über 200 im Zusatzpaket, acht Farbvarianten, Godot ist ausdrücklich genannt | 0 €, Zusatzpaket ab 9,99 $ | Wald, Jahreszeiten über Farbvarianten |

So sieht Kenneys Stil aus:

![Kenney Holiday Kit](https://kenney.nl/media/pages/assets/holiday-kit/9e62ea4066-1733923957/preview.png)

![Kenney Nature Kit](https://kenney.nl/media/pages/assets/nature-kit/2d81fc716e-1677698893/preview.png)

## Empfehlung

Ein Weg in Stufen. Keine Stufe kostet Geld, und keine verbaut die nächste.

1. **Jetzt: ein Stimmungs-Durchgang (Hebel 1).** Eine Aufgabe im Plan. Die KI baut zwei bis
   drei Stimmungen (zum Beispiel "klarer Wintermorgen", "Dämmerung mit warmem Licht aus der
   Zentrale", "Schneetreiben") und legt sie als Bildschirmfotos nebeneinander. Dafür gibt es
   jetzt `game/tools/screenshots.sh`. Ihr wählt aus.
2. **Vor Phase 3: Probe mit den freien Packs (Weg B).** Dieselbe Lichtung dreimal, einmal
   je Pack-Familie (Kenney, Quaternius, KayKit), wieder als Bilder nebeneinander. Ihr wählt
   eine Familie als Stil-Vorgabe. Alles Weitere richtet sich in Farben und Formen danach.
3. **Was es in den Packs nicht gibt, bleibt Code (Weg A)**, in denselben Farben. Das betrifft
   vermutlich Sägewerk, Harvester und alles sehr Spezielle.
4. **Kaufpacks (Weg C) und KI-Modelle (Weg D) erst, wenn B nicht reicht.** C verlangt vorher
   die Entscheidung, ob das Repo privat wird. D verlangt die Angabe bei Steam, und ein Teil
   der Spieler lehnt KI-Grafik ab. Diese Einschätzung zur Stimmung der Spieler ist nicht belegt.

Was für diese Reihenfolge spricht: Sie passt zu E6, kostet nichts, alles darf im
öffentlichen Repo liegen, und ihr seht jedes Mal Bilder, bevor ihr euch festlegt. Die
Packs mit mehreren Baumarten und Farbvarianten passen auch zu E18 (mehrere Holzarten,
nicht nur Weihnachten).

Was dagegen spricht: Freie Packs sieht man in vielen kleinen Spielen. Wenn euch ein eigener
Look wichtig ist, führt auf Dauer kein Weg an E vorbei, zumindest für die Dinge, die man
ständig sieht: Werkzeug in der Hand, Zentrale, Elfen.

## Was noch nicht geprüft ist

- Wie die Packs in eurem Spiel wirklich aussehen. Das zeigt erst die Probe in Stufe 2.
- Preise der Kaufpacks. Die Seite des Anbieters ließ sich nicht laden, die 50 $ stammen aus einem Suchergebnis.
- Preise für beauftragte Modelle.
- Die Qualität von KI-Modellen für diesen Stil.

## Quellen

Im Volltext gelesen am 16.12.2026:

- Kenney: [Holiday Kit](https://kenney.nl/assets/holiday-kit), [Nature Kit](https://kenney.nl/assets/nature-kit),
  [Lizenz-Fragen](https://kenney.nl/support). Dort steht, dass alle Assets CC0 sind, auch für
  kommerzielle Projekte, und dass keine Namensnennung nötig ist.
- [Quaternius Stylized Nature MegaKit](https://quaternius.com/packs/stylizednaturemegakit.html)
- [KayKit Forest Nature Pack](https://kaylousberg.itch.io/kaykit-forest)
- [Synty: Lizenz für Einmalkäufe](https://syntystore.com/pages/end-user-licence-agreement), Fassung vom 9. Juli 2026:
  nicht auf eine Engine beschränkt, fünf Plätze je Lizenz, Quelldateien dürfen nicht außerhalb
  des Teams geteilt werden. [Synty: Fragen und Antworten](https://syntystore.com/community/faq):
  offizielle Unterstützung nur für Unity und Unreal.
- Meshy: [Nutzungsrechte](https://help.meshy.ai/en/articles/9992001-can-i-use-my-generated-assets-for-commercial-projects),
  [Preise](https://www.meshy.ai/pricing)
- [Steamworks: Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey) zur Angabe von KI-Inhalten
- [Godot 4.8: Environment and post-processing](https://docs.godotengine.org/en/4.8/tutorials/3d/environment_and_post_processing.html),
  zum größeren Teil wörtlich gelesen
