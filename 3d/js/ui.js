/**
 * ui.js — Alles, was HTML ist: HUD, Zielanzeige, Laden, Hinweise.
 * Kennt keine Spiellogik, bekommt nur fertige Werte und Einträge gereicht.
 */
const $ = (id) => document.getElementById(id);
const euro = (n) => Math.floor(n).toLocaleString("de-DE") + " €";

export function createUI() {
  let toastTimer = 0;

  return {
    euro,
    hud(d) {
      $("money").textContent = euro(d.money);
      $("carry").textContent = `🪵 Stämme: ${d.carrying} / ${d.cap} (${d.carryName})`;
      $("tool").textContent = `🛠️ ${d.toolName}`;
      $("trees").textContent = `🌲 Bäume übrig: ${d.standing} / ${d.total}`;
      $("saw").classList.toggle("hidden", !d.sawmill);
      $("saw").textContent = `🏭 Sägewerk: ${Math.ceil(d.sawQueue)} in der Schlange`;
    },
    target(tree, maxHp) {
      $("target").classList.toggle("hidden", !tree);
      if (tree) $("targetFill").style.width = Math.max(0, (tree.hp / maxHp) * 100) + "%";
    },
    hint(text) { $("hint").textContent = text; },
    toast(text) {
      const el = $("toast");
      el.textContent = text;
      el.classList.add("show");
      clearTimeout(toastTimer);
      toastTimer = setTimeout(() => el.classList.remove("show"), 1400);
    },
    /** items: [{label, desc, cost, buy}] */
    shop(items, money) {
      const root = $("shopItems");
      root.replaceChildren();
      for (const it of items) {
        const row = document.createElement("div");
        row.className = "item";
        const txt = document.createElement("div");
        txt.className = "txt";
        const b = document.createElement("b");
        b.textContent = it.label;
        const s = document.createElement("span");
        s.textContent = it.desc;
        txt.append(b, s);
        const btn = document.createElement("button");
        btn.textContent = euro(it.cost);
        btn.disabled = money < it.cost;
        btn.addEventListener("click", it.buy);
        row.append(txt, btn);
        root.append(row);
      }
      if (!items.length) root.textContent = "Alles gekauft. Mehr gibt der Prototyp noch nicht her.";
    },
    show(id, on) { $(id).classList.toggle("hidden", !on); },
    onStart(fn) { $("startBtn").addEventListener("click", fn); },
  };
}
