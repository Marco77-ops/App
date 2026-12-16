/**
 * main.js — Einstieg: Spielzustand, Ego-Steuerung, Fällen, Einsammeln, Verkaufen, Laden.
 * Verdrahtet world.js (Welt), actors.js (Automatisierung) und ui.js (Anzeige).
 */
import * as THREE from "../vendor/three.min.js";
import { CFG, TOOLS, CARRY, elfCost } from "./config.js";
import { createWorld } from "./world.js";
import { createActors } from "./actors.js";
import { createUI } from "./ui.js";

const canvas = document.getElementById("view");
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(72, 1, 0.1, 300);
camera.rotation.order = "YXZ";
camera.position.set(0, 1.7, 11);
scene.add(camera);

const ui = createUI();
const state = {
  money: 0, tool: 0, carryLvl: 0, carrying: 0,
  elves: 0, sawmill: false, truck: false, sawQueue: 0, felled: 0,
};

/* ---------- Ton: winzige Piepser, damit Schläge und Verkäufe Rückmeldung geben ---------- */
let audio = null;
function beep(freq, dur, type = "square", vol = 0.04) {
  try {
    audio ??= new AudioContext();
    const o = audio.createOscillator(), g = audio.createGain();
    o.type = type;
    o.frequency.value = freq;
    g.gain.setValueAtTime(vol, audio.currentTime);
    g.gain.exponentialRampToValueAtTime(0.0001, audio.currentTime + dur);
    o.connect(g).connect(audio.destination);
    o.start();
    o.stop(audio.currentTime + dur);
  } catch (e) { /* ohne Ton geht es auch */ }
}

/* ---------- Welt und Automatisierung ---------- */
const world = createWorld(scene, {
  onFelled() {
    state.felled++;
    beep(90, 0.25, "sawtooth", 0.06);
    if (world.standing() === 0) ui.show("win", true);
  },
});
const TOTAL_TREES = world.trees.length;

/** Stämme an der Zentrale abgeben: mit Sägewerk in die Schlange, sonst direkt als Langholz verkaufen. */
function deliver(count) {
  if (count <= 0) return;
  if (state.sawmill) {
    state.sawQueue += count;
  } else {
    state.money += count * CFG.logPrice;
    ui.toast(`+${ui.euro(count * CFG.logPrice)}`);
    beep(880, 0.12, "triangle");
  }
}
const actors = createActors(scene, world, deliver);

/* ---------- Werkzeug in der Hand ---------- */
const hand = new THREE.Group();
const handle = world.box(0.06, 0.06, 0.6, world.materials.wood, 0, 0, 0);
const head = world.box(0.1, 0.22, 0.28, new THREE.MeshLambertMaterial({ color: TOOLS[0].color }), 0, 0.06, -0.3);
hand.add(handle, head);
hand.position.set(0.42, -0.38, -0.85);
hand.rotation.y = 0.25;
hand.scale.setScalar(0.6);
camera.add(hand);
let swing = 0;

/* ---------- Eingabe ---------- */
const keys = new Set();
let yaw = 0, pitch = 0, mouseDown = false, shopOpen = false, hitTimer = 0;
const locked = () => document.pointerLockElement === canvas;

addEventListener("keydown", (e) => {
  keys.add(e.code);
  if (e.code === "KeyE") toggleShop();
  if (e.code === "Escape" && shopOpen) toggleShop();
});
addEventListener("keyup", (e) => keys.delete(e.code));
addEventListener("blur", () => { keys.clear(); mouseDown = false; });
addEventListener("mousedown", (e) => { if (e.button === 0) mouseDown = true; });
addEventListener("mouseup", (e) => { if (e.button === 0) mouseDown = false; });
addEventListener("mousemove", (e) => {
  if (!locked()) return;
  yaw -= e.movementX * 0.0022;
  pitch = Math.max(-1.4, Math.min(1.4, pitch - e.movementY * 0.0022));
});
canvas.addEventListener("click", () => { if (!locked() && !shopOpen) canvas.requestPointerLock(); });
ui.onStart(() => canvas.requestPointerLock());
document.addEventListener("pointerlockchange", () => {
  ui.show("start", !locked() && !shopOpen);
  if (!locked()) mouseDown = false;
});

