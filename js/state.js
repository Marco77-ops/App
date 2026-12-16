/**
 * state.js — Spielzustand und Persistenz
 * Single Responsibility: Verwaltet den gesamten Spielzustand, speichert/lädt
 * aus localStorage und liefert berechnete Produktionswerte.
 */
const PRICE = 10;                          // € pro verkauftem Baum
const SAVE_KEY = "tannenfabrik_v2";
const MAX_OFFLINE_HOURS = 12;              // Max. Offline-Progress
const WORLD_TREES_BASE = 100000;           // Bäume in der ersten Welt
const WORLD_TREES_FACTOR = 1.5;            // Jede nächste Welt hat 50 % mehr Bäume

/* Balancing-Konfiguration — zentraler Ort für alle Spielzahlen */
const BALANCING = {
  // Klick-Werkzeug
  sharpBaseCost: 30,
  sharpFactor: 1.8,
  sharpDamagePerLevel: 0.25,
  // Passive Produktion
  elfBaseCost: 60,
  elfFactor: 1.40,
  elfBaseRate: 0.06,        // Bäume/Sek pro Elf (Stufe 0)
  elfLevelFactor: 2.5,
  // Rentier
  rentierBaseCost: 300,
  rentierFactor: 1.65,
  rentierRate: 0.6,
  // Schlitten
  sledBaseCost: 1500,
  sledFactor: 1.75,
  sledRate: 3.0,
  // Prestige
  starBaseCost: 12000,
  starFactor: 1.4,
  starBonus: 0.30,          // +30 % Produktion pro Stern
  starClickBonus: 0.10,     // +10 % Klick-Schaden pro Stern
  // Zufallsereignis (Goldene Tanne)
  goldenBaseChance: 0.0015, // pro Frame Grundwahrscheinlichkeit
  goldenMinInterval: 600,   // Frames zwischen zwei Ereignissen
  goldenDuration: 900,      // Frames (ca. 15 Sek bei 60fps)
  goldenMoneyMult: 5,       // Sofort-Geld Multiplikator beim Klick
  goldenProdMult: 2,        // Temporäre Produktions-Verdopplung
  // Klick-Combo
  comboWindow: 120,         // Frames innerhalb derer ein Klick zur Combo zählt
  comboMax: 10,             // Maximale Combo-Stufe
  // Upgrades
  upgradeClickBase: 250,
  upgradeClickFactor: 2.0,
  upgradeProdBase: 1000,
  upgradeProdFactor: 2.2,
  upgradeElfBase: 800,
  upgradeElfFactor: 2.1,
  upgradeAutoBase: 600,
  upgradeAutoFactor: 2.0,
};

const TOOLS = [
  {name:"Nagelfeile",    baseCost:0,   hint:"Maustaste halten und kurz hin und her feilen."},
  {name:"Handsäge",      baseCost:120, hint:"Maustaste halten und in langen Zügen sägen."},
  {name:"Axt",           baseCost:720, hint:"Nach rechts ausholen, schnell nach links schlagen."},
  {name:"Kettensäge",    baseCost:3600, hint:"Ruhig, langsam durch den Stamm führen."},
  {name:"Rentier",       baseCost:18000, hint:"Rentier scharrt mit den Hufen — fällt Bäume von alleine."},
  {name:"Schlitten",     baseCost:90000, hint:"Der Schlitten transportiert ganze LKW-Ladungen."},
];

