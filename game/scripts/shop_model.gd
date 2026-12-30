class_name ShopModel
## Was der Laden zeigt, ohne Darstellung: sechs Reihen (Stufenleitern) mit ihren Stufen.
## Jede Stufe ist gekauft, kaufbar, zu teuer oder gesperrt. shop.gd malt nur, was hier steht.

enum State { OWNED, BUY, POOR, LOCKED }

const ROW_TOOLS := 0
const ROW_TRANSPORT := 1
const ROW_PRODUCTION := 2
const ROW_STORAGE := 3
const ROW_ELVES := 4
const ROW_HUT := 5

## In der Reihe "Transport" stehen die Fahrzeuge hinter den Schlitten aus Balance.CARRY.
const STEP_FORWARDER := 3
const STEP_TRUCK := 4
const STEP_SKIDDER := 5

## In der Reihe der Werkzeuge steht der Harvester hinter der letzten Säge.
const STEP_HARVESTER := 4

## In der Reihe "Produktion" stehen sie hinter dem Sägewerk und seinen Ausbaustufen.
const STEP_CARPENTRY := 4
const STEP_HOUSE_WORKS := 5

## Icons in der Reihenfolge der Einträge in Balance.TOOLS und Balance.CARRY.
const TOOL_ICONS: Array[String] = ["nagelfeile", "handsaege", "axt", "kettensaege"]
const CARRY_ICONS: Array[String] = ["haende", "rodelschlitten", "grosser_schlitten"]


static func icon_path(icon: String) -> String:
	return "res://assets/icons/%s.svg" % icon


## Die Reihen von oben nach unten. Eine Stufe hat: "icon", "name" (Textschlüssel der Sache),
## "label" (Textschlüssel unter dem Kreis), "level" (Zahl für "Stufe %d", sonst 0), "cost",
## "state", "buy" (nur bei kaufbaren Stufen gültig) und "closes" (der Laden geht dabei zu).
## "wood", "wood_count" und "wood_have" sagen, welche Stämme dazu gehören und wie viele schon da sind ("" heißt: keine).
## Mit "new_chain": true hängt eine Stufe nicht an der davor, dann bleibt der Strich weg. "price" ist ein Textschlüssel, wenn
## dort etwas anderes steht als nur "cost" in Euro.
## Eine Reihe oder Stufe mit "goal": false schlägt goal_model.gd nicht als nächstes Ziel vor.
static func rows() -> Array[Dictionary]:
	var tools: Array[Dictionary] = []
	for i in Balance.TOOLS.size():
		var tool: Dictionary = Balance.TOOLS[i]
		tools.append(_step(TOOL_ICONS[i], tool["name"], tool["name"], 0, tool["cost"],
				_ladder_state(i, GameState.tool_level, tool["cost"]), GameState.buy_tool))

	# Der Harvester fällt, deshalb steht er bei den Werkzeugen. Unter "Transport" wäre auch kein Platz mehr.
	tools.append(_machine_step("harvester"))

	var transport: Array[Dictionary] = []
	for i in Balance.CARRY.size():
		var item: Dictionary = Balance.CARRY[i]
		transport.append(_step(CARRY_ICONS[i], item["name"], item["name"], 0, item["cost"],
				_ladder_state(i, GameState.carry_level, item["cost"]), GameState.buy_carry))

	var vehicle: Dictionary = Balance.VEHICLE
	var truck: Dictionary = Balance.TRUCK
	# Den LKW gibt es nach dem Rückewagen. Wer ihn (aus einem Spielstand) schon hat, behält ihn als gekauft.
	var truck_state := State.OWNED if GameState.has_truck() \
			else _ladder_state(1, 0 if GameState.has_vehicle else -1, truck["cost"])
	var forwarder := _step("rueckewagen", vehicle["name"], vehicle["name"], 0, vehicle["cost"],
			_ladder_state(0, 0 if GameState.has_vehicle else -1, vehicle["cost"]), GameState.buy_vehicle)
	# Den Rückewagen gibt es auch ohne Schlitten.
	forwarder["new_chain"] = true
	transport.append(forwarder)
	# Der Kauf stellt draußen den Ladeplatz auf und wird erst dort bezahlt, wie bei einem Gebäude.
	transport.append(_step("holz_lkw", truck["name"], truck["name"], 0, truck["cost"], truck_state,
			GameState.build_requested.emit.bind(TruckSim.BUILD_TYPE), true))
	# Den Skidder gibt es auch ohne LKW.
	var skidder := _machine_step("skidder")
	skidder["new_chain"] = true
	transport.append(skidder)

	return [
		{"title": "SHOP_TOOLS", "steps": tools},
		{"title": "SHOP_TRANSPORT", "steps": transport},
		{"title": "SHOP_PRODUCTION", "steps": _production_steps()},
		# Ohne Rückewagen bringt das Polter wenig. Kaufen geht, als nächstes Ziel steht es erst danach da.
		{"title": "SHOP_STORAGE", "steps": _storage_steps(), "goal": GameState.has_vehicle},
		{"title": "BUILDING_ELF_HUT", "steps": _elf_hut_steps()},
		{"title": "BUILDING_HUT", "steps": _hut_steps()},
	]


