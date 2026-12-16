/**
 * achievements.js — Erfolgssystem
 * Single Responsibility: Verwaltet Erfolge, prüft Bedingungen und vergibt
 * Sterne als Belohnung. Persistiert freigeschaltete Erfolge separat.
 */
const ACHIEVEMENTS = [
  { id: "first", name: "Erster Baum", desc: "Verkaufe deinen ersten Baum.", reward: 1 },
  { id: "lumberjack", name: "Holzfäller", desc: "Verkaufe 100 Bäume.", reward: 2 },
  { id: "forest", name: "Wald", desc: "Verkaufe 1.000 Bäume.", reward: 5 },
  { id: "elf", name: "Elfenarmee", desc: "Stelle 10 Elfen ein.", reward: 2 },
  { id: "sharp", name: "Rasier scharf", desc: "Schärfe dein Werkzeug auf Stufe 5.", reward: 2 },
  { id: "rentier", name: "Rentier", desc: "Kaufe ein Rentier.", reward: 3 },
  { id: "prestige", name: "Sternenstaub", desc: "Erhalte deinen ersten Weihnachtsstern.", reward: 5 },
  { id: "million", name: "Millionär", desc: "Erreiche 1.000.000 €.", reward: 10 },
];

let achieved = new Set();
try {
  const raw = localStorage.getItem("tannen_achievements");
  if (raw) achieved = new Set(JSON.parse(raw));
} catch (e) {
  console.warn("Konnte Erfolge nicht laden:", e);
}

/** Prüft alle Erfolge, vergibt Sterne für neue, rendert die Liste. */
function checkAndRender() {
  const box = document.getElementById("achievements");
  if (!box) return;
  box.textContent = "";

  ACHIEVEMENTS.forEach((a) => {
    const already = achieved.has(a.id);
    const unlocked = !already && checkCondition(a);

    if (unlocked) {
      achieved.add(a.id);
      window.GameState.S.stars += a.reward;
      window.GameAudio.playAchieve();
      floatText("+" + a.reward + " ⭐", window.innerWidth / 2, 120, "#f2c14e");
    }

    const d = document.createElement("div");
    d.className = "ach" + (achieved.has(a.id) ? " done" : "");
    d.innerHTML = `<span title="${a.desc}">${a.name}</span><span>${achieved.has(a.id) ? "✅" : "⬜"}</span>`;
    box.appendChild(d);
  });

  localStorage.setItem("tannen_achievements", JSON.stringify([...achieved]));

  const starsEl = document.getElementById("stars");
  const multEl = document.getElementById("starMult");
  if (starsEl) starsEl.textContent = window.GameState.S.stars;
  if (multEl) multEl.textContent = (1 + window.GameState.S.stars * 0.25).toFixed(2) + "x";
}

function checkCondition(a) {
  const S = window.GameState.S;
  switch (a.id) {
    case "first": return S.sold >= 1;
    case "lumberjack": return S.sold >= 100;
    case "forest": return S.sold >= 1000;
    case "elf": return S.elves >= 10;
    case "sharp": return S.sharp >= 5;
    case "rentier": return S.rentiers >= 1;
    case "prestige": return S.stars >= 1;
    case "million": return S.money >= 1e6;
    default: return false;
  }
}

function getAchievements() {
  return ACHIEVEMENTS;
}

window.GameAchievements = { checkAndRender, getAchievements };

// floatText wird von canvas.js bereitgestellt
window.floatText = window.floatText || function () {};