const fresh = () => ({
  money: 0,
  sold: 0,
  tool: 0,
  owned: 1,
  sharp: 0,
  elves: 0,
  level: 0,
  stars: 0,
  lastSave: Date.now(),
  rentiers: 0,
  sleds: 0,
  // Welt-Fortschritt (ursprüngliches Spielziel: alle Bäume der Welt abholzen)
  worldIndex: 1,                           // Aktuelle Welt (1 = erste)
  worldTrees: WORLD_TREES_BASE,            // Gesamtanzahl Bäume in dieser Welt
  remainingTrees: WORLD_TREES_BASE,        // Noch stehende Bäume
  // Upgrades (permanent, überleben Prestige teilweise nicht — siehe reset)
  upClick: 0,   // Klick-Wert Stufe
  upProd: 0,    // globale Produktion Stufe
  upElf: 0,     // Elf-Effizienz Stufe
  upAuto: 0,    // Auto-Verkauf Stufe
  // Zufallsereignis (Goldene Tanne)
  golden: null, // {x,y,type,life} oder null
  goldenTimer: 0, // Cooldown-Frames seit letztem Ereignis
  goldenActive: false,
  goldenLife: 0,
  // Klick-Combo
  clickCombo: 0,
  clickLastTime: 0,
  goldenClicked: false,
  // Gesamtproduktion für Baum-Evolution
  totalClicks: 0,
});

let S = fresh();
try {
  const stored = localStorage.getItem(SAVE_KEY);
  if (stored) Object.assign(S, JSON.parse(stored));
} catch (e) {
  console.warn("Konnte Spielstand nicht laden:", e);
}

/** Speichert den Zustand persistent. */
function save() {
  S.lastSave = Date.now();
  try { localStorage.setItem(SAVE_KEY, JSON.stringify(S)); } catch (e) {
    console.warn("Konnte Spielstand nicht speichern:", e);
  }
}

/** Gibt die Sekunden seit dem letzten Speichern zurück. */
function secondsSinceLastSave() {
  return (Date.now() - S.lastSave) / 1000;
}

/** Offline-Progress: wie viele Bäume wurden während der Abwesenheit verkauft? */
function offlineProgress() {
  const sec = secondsSinceLastSave();
  if (sec < 5 || !S.lastSave) return { seconds: 0, trees: 0, money: 0 };
  const offlineSeconds = Math.min(sec, MAX_OFFLINE_HOURS * 3600);
  const rate = elfRate();
  const trees = Math.floor(offlineSeconds * rate);
  return { seconds: offlineSeconds, trees, money: trees * PRICE };
}

/** Aktuelle Bäume pro Sekunde (Elfen + Rentier + Schlitten + Sterne + Upgrades + Goldener Bonus). */
function elfRate() {
  return elfRateWithUpgrades() * goldenProdMult();
}

/** Kostenfunktionen (exponentiell steigend — klassischer Idle-Loop). */
const costs = {
  sharp: () => Math.round(BALANCING.sharpBaseCost * BALANCING.sharpFactor ** S.sharp),
  elf:   () => Math.round(BALANCING.elfBaseCost * BALANCING.elfFactor ** S.elves),
  level: () => Math.round(200 * BALANCING.elfLevelFactor ** S.level),
  rentier: () => Math.round(BALANCING.rentierBaseCost * BALANCING.rentierFactor ** S.rentiers),
  sled: () => Math.round(BALANCING.sledBaseCost * BALANCING.sledFactor ** S.sleds),
  // Upgrades (exponentiell steigend)
  upClick: () => Math.round(BALANCING.upgradeClickBase * BALANCING.upgradeClickFactor ** S.upClick),
  upProd:  () => Math.round(BALANCING.upgradeProdBase * BALANCING.upgradeProdFactor ** S.upProd),
  upElf:   () => Math.round(BALANCING.upgradeElfBase * BALANCING.upgradeElfFactor ** S.upElf),
  upAuto:  () => Math.round(BALANCING.upgradeAutoBase * BALANCING.upgradeAutoFactor ** S.upAuto),
};

function prestigeCost() {
  return Math.round(BALANCING.starBaseCost * BALANCING.starFactor ** S.stars);
}

/* ── Upgrade-Effekte ── */

/** Klick-Schaden Multiplikator durch Upgrades + Sterne. */
function clickMult() {
  return (1 + S.upClick * 0.50) * (1 + S.stars * BALANCING.starClickBonus);
}

/** Globale Produktions-Multiplikator durch Upgrades + Sterne. */
function prodMult() {
  return (1 + S.upProd * 0.40) * (1 + S.stars * BALANCING.starBonus);
}

