/**
 * canvas.js — Canvas-Rendering und Input
 * Single Responsibility: Zeichnet die Spielwelt, verarbeitet Input,
 * verwaltet floatText-Animationen. Keine DOM-Shop-Logik, kein Speichern.
 */
const c = document.getElementById("view");
const g = c.getContext("2d");

let W, H;
let hp = 100;
let fall = 0;
let down = false;
let mx = 0, my = 0;
let last = 0;
let dir = 0;
let stroke = 0;
let wind = 0;
let msg = "";
let msgT = 0;
let chips = [];
let shake = 0;

const floatTexts = [];
let goldenPulse = 0;

function resize() {
  W = c.width = c.clientWidth;
  H = c.height = c.clientHeight;
}

function floatText(txt, x, y, color) {
  floatTexts.push({ txt, x, y, life: 60, color });
}

function drawFloats() {
  for (let i = floatTexts.length - 1; i >= 0; i--) {
    const f = floatTexts[i];
    f.life--;
    if (f.life <= 0) { floatTexts.splice(i, 1); continue; }
    g.globalAlpha = f.life / 60;
    g.fillStyle = f.color;
    g.font = "bold 16px Trebuchet MS";
    g.fillText(f.txt, f.x, f.y);
    f.y -= 0.6;
  }
  g.globalAlpha = 1;
}

function poly(col, ...p) {
  g.fillStyle = col;
  g.beginPath();
  p.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y)));
  g.fill();
}

function box(col, x, y, w, h) {
  g.fillStyle = col;
  g.fillRect(x, y, w, h);
}

function tree(x, y, s, col) {
  box("#5b3a24", x - s * 0.07, y - s * 0.25, s * 0.14, s * 0.25);
  for (let i = 0; i < 3; i++) {
    const b = y - s * (0.2 + i * 0.22);
    const w = s * (0.38 - i * 0.08);
    poly(col, [x - w, b], [x, b - s * 0.38], [x + w, b]);
  }
}

function drawTool() {
  const GS = window.GameState;
  const x = down ? mx : W / 2 + 90;
  const y = down ? Math.max(my, H * 0.55) : H * 0.78;
  g.lineCap = "round";
  g.strokeStyle = "#b3262d";
  g.lineWidth = 70;
  g.beginPath();
  g.moveTo(W * 0.85, H + 40);
  g.lineTo(x + 90, y + 60);
  g.stroke();
  g.strokeStyle = "#fff";
  g.beginPath();
  g.moveTo(x + 105, y + 70);
  g.lineTo(x + 85, y + 57);
  g.stroke();
  if (GS.S.tool === 0) {
    box("#d8a7b1", x - 70, y - 5, 110, 11);
    box("#555", x + 40, y - 8, 40, 17);
  }
  if (GS.S.tool === 1) {
    poly("#c8d0d4", [x - 190, y - 8], [x + 40, y - 22], [x + 40, y + 18], [x - 190, y + 8]);
    for (let i = -190; i < 30; i += 14) poly("#c8d0d4", [x + i, y + 7], [x + i + 7, y + 25], [x + i + 14, y + 9]);
    box("#8a5a32", x + 40, y - 30, 45, 60);
  }
  if (GS.S.tool === 2) {
    box("#8a5a32", x - 70, y - 8, 170, 16);
    poly("#c8d0d4", [x - 110, y - 50], [x - 60, y - 20], [x - 60, y + 20], [x - 110, y + 50]);
  }
  if (GS.S.tool === 3) {
    box("#555", x - 180, y - 16, 200, 32);
    box("#e8731c", x + 10, y - 40, 100, 75);
  }
  if (GS.S.tool === 4) {
    poly("#b3262d", [x - 40, y + 10], [x, y - 30], [x + 40, y + 10]);
    box("#f2c14e", x - 12, y - 10, 24, 14);
  }
  if (GS.S.tool === 5) {
    box("#e8731c", x - 90, y - 20, 180, 40);
    poly("#fff", [x - 70, y + 10], [x, y - 30], [x + 70, y + 10]);
  }
  g.fillStyle = "#2f6b45";
  g.beginPath();
  g.arc(x + 75, y + 28, 34, 0, 7);
  g.fill();
}

