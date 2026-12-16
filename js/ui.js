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

  // --- Upgrades (permanente Verbesserungen) ---
  const UPGRADES = [
    { kind: "upClick", name: "Scharfes Werkzeug", desc: "+50 % Klick-Wert pro Stufe", base: GS.costs.upClick(), level: GS.S.upClick },
    { kind: "upProd",  name: "Industrielle Produktion", desc: "+40 % globale Produktion pro Stufe", base: GS.costs.upProd(), level: GS.S.upProd },
    { kind: "upElf",   name: "Elfen-Effizienz", desc: "+30 % Elfen-Produktion pro Stufe", base: GS.costs.upElf(), level: GS.S.upElf },
    { kind: "upAuto",  name: "Auto-Verkauf", desc: "Bäume werden schneller verkauft", base: GS.costs.upAuto(), level: GS.S.upAuto },
  ];

  const upgradeBox = document.createElement("div");
  upgradeBox.className = "upgrade-list";
  const upgradesHeader = document.createElement("div");
  upgradesHeader.style.fontSize = "12px";
  upgradesHeader.style.color = "var(--muted)";
  upgradesHeader.style.marginBottom = "4px";
  upgradesHeader.textContent = "Permanente Upgrades (Cookie-Clicker-Prinzip: einmal kaufen, dauerhafter Bonus)";
  upgradeBox.appendChild(upgradesHeader);

  UPGRADES.forEach((u) => {
    const affordable = GS.S.money >= u.base;
    const btn = document.createElement("button");
    btn.textContent = `${u.name} (Stufe ${u.level})`;
    btn.innerHTML += ` <span class="price">${u.base.toLocaleString("de-DE")} €</span>`;
    btn.title = u.desc;
    btn.disabled = !affordable;
    btn.onclick = () => {
      if (!affordable) { GA.playError(); return false; }
      if (GS.buyUpgrade(u.kind)) {
        GA.playBuy();
        GS.save();
        renderShop();
        window.GameAchievements.checkAndRender();
      }
      return true;
    };
    upgradeBox.appendChild(btn);
  });
  $("upgrades").textContent = "";
  $("upgrades").appendChild(upgradeBox);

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

/** Aktualisiert Geld- und CPS-Anzeige sowie Welt-Fortschritt. */
function updateMoneyDisplay() {
  const GS = window.GameState;
  const fmt = (n) => Math.floor(n).toLocaleString("de-DE");
  $("money").textContent = fmt(GS.S.money) + " €";
  $("cps").textContent = GS.elfRate().toLocaleString("de-DE", {
    maximumFractionDigits: 2,
  }) + " Bäume / Sek.";

  // Welt-Fortschritt (ursprüngliches Ziel: alle Bäume der Welt abholzen)
  const worldEl = $("world");
  const fillEl = document.querySelector(".world-fill");
  if (worldEl) {
    const cleared = GS.worldCleared();
    if (cleared) {
      worldEl.textContent = `Welt ${GS.worldIndex} abgeschlossen! Alle Bäume abgeholzt.`;
      worldEl.style.color = "var(--accent)";
      worldEl.style.fontWeight = "bold";
      if (fillEl) fillEl.style.width = "100%";
    } else {
      const remaining = GS.remainingTrees;
      const total = GS.worldTrees;
      const pct = total > 0 ? ((total - remaining) / total * 100) : 100;
      worldEl.textContent = `Welt ${GS.worldIndex}: ${remaining.toLocaleString("de-DE")} / ${total.toLocaleString("de-DE")} Bäume`;
      worldEl.style.color = "var(--muted)";
      worldEl.style.fontWeight = "normal";
      if (fillEl) fillEl.style.width = pct.toFixed(1) + "%";
    }
  }

  // Next-World Button ein-/ausblenden
  const nextWorldBox = $("nextWorld");
  if (nextWorldBox) {
    if (GS.worldCleared()) {
      nextWorldBox.classList.remove("hidden");
    } else {
      nextWorldBox.classList.add("hidden");
    }
  }
}

/** Zeigt Offline-Progress an, falls vorhanden. */
function renderOffline() {
  const GS = window.GameState;
  const prog = GS.offlineProgress();
  const offlineBox = $("offline");
  const offlineText = $("offlineText");

  if (prog.seconds > 5 && prog.trees > 0) {
    const reallySold = GS.sell(prog.trees); // begrenzt auf remainingTrees
    offlineBox.style.display = "block";
    offlineText.textContent =
      `Du warst ${Math.floor(prog.seconds / 60)} Min. weg. ` +
      `Automatisch verkauft: ${reallySold} Bäume (+${fmt(reallySold * PRICE)} €).`;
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

  // Nächste Welt
  const btnNext = $("btnNextWorld");
  if (btnNext) {
    btnNext.onclick = () => {
      if (GS.nextWorld()) {
        GA.playPrestige();
        renderShop();
        renderPrestige();
        updateMoneyDisplay();
        window.GameAchievements.checkAndRender();
        window.GameCanvas.floatText("⭐ Neue Welt " + GS.worldIndex + "!", window.innerWidth / 2, 140, "#f2c14e");
      }
    };
  }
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