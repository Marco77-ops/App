class_name GoalModel
## Das nächste Ziel für die Anzeige unter dem Kontostand (P3-10, docs/specs/belohnung.md):
## die günstigste Stufe aus dem Laden, die als Nächstes dran ist. Rechnet nur, goal_view.gd malt.


## Das Ziel bei diesem Kontostand oder ein leeres Dictionary, wenn alles gekauft ist.
## Das Geld kommt von außen, weil die Anzeige beim Zahltag kurz hinter dem echten Kontostand herläuft.
static func current(money: int) -> Dictionary:
	var best := {}
	for row: Dictionary in ShopModel.rows():
		if not row.get("goal", true):
			continue
		for step: Dictionary in row["steps"]:
			if step["state"] == ShopModel.State.OWNED:
				continue
			# Stufen gibt es nur der Reihe nach, deshalb zählt je Reihe nur die erste offene.
			if best.is_empty() or step["cost"] < best["cost"]:
				best = step
			break
	if best.is_empty():
		return {}
	var cost: int = best["cost"]
	return {
		"icon": best["icon"], "name": best["name"], "level": best["level"], "cost": cost,
		"ready": money >= cost,
		"progress": clampf(float(money) / cost, 0.0, 1.0) if cost > 0 else 1.0,
	}


## true, wenn das Ziel gerade erst bezahlbar geworden ist. Nur dann wird gefeiert, damit nicht
## jeder weitere Verkauf den Ton noch einmal auslöst.
static func became_ready(before: Dictionary, after: Dictionary) -> bool:
	if after.is_empty() or not after["ready"]:
		return false
	return before.is_empty() or not before["ready"] or not same(before, after)


static func same(a: Dictionary, b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty():
		return a.is_empty() and b.is_empty()
	return a["name"] == b["name"] and a["level"] == b["level"]
