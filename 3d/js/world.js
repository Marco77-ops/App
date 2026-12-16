/**
 * world.js — Die Spielwelt: Boden, Wald, Stämme, Zentrale, Sägewerk, Schnee.
 * Alle Modelle sind aus einfachen Grundformen gebaut (Low-Poly, kein Asset-Import).
 */
import * as THREE from "../vendor/three.min.js";
import { CFG } from "./config.js";

const mat = (color) => new THREE.MeshLambertMaterial({ color, flatShading: true });
const M = {
  snow: mat(0xf4f8fc), trunk: mat(0x6b4526), fir: mat(0x1f6b3a), firDark: mat(0x18552e),
  log: mat(0x9a6a3a), red: mat(0xb3202a), wood: mat(0x7a5230), dark: mat(0x2b2f36),
  gold: mat(0xf2c14e), steel: mat(0xb8c0cc), skin: mat(0xf1c9a5), elf: mat(0x2e9e4f),
};
const G = {
  trunk: new THREE.CylinderGeometry(0.22, 0.3, 1.6, 6),
  cone1: new THREE.ConeGeometry(1.5, 2.2, 7),
  cone2: new THREE.ConeGeometry(1.15, 1.9, 7),
  cone3: new THREE.ConeGeometry(0.75, 1.6, 7),
  cap: new THREE.ConeGeometry(0.4, 0.7, 7),
  log: new THREE.CylinderGeometry(0.2, 0.22, 1.5, 6),
};

function box(w, h, d, material, x = 0, y = 0, z = 0) {
  const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), material);
  m.position.set(x, y, z);
  return m;
}

function makeTreeMesh(scale) {
  const g = new THREE.Group();
  const part = (geo, material, y) => {
    const m = new THREE.Mesh(geo, material);
    m.position.y = y;
    g.add(m);
  };
  part(G.trunk, M.trunk, 0.8);
  part(G.cone1, M.firDark, 2.3);
  part(G.cone2, M.fir, 3.4);
  part(G.cone3, M.fir, 4.4);
  part(G.cap, M.snow, 5.0);
  g.scale.setScalar(scale);
  return g;
}

function makeHut() {
  const g = new THREE.Group();
  g.add(box(6, 3.4, 5, M.red, 0, 1.7, 0));
  const roof = new THREE.Mesh(new THREE.ConeGeometry(4.6, 2.4, 4), M.snow);
  roof.position.y = 4.6;
  roof.rotation.y = Math.PI / 4;
  roof.scale.set(1.05, 1, 0.9);
  g.add(roof);
  g.add(box(1.2, 2.1, 0.15, M.wood, 0, 1.05, 2.55));     // Tür
  g.add(box(2.6, 0.7, 0.15, M.gold, 0, 2.9, 2.56));      // Schild
  g.add(box(0.8, 1.6, 0.8, M.dark, 1.8, 5.0, -0.8));     // Schornstein
  const lamp = new THREE.PointLight(0xffc27a, 30, 18);
  lamp.position.set(0, 2.6, 3.6);
  g.add(lamp);
  return g;
}

function makeSawmill() {
  const g = new THREE.Group();
  g.add(box(5, 0.4, 4, M.wood, 0, 0.2, 0));
  g.add(box(5, 0.3, 4.4, M.snow, 0, 3.3, 0));
  for (const [x, z] of [[-2.3, -1.8], [2.3, -1.8], [-2.3, 1.8], [2.3, 1.8]]) {
    g.add(box(0.3, 3, 0.3, M.wood, x, 1.7, z));
  }
  g.add(box(3.2, 0.8, 1.2, M.dark, 0, 0.8, 0));
  const blade = new THREE.Mesh(new THREE.CylinderGeometry(0.9, 0.9, 0.06, 12), M.steel);
  blade.rotation.x = Math.PI / 2;
  blade.position.set(0, 1.5, 0);
  g.add(blade);
  const planks = box(1.6, 0.2, 1, M.gold, 0, 0.5, 2.8);
  g.add(planks);
  g.userData = { blade, planks };
  return g;
}

function makeSnow() {
  const n = 1400, pos = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) {
    pos[i * 3] = (Math.random() - 0.5) * 70;
    pos[i * 3 + 1] = Math.random() * 30;
    pos[i * 3 + 2] = (Math.random() - 0.5) * 70;
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute("position", new THREE.BufferAttribute(pos, 3));
  return new THREE.Points(geo, new THREE.PointsMaterial({ color: 0xffffff, size: 0.14 }));
}

/**
 * Baut die Welt in die Szene und liefert die Schnittstelle für Spiellogik.
 * @param {THREE.Scene} scene
 * @param {{onFelled: Function}} hooks
 */
