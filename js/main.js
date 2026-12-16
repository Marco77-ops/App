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

  // Idle-Produktion (Elfen, Rentier, Schlitten)
  const rate = GS.elfRate();
  elfAcc += rate * dt;
  const n = Math.floor(elfAcc);
  if (n) {
    elfAcc -= n;
    GS.sell(n);
    ACH.checkAndRender();
  }

  // Canvas rendern
  CV.draw();

  // UI alle ~150ms aktualisieren (Performance)
  if (t - uiTimer > 150) {
    uiTimer = t;
    UI.updateMoneyDisplay();
    UI.renderShop(); // Button-Enable/Disable neu berechnen
    UI.renderPrestige();
  }

  requestAnimationFrame(loop);
}

// elfAcc außerhalb der Funktion für Closure
let elfAcc = 0;

init();