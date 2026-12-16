/**
 * main.js — Spiel-Initialisierung und Haupt-Loop
 * Single Responsibility: Initialisiert alle Module, startet den
 * requestAnimationFrame-Loop und koordiniert Idle-Progress sowie UI-Updates.
 * Abhängigkeits-Inversion: Haupt-Modul orchestriert, enthält keine
 * domäneneigene Logik selbst.
 */

let prev = performance.now();
let uiTimer = 0;

function init() {
  const GS = window.GameState;
  const GA = window.GameAudio;
  const UI = window.GameUI;
  const CV = window.GameCanvas;
  const ACH = window.GameAchievements;

  // Globaler Fehler-Handler: Zeigt JS-Fehler in der UI statt stumm schwarz zu bleiben
  window.addEventListener("error", (e) => {
    const msg = e.message || e.error?.message || "Unbekannter Fehler";
    const lineno = e.lineno || "?";
    const filename = e.filename || "?";
    console.error(`JS-Fehler in ${filename}:${lineno}: ${msg}`);
    // Fehler sichtbar im Canvas-Bereich
    const errBox = document.getElementById("js-error");
    if (!errBox) {
      const div = document.createElement("div");
      div.id = "js-error";
      div.style.cssText =
        "position:fixed;top:10px;left:10px;z-index:1000;background:#b3262d;color:#fff;padding:12px;border-radius:6px;max-width:400px;font-family:sans-serif;font-size:13px;line-height:1.4;";
      div.innerHTML = `<strong>JavaScript-Fehler:</strong><br>${filename}:${lineno}<br>${msg}`;
      document.body.appendChild(div);
    } else {
      errBox.innerHTML += `<br><br>${filename}:${lineno}<br>${msg}`;
    }
  });

  // Unhandled Promise Rejections
  window.addEventListener("unhandledrejection", (e) => {
    console.error("Unhandled Promise Rejection:", e.reason);
  });

  // Module initialisieren
  UI.initUI();
  UI.renderShop();
  UI.renderPrestige();
  UI.renderOffline();
  ACH.checkAndRender();

  // Canvas-Resize bei Fensteränderung
  window.addEventListener("resize", () => CV.resize());

  // AudioContext bei erster Interaktion initialisieren (Browser-Policy)
  document.body.addEventListener("pointerdown", () => GA.getAudio(), { once: true });
  document.body.addEventListener("keydown", () => GA.getAudio(), { once: true });

  requestAnimationFrame(loop);
}

/** Haupt-Loop (60fps). */
function loop(t) {
  const GS = window.GameState;
  const UI = window.GameUI;
  const CV = window.GameCanvas;
  const ACH = window.GameAchievements;

  const dt = Math.min(1, (t - prev) / 1000);
  prev = t;

  // Offline-Progress beim ersten Frame
  if (!window.__offlineShown) {
    UI.renderOffline();
    window.__offlineShown = true;
  }

  // Zufallsereignis: Goldene Tanne pro Frame prüfen (Cookie-Clicker-Prinzip)
  GS.trySpawnGolden();

  // Idle-Produktion (Elfen, Rentier, Schlitten)
  const rate = GS.elfRate();
  elfAcc += rate * dt;
  const n = Math.floor(elfAcc);
  if (n) {
    elfAcc -= n;
    GS.sell(n);
    ACH.checkAndRender();
  }

  // Canvas rendern (mit Fehler-Fallback)
  try {
    CV.draw();
  } catch (e) {
    console.error("Fehler im Canvas-Render:", e);
  }

  // UI alle ~150ms aktualisieren (Performance)
  if (t - uiTimer > 150) {
    uiTimer = t;
    try {
      UI.updateMoneyDisplay();
      UI.renderShop(); // Button-Enable/Disable neu berechnen
      UI.renderPrestige();
      // Combo-Anzeige
      const comboEl = document.getElementById("combo");
      const combo = GS.getClickCombo();
      if (combo > 1) {
        comboEl.textContent = "COMBO ×" + combo.toFixed(1);
        comboEl.classList.add("show");
      } else {
        comboEl.classList.remove("show");
      }
    } catch (e) {
      console.error("Fehler im UI-Update:", e);
    }
  }

  requestAnimationFrame(loop);
}

// elfAcc außerhalb der Funktion für Closure
let elfAcc = 0;

init();