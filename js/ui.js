/**
 * ui.js — UI-Rendering
 * Single Responsibility: Rendert alle DOM-Elemente (Shop, Upgrades, Prestige,
 * Offline-Info, Erfolge) und aktualisiert Anzeigewerte. Kennt keinen
 * Spiel-Loop und keine Canvas-Logik.
 */
const $ = (id) => document.getElementById(id);

/** Rendert den kompletten Shop-Bereich (Werkzeuge, Automatisierung, Upgrades). */
function renderShop() {
  const GS = window.GameState;
  const GA = window.GameAudio;

  $("tools").textContent = "";
  $("automation").textContent = "";
  $("upgrades").textContent = "";

  // --- Werkzeuge (aktiv klicken) ---
  GS.TOOLS.forEach((t, i) => {
    const owned = i < GS.S.owned;
    const isNext = i === GS.S.owned;

    if (owned) {
      const b = document.createElement("button");
      b.textContent = t.name;
      b.className = GS.S.tool === i ? "on" : "";
      b.title = t.hint;
      b.onclick = () => {
        GS.S.tool = i;
        GA.playClick();
        renderShop();
      };
      $("tools").appendChild(b);
    } else if (isNext) {
      const b = document.createElement("button");
      b.textContent = `${t.name} kaufen`;
      b.innerHTML += ` <span class="price">${GS.TOOLS[i].baseCost.toLocaleString("de-DE")} €</span>`;
      b.dataset.cost = GS.TOOLS[i].baseCost;
      b.title = t.hint;
      b.onclick = () => {
        if (GS.S.money < GS.TOOLS[i].baseCost) {
          GA.playError();
          return false;
        }
        GS.S.money -= GS.TOOLS[i].baseCost;
        GS.S.owned++;
        GS.S.tool = i;
        GA.playBuy();
        GS.save();
        renderShop();
        window.GameAchievements.checkAndRender();
        return true;
      };
      $("tools").appendChild(b);
    }
  });

  // Werkzeug schärfen
  const sharpBtn = document.createElement("button");
  sharpBtn.textContent = `Werkzeug schärfen, Stufe ${GS.S.sharp + 1}`;
  sharpBtn.innerHTML += ` <span class="price">${GS.costs.sharp().toLocaleString("de-DE")} €</span>`;
  sharpBtn.dataset.cost = GS.costs.sharp();
  sharpBtn.onclick = () => {
    if (GS.S.money < GS.costs.sharp()) { GA.playError(); return false; }
    GS.S.money -= GS.costs.sharp();
    GS.S.sharp++;
    GA.playBuy();
    GS.save();
    renderShop();
    return true;
  };
  $("tools").appendChild(sharpBtn);
  // --- Automatisierung ---
  const elfBtn = document.createElement("button");
  elfBtn.textContent = `Elf einstellen (${GS.S.elves} im Dienst)`;
  elfBtn.innerHTML += ` <span class="price">${GS.costs.elf().toLocaleString("de-DE")} €</span>`;
  elfBtn.dataset.cost = GS.costs.elf();
  elfBtn.onclick = () => {
    if (GS.S.money < GS.costs.elf()) { GA.playError(); return false; }
    GS.S.money -= GS.costs.elf();
    GS.S.elves++;
    GA.playBuy();
    GS.save();
    renderShop();
    return true;
  };
  $("automation").appendChild(elfBtn);

  const levelBtn = document.createElement("button");
  levelBtn.textContent = `Elfen ausbilden, Stufe ${GS.S.level + 1}`;
  levelBtn.innerHTML += ` <span class="price">${GS.costs.level().toLocaleString("de-DE")} €</span>`;
  levelBtn.dataset.cost = GS.costs.level();
  levelBtn.onclick = () => {
    if (GS.S.money < GS.costs.level()) { GA.playError(); return false; }
    GS.S.money -= GS.costs.level();
    GS.S.level++;
    GA.playBuy();
    GS.save();
    renderShop();
    return true;
  };
  $("automation").appendChild(levelBtn);

  const rentierBtn = document.createElement("button");
  const rentierUnlocked = GS.S.owned > 2;
  rentierBtn.disabled = !rentierUnlocked || GS.S.money < GS.costs.rentier();
  rentierBtn.textContent = rentierUnlocked
    ? `Rentier (${GS.S.rentiers})`
    : "Rentier (erst Axt kaufen)";
  rentierBtn.innerHTML += ` <span class="price">${GS.costs.rentier().toLocaleString("de-DE")} €</span>`;
  rentierBtn.dataset.cost = GS.costs.rentier();
  rentierBtn.onclick = () => {
    if (!rentierUnlocked) { GA.playError(); return false; }
    if (GS.S.money < GS.costs.rentier()) { GA.playError(); return false; }
    GS.S.money -= GS.costs.rentier();
    GS.S.rentiers++;
    GA.playBuy();
    GS.save();
    renderShop();
    window.GameAchievements.checkAndRender();
    return true;
  };
  $("automation").appendChild(rentierBtn);

  const sledBtn = document.createElement("button");
  sledBtn.textContent = `Schlitten (${GS.S.sleds})`;
  sledBtn.innerHTML += ` <span class="price">${GS.costs.sled().toLocaleString("de-DE")} €</span>`;
  sledBtn.dataset.cost = GS.costs.sled();
  sledBtn.onclick = () => {
    if (GS.S.money < GS.costs.sled()) { GA.playError(); return false; }
    GS.S.money -= GS.costs.sled();
    GS.S.sleds++;
    GA.playBuy();
    GS.save();
    renderShop();
    return true;
  };
  $("automation").appendChild(sledBtn);

  // --- Upgrades (Sterne-Info) ---
  const starUpgrade = document.createElement("div");
  starUpgrade.className = "chip ok";
  starUpgrade.textContent = `Weihnachtsstern Multiplikator: ${(1 + GS.S.stars * 0.25).toFixed(2)}x`;
  $("upgrades").appendChild(starUpgrade);

  const hint = document.createElement("div");
  hint.className = "hint";
  hint.textContent = "Sterne erhältst du durch Erfolge und Prestige. Jeder Stern gibt +25% Produktion.";
  $("upgrades").appendChild(hint);

  // Buttons aktivieren/deaktivieren je nach Geld
  document.querySelectorAll("[data-cost]").forEach((b) => {
    b.disabled = GS.S.money < +b.dataset.cost;
  });
}