export function createWorld(scene, hooks) {
  scene.background = new THREE.Color(0xbcd6ea);
  scene.fog = new THREE.Fog(0xbcd6ea, 35, 110);
  scene.add(new THREE.HemisphereLight(0xdfefff, 0x8fa3b5, 1.5));
  const sun = new THREE.DirectionalLight(0xfff1d6, 1.8);
  sun.position.set(30, 50, 20);
  scene.add(sun);

  const ground = new THREE.Mesh(new THREE.PlaneGeometry(500, 500), M.snow);
  ground.rotation.x = -Math.PI / 2;
  scene.add(ground);

  const ring = new THREE.Mesh(
    new THREE.RingGeometry(CFG.sellRadius - 0.25, CFG.sellRadius, 40),
    new THREE.MeshBasicMaterial({ color: 0xf2c14e, side: THREE.DoubleSide }));
  ring.rotation.x = -Math.PI / 2;
  ring.position.y = 0.03;
  scene.add(ring);

  scene.add(makeHut());
  const sawmill = makeSawmill();
  sawmill.position.set(11, 0, -3);
  sawmill.visible = false;
  scene.add(sawmill);

  const snow = makeSnow();
  scene.add(snow);

  /* Wald pflanzen: zufällig, aber mit Mindestabstand und freier Lichtung. */
  const trees = [];
  const half = CFG.worldSize / 2;
  for (let tries = 0; trees.length < CFG.treeCount && tries < 20000; tries++) {
    const x = (Math.random() * 2 - 1) * half, z = (Math.random() * 2 - 1) * half;
    if (Math.hypot(x, z) < CFG.clearing) continue;
    if (trees.some((t) => Math.hypot(t.x - x, t.z - z) < 3.2)) continue;
    const scale = 0.8 + Math.random() * 0.6;
    const mesh = makeTreeMesh(scale);
    mesh.position.set(x, 0, z);
    mesh.rotation.y = Math.random() * Math.PI;
    scene.add(mesh);
    trees.push({ x, z, scale, mesh, hp: CFG.treeHp, state: "standing", shake: 0, fallT: 0, dir: null, elf: null });
  }

  const logs = [];
  function addLog(x, z) {
    const mesh = new THREE.Mesh(G.log, M.log);
    mesh.position.set(x, 0.22, z);
    mesh.rotation.set(0, Math.random() * Math.PI, Math.PI / 2);
    scene.add(mesh);
    logs.push({ x, z, mesh });
  }
  function removeLog(log) {
    scene.remove(log.mesh);
    const i = logs.indexOf(log);
    if (i >= 0) logs.splice(i, 1);
  }

  /** Schaden an einem Baum. fromX/fromZ: wo der Angreifer steht (Baum fällt von ihm weg). */
  function damageTree(tree, dmg, fromX, fromZ) {
    if (tree.state !== "standing") return false;
    tree.hp -= dmg;
    tree.shake = 1;
    if (tree.hp > 0) return false;
    let dx = tree.x - fromX, dz = tree.z - fromZ;
    const len = Math.hypot(dx, dz) || 1;
    tree.dir = { x: dx / len, z: dz / len };
    tree.state = "falling";
    return true;
  }

  const axis = new THREE.Vector3();
  let time = 0, sawActive = false;

  function update(dt, playerPos) {
    time += dt;
    for (const t of trees) {
      if (t.state === "standing" && t.shake > 0) {
        t.shake = Math.max(0, t.shake - dt * 4);
        t.mesh.rotation.z = Math.sin(time * 45) * t.shake * 0.05;
      } else if (t.state === "falling") {
        t.fallT += dt / 1.2;
        const k = Math.min(1, t.fallT);
        axis.set(t.dir.z, 0, -t.dir.x);
        t.mesh.quaternion.setFromAxisAngle(axis, k * k * Math.PI / 2);
        if (k >= 1) {
          t.state = "gone";
          scene.remove(t.mesh);
          for (let i = 0; i < CFG.logsPerTree; i++) {
            const d = (1.2 + i * 1.5) * t.scale;
            addLog(t.x + t.dir.x * d, t.z + t.dir.z * d);
          }
          hooks.onFelled(t);
        }
      }
    }
    /* Schnee fällt und folgt dem Spieler, damit es überall schneit. */
    const p = snow.geometry.attributes.position;
    for (let i = 0; i < p.count; i++) {
      let y = p.getY(i) - dt * 2.2;
      if (y < 0) y += 30;
      p.setY(i, y);
    }
    p.needsUpdate = true;
    snow.position.set(playerPos.x, 0, playerPos.z);
    if (sawActive) sawmill.userData.blade.rotation.z += dt * 18;
  }

  return {
    trees, logs, addLog, removeLog, damageTree, update,
    standing: () => trees.filter((t) => t.state === "standing").length,
    showSawmill: () => { sawmill.visible = true; },
    setSawActive: (on) => { sawActive = on; },
    /** Hindernisse als Kreise, für die einfache Spieler-Kollision. */
    obstacles: () => {
      const o = [{ x: 0, z: 0, r: 4.3 }];
      if (sawmill.visible) o.push({ x: 11, z: -3, r: 3.4 });
      for (const t of trees) if (t.state === "standing") o.push({ x: t.x, z: t.z, r: 0.55 * t.scale });
      return o;
    },
    materials: M,
    box,
  };
}
