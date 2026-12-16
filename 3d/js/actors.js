/**
 * actors.js — Automatisierung: Elfen fällen Bäume, der Holz-LKW sammelt Stämme ein.
 * Beide arbeiten sichtbar in der Welt, nichts passiert nur als Zahl im Hintergrund.
 */
import * as THREE from "../vendor/three.min.js";
import { CFG } from "./config.js";

const HOME = { x: -9, z: 5 };   // Parkplatz und Pausenplatz neben der Zentrale

function makeElf(M) {
  const g = new THREE.Group();
  const body = new THREE.Mesh(new THREE.ConeGeometry(0.38, 0.95, 6), M.elf);
  body.position.y = 0.48;
  const head = new THREE.Mesh(new THREE.SphereGeometry(0.2, 6, 5), M.skin);
  head.position.y = 1.08;
  const hat = new THREE.Mesh(new THREE.ConeGeometry(0.2, 0.4, 6), M.red);
  hat.position.y = 1.42;
  g.add(body, head, hat);
  return g;
}

function makeTruck(M, box) {
  const g = new THREE.Group();
  g.add(box(1.7, 1.4, 1.5, M.red, 0, 1.2, 1.6));        // Fahrerhaus (vorne = +Z)
  g.add(box(1.7, 0.3, 3.4, M.dark, 0, 0.65, -0.8));     // Ladefläche
  for (const [x, z] of [[-0.9, 1.6], [0.9, 1.6], [-0.9, -1.6], [0.9, -1.6]]) {
    const w = new THREE.Mesh(new THREE.CylinderGeometry(0.45, 0.45, 0.3, 8), M.dark);
    w.rotation.z = Math.PI / 2;
    w.position.set(x, 0.45, z);
    g.add(w);
  }
  const load = box(1.4, 1, 3, M.log, 0, 0.8, -0.8);     // wächst mit der Ladung
  g.add(load);
  g.userData.load = load;
  return g;
}

/** Bewegt ein Objekt auf ein Ziel zu. Gibt true zurück, wenn es angekommen ist. */
function moveTo(obj, tx, tz, speed, dt, stopDist) {
  const dx = tx - obj.position.x, dz = tz - obj.position.z;
  const d = Math.hypot(dx, dz);
  if (d <= stopDist + 0.01) return true;   // kleine Toleranz gegen Rundungsfehler
  const step = Math.min(d - stopDist, speed * dt);
  obj.position.x += (dx / d) * step;
  obj.position.z += (dz / d) * step;
  obj.rotation.y = Math.atan2(dx, dz);
  return false;
}

const nearest = (list, x, z, ok) => {
  let best = null, bd = Infinity;
  for (const it of list) {
    if (!ok(it)) continue;
    const d = (it.x - x) ** 2 + (it.z - z) ** 2;
    if (d < bd) { bd = d; best = it; }
  }
  return best;
};

/**
 * @param {THREE.Scene} scene
 * @param {object} world  Schnittstelle aus world.js
 * @param {(count:number)=>void} deliver  liefert Stämme an der Zentrale ab
 */
export function createActors(scene, world, deliver) {
  const elves = [];
  let truck = null;
  let time = 0;

  function addElf() {
    const mesh = makeElf(world.materials);
    mesh.position.set(HOME.x + Math.random() * 3, 0, HOME.z + Math.random() * 3);
    scene.add(mesh);
    elves.push({ mesh, tree: null });
  }

  function addTruck() {
    const mesh = makeTruck(world.materials, world.box);
    mesh.position.set(HOME.x, 0, HOME.z);
    scene.add(mesh);
    truck = { mesh, load: 0, target: null };
  }

  function updateElf(e, dt) {
    if (e.tree && e.tree.state !== "standing") { e.tree.elf = null; e.tree = null; }
    if (!e.tree) {
      e.tree = nearest(world.trees, e.mesh.position.x, e.mesh.position.z,
        (t) => t.state === "standing" && !t.elf);
      if (e.tree) e.tree.elf = e;
    }
    if (!e.tree) { moveTo(e.mesh, HOME.x, HOME.z, CFG.elfSpeed, dt, 2); return; }
    if (moveTo(e.mesh, e.tree.x, e.tree.z, CFG.elfSpeed, dt, 1.1)) {
      e.mesh.position.y = Math.abs(Math.sin(time * 9)) * 0.15;   // Hack-Hüpfer
      world.damageTree(e.tree, CFG.elfDps * dt, e.mesh.position.x, e.mesh.position.z);
    } else {
      e.mesh.position.y = 0;
    }
  }

  function updateTruck(dt) {
    const t = truck, p = t.mesh.position;
    const full = t.load >= CFG.truckCap;
    if (t.target && !world.logs.includes(t.target)) t.target = null;
    if (!full && !t.target) t.target = nearest(world.logs, p.x, p.z, () => true);
    if (!full && t.target) {
      if (moveTo(t.mesh, t.target.x, t.target.z, CFG.truckSpeed, dt, 1.6)) {
        world.removeLog(t.target);
        t.target = null;
        t.load++;
      }
    } else if (moveTo(t.mesh, HOME.x, HOME.z, CFG.truckSpeed, dt, 0.5) && t.load > 0) {
      deliver(t.load);
      t.load = 0;
    }
    const k = t.load / CFG.truckCap;
    t.mesh.userData.load.visible = t.load > 0;
    t.mesh.userData.load.scale.y = Math.max(0.1, k);
    t.mesh.userData.load.position.y = 0.8 + 0.5 * k;
  }

  return {
    addElf, addTruck,
    update(dt) {
      time += dt;
      for (const e of elves) updateElf(e, dt);
      if (truck) updateTruck(dt);
    },
  };
}
