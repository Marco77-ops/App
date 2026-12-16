# Projektregeln — Santas Tannenfabrik

Diese Regeln sind verbindlich für alle Änderungen am Repository. Sie basieren auf
**SOLID-Prinzipien** und **ISO/IEC 25010** (Software product quality).

---

## 1. SOLID-Prinzipien

| Prinzip | Bedeutung für dieses Projekt |
|---------|------------------------------|
| **S** — Single Responsibility | Jedes Modul hat genau eine Verantwortung (z. B. `state.js` nur Spielzustand, `audio.js` nur Sound). |
| **O** — Open/Closed | Module sind offen für Erweiterung (neue Werkzeuge, Erfolge), aber geschlossen für Änderung bestehenden Codes. |
| **L** — Liskov Substitution | Wenn Interfaces/Typen eingeführt werden, müssen Implementierungen untereinander austauschbar sein. |
| **I** — Interface Segregation | Kleine, spezifische APIs statt großer monolithischer Objekte (z. B. `GameAudio`, `GameUI`, `GameCanvas` getrennt). |
| **D** — Dependency Inversion | Hochlevel-Logik (`main.js`) hängt nicht von konkreten Implementierungen ab, sondern orchestriert über klare Schnittstellen. |

### Konkrete Regeln

1. **Keine Inline-Skripte in `index.html`** — alles JavaScript liegt in `js/`.
2. **Keine Inline-Styles in `index.html`** — alles CSS liegt in `css/`.
3. **Ein Modul = eine Verantwortung** — kein Modul darf gleichzeitig Zustand, Rendering und Audio verwalten.
4. **Globale Variablen vermeiden** — Austausch über `window.Game*` Namespace oder explizite Parameter.
5. **Fehlerbehandlung** — `try/catch` bei `localStorage`, `null`-Checks für DOM-Elemente, Console-Warnungen statt Stillschweigen.

---

## 2. ISO/IEC 25010 — Qualitätsmerkmale

| Merkmal | Anforderung | Umsetzung im Projekt |
|---------|-------------|---------------------|
| **Functional suitability** | Das Spiel erfüllt seinen Zweck (Idle Clicker mit Klick, Auto, Prestige) | Alle Kern-Features implementiert und getestet |
| **Performance efficiency** | 60 FPS, geringe Latenz bei Klicks | `requestAnimationFrame`, UI-Updates nur alle 150 ms |
| **Compatibility** | Läuft in modernen Browsern ohne Build-Schritt | Vanilla HTML/CSS/JS, keine Abhängigkeiten |
| **Usability** | Selbsterklärende UI, Tooltips, visuelles Feedback | Tooltips, Floating Text, Screen-Shake, Partikel |
| **Reliability** | Keine Abstürze, Speichern funktioniert | `try/catch` bei localStorage, Fallback-Werte |
| **Security** | Keine XSS, kein externer Code | Keine `eval()`, kein `innerHTML` mit Nutzerdaten, lokale Speicherung nur |
| **Maintainability** | Einfach zu verstehen und zu ändern | Modulare Struktur, klare Kommentare, deutsche Dokumentation |
| **Portability** | Läuft auf jedem Webserver, lokal und auf GitHub Pages | Statische Dateien, kein Build, keine Server-seitige Logik |

---

## 3. Commit-Regeln

Jeder Commit muss folgende Kriterien erfüllen:

- [ ] Alle JS-Dateien bestehen `node --check`
- [ ] `index.html` enthält keine Inline-Skripte oder Inline-Styles
- [ ] CI/CD-Pipeline kopiert alle benötigten Assets (`css/`, `js/`, Bilder)
- [ ] README ist aktuell, falls neue Features hinzugekommen sind
- [ ] Commit-Mail folgt dem Format: `Typ: Beschreibung` (z. B. `Feature: Rentier hinzugefügt`)

---

## 4. Definition of Done (DoD)

Ein Feature gilt als fertig, wenn:

- [ ] Code ist modular und folgt SOLID
- [ ] Alle ISO-25010-Merkmale sind berücksichtigt
- [ ] Manueller Test im Browser erfolgreich
- [ ] CI/CD-Pipeline läuft grün
- [ ] Dokumentation (README, PROJECT_RULES) aktualisiert