## Ändert sich nur, wenn der Laden anders aussehen müsste. GameState.changed kommt viel öfter,
## zum Beispiel bei jedem gesägten Brett, und ein Neuaufbau würde laufende Animationen abbrechen.
static func signature() -> String:
	var parts: Array[String] = [str(GameState.money)]
	for row: Dictionary in rows():
		for step: Dictionary in row["steps"]:
			parts.append(str(step["state"]))
			if step["state"] == State.POOR:
				parts.append(str(step["wood_have"]))
	return ",".join(parts)


## 20000 wird zu "20.000", wie man Beträge auf Deutsch schreibt.
static func thousands(amount: int) -> String:
	var digits := str(absi(amount))
	var text := ""
	while digits.length() > 3:
		text = "." + digits.right(3) + text
		digits = digits.left(digits.length() - 3)
	return ("-" if amount < 0 else "") + digits + text


## Ein Gebäude wird draußen gebaut und erst dort bezahlt, deshalb schließt die erste Stufe den Laden.
static func _building_steps(type: String, icon: String) -> Array[Dictionary]:
	var recipe: Dictionary = Balance.BUILDINGS[type]
	var index := -1
	for i in GameState.buildings.size():
		if GameState.buildings[i]["type"] == type:
			index = i
			break
	var owned_level: int = GameState.buildings[index]["level"] if index >= 0 else -1
	var steps: Array[Dictionary] = [_step(icon, recipe["name"], "SHOP_BUILD", 0, recipe["cost"],
			_ladder_state(0, owned_level, recipe["cost"]),
			GameState.build_requested.emit.bind(type), true)]
	var levels: Array = recipe["levels"]
	for i in levels.size():
		steps.append(_upgrade_step(levels[i], icon, recipe["name"], i + 2,
				_ladder_state(i + 1, owned_level, levels[i]["cost"]), GameState.upgrade_building.bind(index)))
	return steps


## Sägewerk, Schreinerei und Fertighaus-Werk. Jedes verarbeitet, was das davor macht, deshalb gibt es sie der Reihe nach.
## Den Ausbau des Sägewerks braucht es dafür nicht.
static func _production_steps() -> Array[Dictionary]:
	var steps := _building_steps("sawmill", "saegewerk")
	for entry: Array in [["carpentry", "schreinerei", "sawmill"], ["house_works", "fertighaus", "carpentry"]]:
		var type: String = entry[0]
		var recipe: Dictionary = Balance.BUILDINGS[type]
		var state := State.OWNED if GameState.has_building(type) \
				else _ladder_state(1, 0 if GameState.has_building(entry[2]) else -1, recipe["cost"])
		steps.append(_step(entry[1], recipe["name"], recipe["name"], 0, recipe["cost"], state,
				GameState.build_requested.emit.bind(type), true))
	steps[STEP_CARPENTRY]["new_chain"] = true
	return steps