/** Elf-Basisrate mit Upgrade-Bonus. */
function elfRateWithUpgrades() {
  const base = S.elves * BALANCING.elfBaseRate * (1 + S.level) * (1 + S.upElf * 0.30);
  const rentier = S.rentiers * BALANCING.rentierRate;
  const sled = S.sleds * BALANCING.sledRate;
  const auto = S.upAuto * 0.5; // Auto-Verkauf: zusätzliche Bäume/Sek
  return (base + rentier + sled + auto) * prodMult();
}

/* ── Zufallsereignis: Goldene Tanne ── */

/** Versucht, pro Frame eine Goldene Tanne zu spawnen (Cookie-Clicker-Prinzip: zufällige Boni). */
function trySpawnGolden() {
  if (S.goldenActive || S.golden) return;
  S.goldenTimer++;
  if (S.goldenTimer < BALANCING.goldenMinInterval) return;
  if (Math.random() > BALANCING.goldenBaseChance) return;
  const W = window.innerWidth, H = window.innerHeight;
  const x = 100 + Math.random() * (W - 200);
  const y = 100 + Math.random() * (H - 200);
  const type = Math.random() < 0.5 ? "money" : "prod";
  S.golden = { x, y, type, life: BALANCING.goldenDuration };
  S.goldenActive = true;
  S.goldenTimer = 0;
}

/** Klickt auf die Goldene Tanne (falls Koordinaten treffen). Gibt true bei Treffer. */
function clickGolden(cx, cy) {
  if (!S.golden) return false;
  const dx = cx - S.golden.x;
  const dy = cy - S.golden.y;
  if (dx * dx + dy * dy > 90 * 90) return false;
  S.goldenClicked = true; // für Erfolg "Goldener Augenblick"
  const GS = window.GameState;
  if (S.golden.type === "money") {
    const bonus = Math.round(GS.elfRateWithUpgrades() * 60 * BALANCING.goldenMoneyMult);
    GS.sell(bonus / PRICE); // Geld als "verkaufte Bäume" verbuchen
    window.GameCanvas.floatText("🎁 +" + bonus.toLocaleString("de-DE") + " €", S.golden.x, S.golden.y, "#f2c14e");
    window.GameAudio.playPrestige();
  } else {
    S.goldenActive = true;
    S.goldenLife = BALANCING.goldenDuration;
    window.GameCanvas.floatText("⚡ 2x Produktion 15 Sek!", S.golden.x, S.golden.y, "#00ffff");
    window.GameAudio.playBuy();
  }
  S.golden = null;
  return true;
}

/** Frame-Update für das aktive Produktions-Bonus-Ereignis. Gibt aktuellen Prod-Multiplikator. */
function goldenProdMult() {
  if (!S.goldenActive) return 1;
  S.goldenLife--;
  if (S.goldenLife <= 0) {
    S.goldenActive = false;
    S.goldenLife = 0;
  }
  return S.goldenActive ? BALANCING.goldenProdMult : 1;
}

/* ── Klick-Combo ── */

/** Registriert einen Klick und gibt den Combo-Multiplikator (1.0 … 2.0). */
function registerClick() {
  const now = performance.now();
  const dt = now - S.clickLastTime;
  S.clickLastTime = now;
  if (dt < BALANCING.comboWindow) {
    S.clickCombo = Math.min(S.clickCombo + 1, BALANCING.comboMax);
  } else {
    S.clickCombo = 1;
  }
  return 1 + (S.clickCombo - 1) * 0.10; // +10% pro Combo-Stufe
}

/** Gibt den aktuellen Combo-Multiplikator zurück (ohne zu ändern). */
function getClickCombo() {
  return 1 + Math.max(0, S.clickCombo - 1) * 0.10;
}

/* ── Baum-Evolution (visueller Fortschritt) ── */

/** Gibt die Evolutions-Stufe des Baums anhand der verkauften Gesamtmenge zurück. */
function treeStage() {
  if (S.sold >= 10000) return 4; // magisch
  if (S.sold >= 1000) return 3;  // gold
  if (S.sold >= 100) return 2;   // Lichter
  if (S.sold >= 10) return 1;    // geschmückt
  return 0;                      // schlicht
}