/* ---------- Laden ---------- */
const nearHut = () => Math.hypot(camera.position.x, camera.position.z) < CFG.sellRadius;

function shopItems() {
  const items = [];
  const buy = (cost, apply) => () => {
    if (state.money < cost) return;
    state.money -= cost;
    apply();
    beep(660, 0.1, "triangle");
    ui.shop(shopItems(), state.money);
  };
  const nt = TOOLS[state.tool + 1];
  if (nt) items.push({
    label: `Werkzeug: ${nt.name}`,
    desc: `${nt.dmg} Schaden, ${nt.rate} Schläge pro Sekunde`,
    cost: nt.cost,
    buy: buy(nt.cost, () => { state.tool++; head.material.color.setHex(nt.color); }),
  });
  const nc = CARRY[state.carryLvl + 1];
  if (nc) items.push({
    label: `Transport: ${nc.name}`,
    desc: `Trage ${nc.cap} Stämme auf einmal`,
    cost: nc.cost,
    buy: buy(nc.cost, () => { state.carryLvl++; }),
  });
  const ec = elfCost(state.elves);
  items.push({
    label: `Elf einstellen (${state.elves} im Dienst)`,
    desc: "Fällt selbstständig Bäume. Die Stämme bleiben liegen.",
    cost: ec,
    buy: buy(ec, () => { state.elves++; actors.addElf(); }),
  });
  if (!state.sawmill) items.push({
    label: "Sägewerk bauen",
    desc: `Macht aus Langholz Bretter: ${CFG.plankPrice} € statt ${CFG.logPrice} € pro Stamm`,
    cost: CFG.sawmillCost,
    buy: buy(CFG.sawmillCost, () => { state.sawmill = true; world.showSawmill(); }),
  });
  if (!state.truck) items.push({
    label: "Holz-LKW kaufen",
    desc: `Sammelt liegende Stämme ein und fährt sie zur Zentrale (${CFG.truckCap} pro Fuhre)`,
    cost: CFG.truckCost,
    buy: buy(CFG.truckCost, () => { state.truck = true; actors.addTruck(); }),
  });
  return items;
}

function toggleShop() {
  if (!shopOpen && !nearHut()) return;
  shopOpen = !shopOpen;
  ui.show("shop", shopOpen);
  if (shopOpen) {
    ui.shop(shopItems(), state.money);
    document.exitPointerLock();
    ui.show("start", false);
  } else {
    canvas.requestPointerLock()?.catch?.(() => ui.show("start", true));
  }
}

/* ---------- Spieler ---------- */
function movePlayer(dt) {
  const f = (keys.has("KeyW") ? 1 : 0) - (keys.has("KeyS") ? 1 : 0);
  const s = (keys.has("KeyD") ? 1 : 0) - (keys.has("KeyA") ? 1 : 0);
  if (f || s) {
    const speed = keys.has("ShiftLeft") ? CFG.sprintSpeed : CFG.walkSpeed;
    const len = Math.hypot(f, s);
    const sin = Math.sin(yaw), cos = Math.cos(yaw);
    camera.position.x += ((-sin * f + cos * s) / len) * speed * dt;
    camera.position.z += ((-cos * f - sin * s) / len) * speed * dt;
  }
  const p = camera.position, lim = CFG.worldSize / 2 + 8;
  for (const o of world.obstacles()) {
    const dx = p.x - o.x, dz = p.z - o.z, d = Math.hypot(dx, dz), min = o.r + 0.4;
    if (d < min && d > 0.0001) { p.x = o.x + (dx / d) * min; p.z = o.z + (dz / d) * min; }
  }
  p.x = Math.max(-lim, Math.min(lim, p.x));
  p.z = Math.max(-lim, Math.min(lim, p.z));
}

