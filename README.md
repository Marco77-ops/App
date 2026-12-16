# Santas Tannenfabrik — Idle Clicker

Ein statisches Browser-Idle-Game, serviert aus `index.html`.

## Spielprinzip

Fälle Tannenbäume, verkaufe sie und investiere den Erlös in Werkzeuge,
Automatisierung und dauerhafte Upgrades. Klassischer Idle-Loop mit
exponentiell steigenden Kosten und wachsender Produktion.

### Features

- **Aktives Klicken**: Verschiedene Werkzeuge (Nagelfeile → Handsäge → Axt → Kettensäge → Rentier → Schlitten) mit unterschiedlicher Schlag-Mechanik
- **Automatisierung**: Elfen einstellen und ausbilden, Rentier und Schlitten kaufen für passive Produktion
- **Offline-Progress**: Während du weg bist, werden Bäume automatisch verkauft (max. 12 Std.)
- **Prestige-System**: Weihnachtssterne kaufen für dauerhaften Produktions-Multiplikator (+25% pro Stern)
- **Erfolge**: 8 Erfolge mit Sternen-Belohnungen
- **Sound**: Untermalung mit ein- und ausschaltbarer Audioausgabe
- **Speichern**: Automatischer und manueller Spielstand via `localStorage`

## Lokale Entwicklung

```bash
python3 -m http.server 4173
```

Öffne `http://localhost:4173/`.

## Projektstruktur

```
index.html          # HTML-Gerüst (keine Inline-Styles/Logs mehr)
css/style.css       # Alle Styles (CSS-Variablen, Dark Theme)
js/state.js         # Spielzustand, Persistenz, Produktionswerte (Single Responsibility)
js/audio.js         # Sound-System (Web Audio API)
js/achievements.js  # Erfolgssystem mit Belohnungen
js/ui.js            # UI-Rendering (Shop, Prestige, Erfolge, Offline-Info)
js/canvas.js        # Canvas-Rendering, Input, Partikel, floatText
js/main.js          # Initialisierung, Haupt-Loop, Modul-Orchestrierung
MVP.html            # Kompatibilitäts-Weiterleitung zu index.html
```

## CI/CD

GitHub Actions validiert die statischen Dateien und führt einen HTTP-Smoke-Test bei jedem Push und Pull Request durch. Erfolgreiche Pushes auf `main` werden auf GitHub Pages deployed.

Die Pipeline kopiert explizit die `css/` und `js/` Verzeichnisse in das Pages-Artifact, damit das komplette Spiel deployed wird.

SOLID-Prinzipien und ISO 25010-Qualitätsmerkmale (Wartbarkeit, Performance, Zuverlässigkeit, Nutzbarkeit) wurden bei der Refaktorisierung berücksichtigt.

`MVP.html` bleibt als kompatibler Einstiegspunkt erhalten und leitet auf `index.html` weiter.