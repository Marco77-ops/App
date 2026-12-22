class_name Orders
## Aufträge an der Zentrale (P5-07, docs/specs/auftraege.md): Sie will immer eine bestimmte Baumart und zahlt am Ende
## einen Bonus. Reine Rechnung ohne Szenen.
##
## Ein Auftrag ist ein Dictionary: "kind" (Baumart), "count" (verlangte Stämme) und "parts" (was schon da ist, gezählt in
## Brettern, damit gesägtes Holz mitzählt). Leer heißt: gerade kein Auftrag.


## So viele Bretter werden aus einem Stamm.
static func boards_per_log() -> int:
	var mill: Dictionary = Balance.BUILDINGS["sawmill"]
	return mill["boards_out"] / mill["logs_in"]


## Sucht den nächsten Auftrag aus. "done" ist die Zahl der erfüllten, "last" die Art des letzten, "standing" sagt je Art,
## wie viele Stämme noch im Wald stehen. Derselbe Stand gibt immer denselben Auftrag.
static func next(done: int, last: String, tool_level: int, standing: Dictionary, world_seed: int) -> Dictionary:
	if tool_level < Balance.ORDER_FROM_TOOL:
		return {}
	var count: int = Balance.ORDER_SIZES[mini(done, Balance.ORDER_SIZES.size() - 1)]
	var fitting: Array[String] = []
	for kind: String in Balance.TREE_KINDS:
		if tool_level >= Balance.TREE_KINDS[kind]["order_from"] and standing.get(kind, 0) >= count * Balance.ORDER_RESERVE:
			fitting.append(kind)
	if fitting.size() > 1:
		fitting.erase(last)
	if fitting.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, done])
	return {"kind": fitting[rng.randi_range(0, fitting.size() - 1)], "count": count, "parts": 0}


## Rechnet verkauftes Holz an, "logs" und "boards" je Art gezählt. Gibt true zurück, wenn der Auftrag damit voll ist.
static func deliver(order: Dictionary, logs: Dictionary, boards: Dictionary) -> bool:
	if order.is_empty():
		return false
	var kind: String = order["kind"]
	var parts: int = logs.get(kind, 0) * boards_per_log() + boards.get(kind, 0)
	var needed: int = order["count"] * boards_per_log()
	order["parts"] = mini(order["parts"] + parts, needed)
	return order["parts"] >= needed


## Wie viele ganze Stämme schon da sind.
static func delivered(order: Dictionary) -> int:
	return order["parts"] / boards_per_log()


static func bonus(order: Dictionary, price_factor: float) -> int:
	return roundi(order["count"] * Balance.TREE_KINDS[order["kind"]]["log_price"] * Balance.ORDER_BONUS * price_factor)


## Der Auftrag aus dem Spielstand. Leer, wenn keiner darin steht oder er kaputt ist.
static func from_save(saved: Variant) -> Dictionary:
	if not saved is Dictionary or not Balance.TREE_KINDS.has(saved.get("kind")):
		return {}
	for key: String in ["count", "parts"]:
		if not (saved.get(key) is float or saved.get(key) is int):
			return {}
	var count := int(saved["count"])
	if count <= 0:
		return {}
	return {
		"kind": String(saved["kind"]), "count": count,
		"parts": clampi(int(saved["parts"]), 0, count * boards_per_log() - 1),
	}