/** Aktualisiert Geld- und CPS-Anzeige. */
function updateMoneyDisplay() {
  const GS = window.GameState;
  const fmt = (n) => Math.floor(n).toLocaleString("de-DE");
  $("money").textContent = fmt(GS.S.money) + " €";
  $("cps").textContent = GS.elfRate().toLocaleString("de-DE", {
    maximumFractionDigits: 2,
  }) + " Bäume / Sek.";
}

/** Zeigt Offline-Progress an, falls vorhanden. */
function renderOffline() {
  const GS = window.GameState;
  const prog = GS.offlineProgress();
  const offlineBox = $("offline");
  const offlineText = $("offlineText");

  if (prog.seconds > 5 && prog.trees > 0) {
    offlineBox.style.display = "block";
    offlineText.textContent =
      `Du warst ${Math.floor(prog.seconds / 60)} Min. weg. ` +
      `Automatisch verkauft: ${prog.trees} Bäume (+${fmt(prog.money)} €).`;
    GS.S.money += prog.money;
    GS.S.sold += prog.trees;
    GS.save();
  } else {
    offlineBox.style.display = "none";
  }
}

/** Rendert Prestige-Button und Multiplikator-Anzeige. */
function renderPrestige() {
  const GS = window.GameState;
  const GA = window.GameAudio;
  const cost = GS.prestigeCost();

  const btn = $("prestigeBtn");
  btn.textContent = `Stern kaufen (${cost.toLocaleString("de-DE")} €)`;
  btn.disabled = GS.S.money < cost;
  btn.onclick = () => {
    if (GS.S.money < cost) { GA.playError(); return; }
    GS.S.money -= cost;
    GS.S.stars++;
    // Werkstatt zurücksetzen, Sterne bleiben
    GS.S.money = 0;
    GS.S.sold = 0;
    GS.S.tool = 0;
    GS.S.owned = 1;
    GS.S.sharp = 0;
    GS.S.elves = 0;
    GS.S.level = 0;
    GS.S.rentiers = 0;
    GS.S.sleds = 0;
    GS.save();
    GA.playPrestige();
    renderShop();
    renderPrestige();
    window.GameAchievements.checkAndRender();
    floatText("⭐ Neuer Weihnachtsstern!", window.innerWidth / 2, 140, "#f2c14e");
  };

  $("stars").textContent = GS.S.stars;
  $("starMult").textContent = (1 + GS.S.stars * 0.25).toFixed(2) + "x";
}

/** Initialisiert alle UI-Event-Listener (Speichern, Laden, Zurücksetzen, Sound). */
function initUI() {
  const GS = window.GameState;
  const GA = window.GameAudio;

  $("btnSave").onclick = () => {
    GS.save();
    floatText("Spiel gespeichert", 20, 30, "#a8d5a0");
  };

  $("btnLoad").onclick = () => {
    try {
      const stored = localStorage.getItem(GS.SAVE_KEY);
      if (!stored) return;
      Object.assign(GS.S, JSON.parse(stored));
      renderShop();
      renderPrestige();
      window.GameAchievements.checkAndRender();
      floatText("Spiel geladen", 20, 30, "#a8d5a0");
    } catch (e) {
      console.warn("Laden fehlgeschlagen:", e);
    }
  };

  $("reset").onclick = () => {
    const b = $("reset");
    if (b.textContent === "Wirklich alles löschen?") {
      GS.reset();
      localStorage.removeItem("tannen_achievements");
      b.textContent = "Komplett zurücksetzen";
      renderShop();
      renderPrestige();
      window.GameAchievements.checkAndRender();
    } else {
      b.textContent = "Wirklich alles löschen?";
      setTimeout(() => {
        b.textContent = "Komplett zurücksetzen";
      }, 2000);
    }
  };

  // Sound-Toggle
  const toggle = $("soundToggle");
  toggle.classList.add("on");
  toggle.onclick = () => {
    toggle.classList.toggle("on");
    if (toggle.classList.contains("on")) GA.playClick();
  };
}

/** fmt-Hilfsfunktion für UI-Modul. */
function fmt(n) {
  return Math.floor(n).toLocaleString("de-DE");
}

window.GameUI = {
  renderShop,
  updateMoneyDisplay,
  renderOffline,
  renderPrestige,
  initUI,
  fmt,
};