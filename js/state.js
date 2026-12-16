/**
 * state.js — Spielzustand und Persistenz
 * Single Responsibility: Verwaltet den gesamten Spielzustand, speichert/lädt
 * aus localStorage und liefert berechnete Produktionswerte.
 */
const PRICE = 10;                          // € pro verkauftem Baum
const SAVE_KEY = "tannenfabrik_v2";
const MAX_OFFLINE_HOURS = 12;              // Max. Offline-Progress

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
  starBonus: 0.30,          // +30 % pro Stern
  starClickBonus: 0.10,     // +10 % Klick-Schaden pro Stern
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

/** Aktuelle Bäume pro Sekunde (Elfen + Rentier + Schlitten + Sterne). */
function elfRate() {
  const base = S.elves * BALANCING.elfBaseRate * (1 + S.level);
  const rentier = S.rentiers * BALANCING.rentierRate;
  const sled = S.sleds * BALANCING.sledRate;
  const starBonus = 1 + S.stars * BALANCING.starBonus;
  return (base + rentier + sled) * starBonus;
}

/** Kostenfunktionen (exponentiell steigend — klassischer Idle-Loop). */
const costs = {
  sharp: () => Math.round(BALANCING.sharpBaseCost * BALANCING.sharpFactor ** S.sharp),
  elf:   () => Math.round(BALANCING.elfBaseCost * BALANCING.elfFactor ** S.elves),
  level: () => Math.round(200 * BALANCING.elfLevelFactor ** S.level),
  rentier: () => Math.round(BALANCING.rentierBaseCost * BALANCING.rentierFactor ** S.rentiers),
  sled: () => Math.round(BALANCING.sledBaseCost * BALANCING.sledFactor ** S.sleds),
};

function prestigeCost() {
  return Math.round(BALANCING.starBaseCost * BALANCING.starFactor ** S.stars);
}

/** Ein Baum wird verkauft. */
function sell(n) {
  S.sold += n;
  S.money += n * PRICE;
  save();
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
  reset() { S = fresh(); save(); },
};