## Polter und Seilbahn. Bei "Produktion" ist für die Seilbahn kein Platz mehr, und meistens beginnt die erste am Polter.
## Gebaut und abgerissen wird draußen, deshalb ist sie nie fertig gekauft. Steht schon eine, darf man auch ohne Geld hinaus.
static func _storage_steps() -> Array[Dictionary]:
	var steps := _building_steps("storage", "polter")
	var cost: int = Balance.ROPEWAY["cost"]
	var state := _ladder_state(1, 0 if RopewaySim.can_link(GameState.buildings) else -1, cost)
	if GameState.buildings.any(func(building: Dictionary) -> bool: return building.has("rope")):
		state = State.BUY
	var rope := _step("seilbahn", Balance.ROPEWAY["name"], Balance.ROPEWAY["name"], 0, cost, state,
			GameState.build_requested.emit.bind(RopewaySim.BUILD_TYPE), true)
	rope["new_chain"] = true
	rope["price"] = "SHOP_PER_METRE"
	rope["goal"] = false
	steps.append(rope)
	return steps


## Harvester oder Skidder. Ihre Symbole heißen wie sie selbst.
static func _machine_step(type: String) -> Dictionary:
	var machine: Dictionary = Balance.MACHINES[type]
	var owned := 0 if GameState.machine_unlocked(type) else -1
	return _step(type, machine["name"], machine["name"], 0, machine["cost"],
			State.OWNED if GameState.has_machine(type) else _ladder_state(1, owned, machine["cost"]),
			GameState.buy_machine.bind(type))


## Hier ist jede Stufe eine weitere Hütte, kein Ausbau.
static func _elf_hut_steps() -> Array[Dictionary]:
	var recipe: Dictionary = Balance.BUILDINGS["elf_hut"]
	var last := GameState.building_count("elf_hut") - 1
	var steps: Array[Dictionary] = []
	for i: int in recipe["most"]:
		steps.append(_step("elfenhuette", recipe["name"], "SHOP_ELF_HUT", i + 1, recipe["cost"],
				_ladder_state(i, last, recipe["cost"]), GameState.build_requested.emit.bind("elf_hut"), true))
	return steps


static func _hut_steps() -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for i in Balance.HUT_LEVELS.size():
		var level := Balance.HUT_LEVELS[i]
		steps.append(_upgrade_step(level, "zentrale", "BUILDING_HUT", i + 1,
				_ladder_state(i, GameState.hut_level, level["cost"]), GameState.upgrade_hut))
	return steps


## Stufen gibt es nur der Reihe nach: Kaufbar ist immer nur die direkt nach der letzten gekauften.
static func _ladder_state(index: int, owned_level: int, cost: int) -> State:
	if index <= owned_level:
		return State.OWNED
	if index > owned_level + 1:
		return State.LOCKED
	return State.BUY if GameState.money >= cost else State.POOR


## Eine Ausbaustufe. Sie kostet neben Geld auch Stämme und ist erst kaufbar, wenn beides da ist.
static func _upgrade_step(level: Dictionary, icon: String, name: String, number: int, state: State, buy: Callable) -> Dictionary:
	var wood: String = level.get("wood", "")
	var count: int = level.get("wood_count", 0)
	var have := mini(GameState.logs_in_stock(wood), count) if wood != "" else 0
	if state == State.BUY and have < count:
		state = State.POOR
	var step := _step(icon, name, "SHOP_STEP", number, level["cost"], state, buy)
	step["wood"] = wood
	step["wood_count"] = count
	step["wood_have"] = have
	return step


static func _step(icon: String, name: String, label: String, level: int, cost: int,
		state: State, buy: Callable, closes := false) -> Dictionary:
	return {
		"icon": icon, "name": name, "label": label, "level": level, "cost": cost, "state": state,
		"buy": buy if state == State.BUY else Callable(), "closes": closes,
		"wood": "", "wood_count": 0, "wood_have": 0,
	}