function hit(d) {
  if (fall) return;
  const GS = window.GameState;
  hp -= d * (1 + 0.25 * GS.S.sharp) * (1 + GS.S.stars * 0.1);
  shake = 6;
  for (let i = 0; i < 4; i++) {
    chips.push({ x: W / 2, y: H * 0.72, vx: Math.random() * 8 - 4, vy: -Math.random() * 6, l: 30 });
  }
  if (hp <= 0) {
    fall = 1;
    window.GameAudio.playTreeFall();
    floatText("Baum fällt!", W / 2, H * 0.6, "#f2c14e");
  }
}

c.onpointerdown = (e) => {
  // Goldene Tanne geklickt?
  const GS = window.GameState;
  if (GS.S.golden) {
    const rect = c.getBoundingClientRect();
    const cx = e.clientX - rect.left;
    const cy = e.clientY - rect.top;
    if (GS.clickGolden(cx, cy)) {
      window.GameAudio.playClick();
      down = true;
      c.setPointerCapture(e.pointerId);
      mx = e.offsetX;
      my = e.offsetY;
      last = e.timeStamp;
      dir = 0;
      stroke = 0;
      wind = 0;
      return;
    }
  }
  down = true;
  c.setPointerCapture(e.pointerId);
  mx = e.offsetX;
  my = e.offsetY;
  last = e.timeStamp;
  dir = 0;
  stroke = 0;
  wind = 0;
  window.GameAudio.playClick();
  GS.registerClick();
};
c.onpointerup = c.onpointercancel = () => { down = false; };

c.onpointermove = (e) => {
  const dx = e.offsetX - mx;
  const dt = Math.max(8, e.timeStamp - last);
  mx = e.offsetX;
  my = e.offsetY;
  last = e.timeStamp;
  if (!down || !dx) return;
  const GS = window.GameState;
  const atTrunk = Math.abs(mx - W / 2) < 260 && my > H * 0.45;
  const d = Math.sign(dx);
  const v = Math.abs(dx) / dt;
  if (!atTrunk) { dir = 0; stroke = 0; wind = 0; return; }
  if (GS.S.tool < 2) {
    if (dir && d !== dir) {
      if (GS.S.tool === 0 && stroke > 20) hit(Math.min(stroke, 80) / 80 * 2);
      if (GS.S.tool === 1) {
        if (stroke >= 120) hit(Math.min(stroke, 350) / 350 * 10);
        else { msg = "Längere Züge!"; msgT = 90; }
      }
      stroke = 0;
    }
    dir = d;
    stroke += Math.abs(dx);
  } else if (GS.S.tool === 2) {
    if (dx > 0) wind = Math.min(250, wind + dx);
    else if (v > 1.2 && wind >= 100) {
      stroke += -dx;
      if (stroke > 120) { hit(34); wind = 0; stroke = 0; }
    }
  } else if (GS.S.tool === 3) {
    if (v < 0.8) hit(Math.max(4, Math.abs(dx) * 0.25));
    else { msg = "Zu hastig, die Säge verkantet!"; msgT = 90; }
  } else if (GS.S.tool === 4) {
    hit(4);
  } else if (GS.S.tool === 5) {
    hit(12);
  }
};