/** Der Baum, auf den man gerade schaut (nah genug und ungefähr in Blickrichtung). */
function aimedTree() {
  const p = camera.position, fx = -Math.sin(yaw), fz = -Math.cos(yaw);
  let best = null, bd = CFG.reach;
  for (const t of world.trees) {
    if (t.state !== "standing") continue;
    const dx = t.x - p.x, dz = t.z - p.z, d = Math.hypot(dx, dz);
    if (d >= bd) continue;
    if ((dx * fx + dz * fz) / (d || 1) < 0.86) continue;
    best = t; bd = d;
  }
  return best;
}

function chop(dt, tree) {
  hitTimer -= dt;
  if (!mouseDown || !tree || hitTimer > 0) return;
  const tool = TOOLS[state.tool];
  hitTimer = 1 / tool.rate;
  swing = 1;
  world.damageTree(tree, tool.dmg, camera.position.x, camera.position.z);
  beep(180 + Math.random() * 60, 0.05);
}

function pickupAndSell() {
  const cap = CARRY[state.carryLvl].cap, p = camera.position;
  if (state.carrying < cap) {
    for (const log of [...world.logs]) {
      if (state.carrying >= cap) break;
      if (Math.hypot(log.x - p.x, log.z - p.z) < CFG.pickupRadius) {
        world.removeLog(log);
        state.carrying++;
        beep(520, 0.04, "sine");
      }
    }
  }
  if (state.carrying > 0 && nearHut()) {
    deliver(state.carrying);
    state.carrying = 0;
  }
}

function runSawmill(dt) {
  const active = state.sawmill && state.sawQueue > 0;
  world.setSawActive(active);
  if (!active) return;
  const done = Math.min(state.sawQueue, CFG.sawRate * dt);
  state.sawQueue -= done;
  state.money += done * CFG.plankPrice;
}

function hintText(tree) {
  if (shopOpen) return "";
  if (nearHut()) return "E: Laden öffnen";
  if (state.carrying >= CARRY[state.carryLvl].cap) return "Voll beladen! Bring die Stämme zum gelben Ring an der Zentrale.";
  if (tree) return "Linke Maustaste halten zum Fällen";
  return "";
}

/* ---------- Hauptschleife ---------- */
function resize() {
  const w = innerWidth, h = innerHeight;
  renderer.setSize(w, h, false);
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
}
addEventListener("resize", resize);
resize();

function step(dt) {
  const playing = locked() && !shopOpen;
  if (playing) movePlayer(dt);
  camera.rotation.set(pitch, yaw, 0);
  const tree = playing ? aimedTree() : null;
  if (playing) chop(dt, tree);
  pickupAndSell();
  runSawmill(dt);
  actors.update(dt);
  world.update(dt, camera.position);

  swing = Math.max(0, swing - dt * 6);
  hand.rotation.x = -swing * 0.9;
  hand.position.z = -0.85 - swing * 0.12;

  ui.target(tree, CFG.treeHp);
  ui.hint(hintText(tree));
  ui.hud({
    money: state.money, carrying: state.carrying,
    cap: CARRY[state.carryLvl].cap, carryName: CARRY[state.carryLvl].name,
    toolName: TOOLS[state.tool].name, standing: world.standing(), total: TOTAL_TREES,
    sawmill: state.sawmill, sawQueue: state.sawQueue,
  });
}

let last = performance.now();
function frame(now) {
  step(Math.min(0.05, (now - last) / 1000));
  last = now;
  renderer.render(scene, camera);
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);

/* Zum Ausprobieren in der Browser-Konsole, z. B. game.state.money = 5000 */
window.game = { state, world, actors, camera, step, deliver };
