/**
 * achievements.js — Erfolgssystem
 * Single Responsibility: Verwaltet Erfolge, prüft Bedingungen und vergibt
 * Sterne als Belohnung. Persistiert freigeschaltete Erfolge separat.
 */
const ACHIEVEMENTS = [
  { id: "first", name: "Erster Baum", desc: "Verkaufe deinen ersten Baum.", reward: 1 },
  { id: "lumberjack", name: "Holzfäller", desc: "Verkaufe 100 Bäume.", reward: 2 },
  { id: "forest", name: "Wald", desc: "Verkaufe 1.000 Bäume.", reward: 5 },
  { id: "forest_king", name: "Waldkönig", desc: "Verkaufe 10.000 Bäume.", reward: 5 },
  { id: "forest_emperor", name: "Waldkaiser", desc: "Verkaufe 100.000 Bäume.", reward: 10 },
  { id: "elf", name: "Elfenarmee", desc: "Stelle 10 Elfen ein.", reward: 2 },
  { id: "elf_legion", name: "Elfenlegion", desc: "Stelle 50 Elfen ein.", reward: 5 },
  { id: "elf_horde", name: "Elfenhorde", desc: "Stelle 200 Elfen ein.", reward: 10 },
  { id: "sharp", name: "Rasier scharf", desc: "Schärfe dein Werkzeug auf Stufe 5.", reward: 2 },
  { id: "razor", name: "Rasierklinge", desc: "Schärfe dein Werkzeug auf Stufe 20.", reward: 5 },
  { id: "rentier", name: "Rentier", desc: "Kaufe ein Rentier.", reward: 3 },
  { id: "herde", name: "Rentierherde", desc: "Kaufe 10 Rentiere.", reward: 5 },
  { id: "sled", name: "Schlitten", desc: "Kaufe einen Schlitten.", reward: 3 },
  { id: "sled_fleet", name: "Schlittenflotte", desc: "Kaufe 10 Schlitten.", reward: 5 },
  { id: "sled_armada", name: "Schlittenarmada", desc: "Kaufe 50 Schlitten.", reward: 10 },
  { id: "prestige", name: "Sternenstaub", desc: "Erhalte deinen ersten Weihnachtsstern.", reward: 5 },
  { id: "million", name: "Millionär", desc: "Erreiche 1.000.000 €.", reward: 10 },
  { id: "tycoon", name: "Tannen-Tycoon", desc: "Erreiche 10.000.000 €.", reward: 10 },
  { id: "magnat", name: "Tannen-Magnat", desc: "Erreiche 100.000.000 €.", reward: 20 },
  { id: "golden", name: "Goldener Augenblick", desc: "Klicke eine Goldene Tanne.", reward: 3, hidden: true },
  { id: "combo", name: "Klick-König", desc: "Erreiche eine Klick-Combo von 10.", reward: 5, hidden: true },
  { id: "world1", name: "Waldretter", desc: "Holze die erste Welt komplett kahl.", reward: 10 },
  { id: "world5", name: "Waldzerstörer", desc: "Schließe 5 Welten ab.", reward: 15 },
  { id: "world10", name: "Axtapokalypse", desc: "Schließe 10 Welten ab.", reward: 25 },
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
    case "forest_king": return S.sold >= 10000;
    case "forest_emperor": return S.sold >= 100000;
    case "elf": return S.elves >= 10;
    case "elf_legion": return S.elves >= 50;
    case "elf_horde": return S.elves >= 200;
    case "sharp": return S.sharp >= 5;
    case "razor": return S.sharp >= 20;
    case "rentier": return S.rentiers >= 1;
    case "herde": return S.rentiers >= 10;
    case "sled": return S.sleds >= 1;
    case "sled_fleet": return S.sleds >= 10;
    case "sled_armada": return S.sleds >= 50;
    case "prestige": return S.stars >= 1;
    case "million": return S.money >= 1e6;
    case "tycoon": return S.money >= 1e7;
    case "magnat": return S.money >= 1e8;
    case "golden": return S.goldenClicked === true;
    case "combo": return S.clickCombo >= 10;
    case "world1": return S.worldIndex >= 2; // erste Welt abgeschlossen = auf Welt 2
    case "world5": return S.worldIndex >= 6; // 5 Welten abgeschlossen = auf Welt 6
    case "world10": return S.worldIndex >= 11; // 10 Welten abgeschlossen = auf Welt 11
    default: return false;
  }
}

function getAchievements() {
  return ACHIEVEMENTS;
}

window.GameAchievements = { checkAndRender, getAchievements };

// floatText wird von canvas.js bereitgestellt
window.floatText = window.floatText || function () {};