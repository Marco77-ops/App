# Santas Tannenfabrik 3D — Prototyp

Ein kleiner spielbarer 3D-Prototyp in Ego-Sicht, als Anschauungsbeispiel für die
nächste Stufe des Spiels. Er liegt bewusst in einem eigenen Ordner und fasst den
bestehenden 2D-Clicker im Repo-Wurzelverzeichnis nicht an.

## Starten

Im Repo-Wurzelverzeichnis:

```bash
python -m http.server 4173
```

Dann `http://localhost:4173/3d/` öffnen. Ein Doppelklick auf `index.html` reicht
nicht, weil der Browser JavaScript-Module nur über einen Webserver lädt.

## Steuerung

- **WASD** laufen, **Shift** rennen, **Maus** umsehen
- **Linke Maustaste halten**: Baum fällen
- Über Stämme laufen sammelt sie ein
- Im **gelben Ring** an der Zentrale werden getragene Stämme verkauft
- **E** an der Zentrale öffnet den Laden

## Was der Prototyp zeigt

Der ganze Bogen im Kleinen: von Hand bis zur Automatisierung.

1. Mit der Nagelfeile dauert ein Baum ewig und man trägt nur 3 Stämme.
2. Bessere Werkzeuge (Handsäge, Axt, Kettensäge) und Schlitten lösen das.
3. Elfen fällen von allein, aber die Stämme bleiben liegen. Neuer Engpass.
4. Der Holz-LKW sammelt die Stämme ein und fährt sie zur Zentrale.
5. Das Sägewerk macht aus Langholz Bretter, die fast das Dreifache bringen.
6. Ziel: kein Baum steht mehr.

## Technik

- [Three.js](https://threejs.org) r187 (MIT-Lizenz), als eine Datei in `vendor/`
  abgelegt. Kein Build-Schritt, kein `npm install` nötig.
- Alle Modelle sind im Code aus Grundformen gebaut, es gibt keine Asset-Dateien.

| Datei | Aufgabe |
|-------|---------|
| `js/config.js` | Alle Spielzahlen (Preise, Schaden, Tempo) |
| `js/world.js` | Boden, Wald, Stämme, Zentrale, Sägewerk, Schnee |
| `js/actors.js` | Elfen und Holz-LKW |
| `js/ui.js` | HUD, Laden, Hinweise |
| `js/main.js` | Spielzustand, Steuerung, Hauptschleife |

In der Browser-Konsole hilft `game.state.money = 5000` zum schnellen Ausprobieren.

## Bekannte Grenzen

- Kein Speichern, nach dem Neuladen fängt man von vorn an.
- Elfen und LKW fahren durch Bäume hindurch.
- Die Balance ist grob geschätzt.
- Noch nicht in der CI-Pipeline und nicht auf GitHub Pages.
