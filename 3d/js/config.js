/**
 * config.js — Balancing und Spielzahlen an einem Ort.
 * Wer am Spielgefühl drehen will, dreht hier.
 */
export const CFG = {
  worldSize: 150,      // Kantenlänge des Waldes
  clearing: 15,        // baumfreier Radius um die Zentrale
  treeCount: 140,
  treeHp: 30,
  logsPerTree: 3,
  logPrice: 5,         // € pro Stamm (Langholz)
  plankPrice: 14,      // € pro Stamm, wenn er durchs Sägewerk läuft
  sawRate: 2,          // Stämme pro Sekunde im Sägewerk
  reach: 4,            // Reichweite beim Fällen
  pickupRadius: 1.8,
  sellRadius: 7,       // Abgabezone um die Zentrale
  walkSpeed: 6,
  sprintSpeed: 9.5,
  elfDps: 5,
  elfSpeed: 3.5,
  elfBaseCost: 150,
  elfCostFactor: 1.6,
  sawmillCost: 600,
  truckCost: 1200,
  truckCap: 20,
  truckSpeed: 8,
};

/** Werkzeuge: Schaden pro Schlag und Schläge pro Sekunde. */
export const TOOLS = [
  { name: "Nagelfeile", dmg: 1,  rate: 4,   cost: 0,    color: 0xff7ab8 },
  { name: "Handsäge",   dmg: 3,  rate: 3,   cost: 40,   color: 0xc9ced6 },
  { name: "Axt",        dmg: 10, rate: 1.5, cost: 220,  color: 0x8a5a2b },
  { name: "Kettensäge", dmg: 6,  rate: 10,  cost: 1000, color: 0xff8c1a },
];

/** Tragekapazität: wie viele Stämme man gleichzeitig schleppen kann. */
export const CARRY = [
  { name: "Bloße Hände",      cap: 3,  cost: 0 },
  { name: "Rodelschlitten",   cap: 10, cost: 80 },
  { name: "Großer Schlitten", cap: 30, cost: 450 },
];

export const elfCost = (owned) =>
  Math.round(CFG.elfBaseCost * CFG.elfCostFactor ** owned);
