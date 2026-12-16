/**
 * audio.js — Sound-System
 * Single Responsibility: Verwaltet den AudioContext und spielt kurze Töne ab.
 * Respektiert die Stummschaltung des Nutzers.
 */
let audioCtx = null;

function getAudio() {
  if (!audioCtx && (window.AudioContext || window.webkitAudioContext)) {
    const Ctx = window.AudioContext || window.webkitAudioContext;
    audioCtx = new Ctx();
  }
  return audioCtx;
}

function isSoundOn() {
  const el = document.getElementById("soundToggle");
  return el ? el.classList.contains("on") : true;
}

function playTone(freq, type = "square", dur = 0.08, vol = 0.06) {
  if (!isSoundOn()) return;
  const ctx = getAudio();
  if (!ctx) return;
  const t = ctx.createOscillator();
  const g = ctx.createGain();
  t.type = type;
  t.frequency.value = freq;
  g.gain.setValueAtTime(vol, ctx.currentTime);
  g.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + dur);
  t.connect(g);
  g.connect(ctx.destination);
  t.start();
  t.stop(ctx.currentTime + dur);
}

function playClick() { playTone(440, "square", 0.05, 0.04); }
function playBuy() { playTone(660, "sine", 0.12, 0.05); }
function playTreeFall() { playTone(220, "sawtooth", 0.25, 0.06); }
function playPrestige() {
  [520, 650, 780, 1040].forEach((f, i) =>
    setTimeout(() => playTone(f, "sine", 0.2, 0.05), i * 120)
  );
}
function playAchieve() { playTone(880, "triangle", 0.15, 0.05); }
function playError() { playTone(110, "sawtooth", 0.1, 0.03); }

window.GameAudio = {
  playClick, playBuy, playTreeFall, playPrestige, playAchieve, playError,
  getAudio, isSoundOn,
};