/** Ein Baum wird verkauft. Begrenzt auf verbleibende Welt-Bäume. Gibt tatsächlich verkaufte Menge zurück. */
function sell(n) {
  if (n <= 0) return 0;
  const available = Math.max(0, S.remainingTrees);
  const really = Math.min(n, available);
  S.sold += really;
  S.remainingTrees = Math.max(0, S.remainingTrees - really);
  S.money += really * PRICE;
  save();
  return really;
}

/** Gibt true zurück, wenn die aktuelle Welt komplett abgeholzt ist. */
function worldCleared() {
  return S.remainingTrees <= 0;
}

/** Startet eine neue Welt (wie Prestige / Ascension): mehr Bäume, Sterne und Upgrades bleiben. */
function nextWorld() {
  if (!worldCleared()) return false;
  S.worldIndex++;
  S.worldTrees = Math.round(WORLD_TREES_BASE * WORLD_TREES_FACTOR ** (S.worldIndex - 1));
  S.remainingTrees = S.worldTrees;
  // Werkstatt zurücksetzen, aber Sterne, Upgrades und Welt-Index behalten
  S.money = 0;
  S.tool = 0;
  S.owned = 1;
  S.sharp = 0;
  S.elves = 0;
  S.level = 0;
  S.rentiers = 0;
  S.sleds = 0;
  save();
  return true;
}

// Export für andere Module (window-Objekt als einfaches Modul-System)
window.GameState = {
  S, TOOLS, PRICE, save, fresh,
  secondsSinceLastSave, offlineProgress, elfRate, costs, prestigeCost, sell,
  get money() { return S.money; },
  set money(v) { S.money = v; },
  get sold() { return S.sold; },
  set sold(v) { S.sold = v; },
  get tool() { return S.tool; },
  set tool(v) { S.tool = v; },
  get owned() { return S.owned; },
  set owned(v) { S.owned = v; },
  get sharp() { return S.sharp; },
  set sharp(v) { S.sharp = v; },
  get elves() { return S.elves; },
  set elves(v) { S.elves = v; },
  get level() { return S.level; },
  set level(v) { S.level = v; },
  get stars() { return S.stars; },
  set stars(v) { S.stars = v; },
  get rentiers() { return S.rentiers; },
  set rentiers(v) { S.rentiers = v; },
  get sleds() { return S.sleds; },
  set sleds(v) { S.sleds = v; },
  get lastSave() { return S.lastSave; },
  set lastSave(v) { S.lastSave = v; },
  reset() {
    S = fresh();
    // Upgrades überleben das Prestige (permanente Werkstatt-Verbesserungen)
    S.upClick = 0;
    S.upProd = 0;
    S.upElf = 0;
    S.upAuto = 0;
    save();
  },
  // Upgrades kaufen
  buyUpgrade(kind) {
    const cost = costs[kind]();
    if (S.money < cost) return false;
    S.money -= cost;
    S[kind]++;
    save();
    return true;
  },
  // Offline-Progress nutzt Upgrade-gebadete Rate
  offlineProgress() {
    const sec = secondsSinceLastSave();
    if (sec < 5 || !S.lastSave) return { seconds: 0, trees: 0, money: 0 };
    const offlineSeconds = Math.min(sec, MAX_OFFLINE_HOURS * 3600);
    const rate = elfRateWithUpgrades();
    const trees = Math.floor(offlineSeconds * rate);
    return { seconds: offlineSeconds, trees, money: trees * PRICE };
  },
  treeStage,
  registerClick,
  getClickCombo,
  clickMult,
  trySpawnGolden,
  clickGolden,
  goldenProdMult,
  worldCleared,
  nextWorld,
  worldIndex: { get() { return S.worldIndex; } },
  worldTrees: { get() { return S.worldTrees; } },
  remainingTrees: { get() { return S.remainingTrees; } },
  BALANCING,
};