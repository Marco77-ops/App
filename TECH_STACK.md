# Tech Stack — Santas Tannenfabrik

## Aktueller Stack

| Schicht | Technologie | Begründung |
|---------|-------------|------------|
| Sprache | JavaScript (ES5-kompatibel, window.Namespace) | Kein Build-Schritt, läuft direkt im Browser |
| Styling | CSS (CSS-Variablen, Dark Theme) | Einfach, keine Abhängigkeiten |
| Build | Keiner (static files) | Direkter Einsatz auf GitHub Pages |
| Lokale Dev | `python3 -m http.server` | Standardbibliothek, keine Installation nötig |
| Hosting | GitHub Pages | Kostenlos, CI/CD integriert |
| CI/CD | GitHub Actions | Validierung, Smoke-Test, Deployment |
| Speicherung | `localStorage` (Browser) | Kein Backend nötig |

---

## Überdenken: Optionen

### Option A — Beibehalten: Vanilla JS (Empfohlen für dieses Projekt)

**Vorteile:**
- Kein Build-Schritt, Dateien werden direkt geladen
- Keine Abhängigkeiten, keine Sicherheitslücken durch npm-Pakete
- Einfach zu verstehen für neue Mitwirkende
- Perfekt geeignet für ein kleines Idle-Spiel (< 1000 LOC)
- ISO 25010 "Portability" optimal (läuft überall)

**Nachteile:**
- Keine Typisierung (JS statt TS)
- window.Namespace statt ESM-Module (weniger modern, aber funktional)

**Empfehlung:** Beibehalten. Für ein kleines Browser-Spiel ohne Komplexität ist ein Build-Overkill.

---

### Option B — TypeScript + Build-Tool (Vite/esbuild)

**Vorteile:**
- Statische Typisierung fängt Fehler früher ab
- Bessere IDE-Unterstützung (Autocompletion, Refactoring)
- ESM-Module statt window.Namespace

**Nachteile:**
- Build-Schritt nötig (kompliziertere lokale Dev-Umgebung)
- Abhängigkeiten (npm, node_modules)
- GitHub Actions braucht Node.js-Setup
- Überdimensioniert für < 1000 LOC

**Empfehlung:** Nur wenn das Projekt deutlich wächst (mehr Mitwirkende, mehr Features).

---

### Option C — Leichtes Framework (Preact/Vue)

**Vorteile:**
- Komponentenbasierte UI
- Reaktive Datenbindung

**Nachteile:**
- Framework-Overhead für ein Canvas-Spiel
- Lernkurve für Mitwirkende
- Nicht notwendig, da UI größtenteils statisch ist

**Empfehlung:** Nicht geeignet. Das Spiel ist Canvas-basiert, die UI ist sekundär.

---

## Entscheidungsvorlage

| Kriterium | Vanilla JS (aktuell) | TypeScript + Build |
|-----------|---------------------|-------------------|
| Einfachheit | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ |
| Wartbarkeit | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| Performance | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| Keine Abhängigkeiten | ✅ | ❌ (npm) |
| Direkt auf Pages | ✅ | ❌ (Build nötig) |

**Empfohlene Entscheidung:** Bei **Vanilla JS** bleiben. Der Stack ist minimalistisch, wartbar und erfüllt alle ISO-25010-Anforderungen für dieses Projekt.

---

## Offene Fragen für das Team

1. Sollten wir bei Vanilla JS bleiben oder auf TypeScript umstellen?
2. Sollten wir ESM-Module (`type="module"`, `import/export`) einführen statt `window.Game*`?
3. Sollte eine Linting-Regel (ESLint) in die CI aufgenommen werden?