function draw() {
  const GS = window.GameState;
  resize();
  box("#0b151c", 0, 0, W, H * 0.45);
  box("#142833", 0, H * 0.45, W, H * 0.55);
  for (let r = 0; r < 6; r++) {
    const y = H * (0.5 + r * r * 0.009);
    const s = 35 + r * 22;
    for (let x = (r % 2) * s * 0.3; x < W + s; x += s * 0.65) {
      if (r < 3 || Math.abs(x - W / 2) > W * 0.22) {
        tree(x, y, s, r % 2 ? "#1f5238" : "#2a6647");
      }
    }
  }
  const sx = shake ? Math.random() * shake - shake / 2 : 0;
  if (shake) shake--;
  g.save();
  g.translate(W / 2 + sx, H * 0.82);
  if (fall) {
    g.rotate(-fall * fall * 1.5);
    fall += 0.025;
    if (fall > 1) {
      fall = 0;
      hp = 100;
      GS.sell(1);
      window.GameAchievements.checkAndRender();
    }
  }
  // Baum-Evolution: visueller Fortschritt je nach verkauftem Gesamtvolumen
  const stage = GS.treeStage();
  const treeCols = ["#1c5c3b", "#2e7d46", "#4a9e5e", "#c9a227", "#8e44ad"];
  const treeGlow = stage >= 3 ? "#f2c14e" : stage === 2 ? "#ffd700" : "none";
  g.fillStyle = treeCols[stage];
  if (treeGlow !== "none") {
    g.shadowColor = treeGlow;
    g.shadowBlur = stage === 4 ? 20 : 10;
  }
  tree(0, 0, H * 0.75, treeCols[stage]);
  g.shadowBlur = 0;

  // Goldene Tanne (Zufallsereignis — Cookie-Clicker-Prinzip)
  if (GS.S.golden) {
    const gco = GS.S.golden;
    const BAL = window.GameState.BALANCING;
    goldenPulse = (goldenPulse + 0.1) % (Math.PI * 2);
    const pulse = 1 + Math.sin(goldenPulse) * 0.15;
    const size = 40 * pulse;
    g.fillStyle = gco.type === "money" ? "#f2c14e" : "#00ffff";
    g.beginPath();
    g.arc(gco.x, gco.y, size, 0, Math.PI * 2);
    g.fill();
    g.strokeStyle = "#fff";
    g.lineWidth = 3;
    g.stroke();
    g.fillStyle = "#000";
    g.font = "bold 14px Trebuchet MS";
    g.textAlign = "center";
    g.fillText(gco.type === "money" ? "🎁" : "⚡", gco.x, gco.y + 5);
    g.textAlign = "start";
    g.globalAlpha = gco.life / BALANCING.goldenDuration;
    g.fillStyle = "#fff";
    g.fillText(gco.type === "money" ? "Geld-Bonus!" : "2× Produktion", gco.x, gco.y - size - 10);
    g.globalAlpha = 1;
  }
  box("#f2c9a0", -H * 0.052, -H * 0.09, H * 0.105 * (1 - Math.max(0, hp) / 100), 9);
  g.restore();
  for (let i = 0; i < Math.min(GS.S.elves, 12); i++) {
    const x = 20 + i * 40;
    const y = H - 30 + Math.sin(Date.now() / 120 + i) * 5;
    poly("#2f8f4e", [x - 14, y + 32], [x, y - 10], [x + 14, y + 32]);
    box("#f2c9a0", x - 8, y - 20, 16, 14);
    poly("#b3262d", [x - 10, y - 18], [x + 10, y - 40], [x + 10, y - 18]);
  }
  for (let i = 0; i < GS.S.rentiers; i++) {
    const x = 20 + i * 40;
    const y = H - 60;
    poly("#6b4a3a", [x - 12, y + 10], [x - 4, y - 8], [x + 12, y + 10]);
    box("#f2c14e", x - 4, y - 6, 8, 6);
    poly("#b3262d", [x - 8, y - 14], [x + 4, y - 24], [x + 8, y - 14]);
  }
  for (let i = chips.length - 1; i >= 0; i--) {
    const p = chips[i];
    p.l--;
    if (p.l <= 0) { chips.splice(i, 1); continue; }
    p.x += p.vx;
    p.y += p.vy;
    p.vy += 0.4;
    box("#d9a066", p.x, p.y, 5, 4);
  }
  drawTool();
  drawFloats();
  box("#0008", 16, 16, Math.min(520, W - 32), 74);
  g.fillStyle = "#fff";
  g.font = "15px Trebuchet MS";
  g.fillText(GS.TOOLS[Math.min(GS.S.tool, GS.TOOLS.length - 1)].hint, 28, 42, Math.min(496, W - 56));
  box("#223a33", 28, 58, 220, 14);
  box("#f2c14e", 28, 58, 2.2 * Math.max(0, hp), 14);
  if (msgT) {
    msgT--;
    g.fillStyle = "#fff";
    g.fillText(msg, 244, 71);
  }
}

window.GameCanvas = { draw, resize, floatText, hit };
window.floatText = floatText;
