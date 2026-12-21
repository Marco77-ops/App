class_name FlowStatus
## Was in der Kette läuft, wartet oder steht (P4-05, docs/specs/uebersicht.md). Reine Rechnung ohne
## Szenen. Die Lampen (signal_lamp.gd) und die Meldung (alert_view.gd) zeigen nur an, was hier steht.

## WAITS löst sich von selbst oder braucht nur Holz. STUCK heißt: Hier geht es ohne den Spieler nicht weiter.
enum State { RUNS, WAITS, STUCK }


static func building_state(building: Dictionary, with_truck: bool) -> State:
	var recipe: Dictionary = Balance.BUILDINGS[building["type"]]
	if not recipe.has("logs_in"):
		if FactorySim.is_full(building):
			return State.STUCK
		return State.RUNS if building["input"] > 0 else State.WAITS
	if FactorySim.can_work(building):
		return State.RUNS
	# Kann es trotz Stämmen nicht sägen, ist das Bretterlager voll. Der LKW räumt es von selbst leer.
	var has_logs: bool = building["input"] >= recipe["logs_in"]
	return State.STUCK if has_logs and not with_truck else State.WAITS


## Eine Hütte ohne Elfen wartet darauf, dass jemand einzieht.
static func hut_state(building: Dictionary, paused: bool) -> State:
	if building["elves"] == 0:
		return State.WAITS
	return State.STUCK if paused else State.RUNS


static func truck_state(truck: Dictionary, buildings: Array[Dictionary]) -> State:
	if truck["driving"]:
		return State.RUNS
	match truck["stop"]:
		TruckSim.Stop.MILL:
			return State.WAITS if _waits_for_room(truck, buildings) else State.RUNS
		TruckSim.Stop.SIGN:
			if truck["idle"] <= 0.0:
				return State.RUNS
			if truck["idle"] >= Balance.TRUCK["patience"] and _wood_is_out_of_reach(truck, buildings):
				return State.STUCK
			return State.WAITS
	return State.RUNS


## Wobei der Spieler gebraucht wird: "title" und "why" sind Textschlüssel, "at" ist der Ort. Leer heißt,
## dass alles von selbst läuft. Ein volles Polter gehört nicht dazu, solange nur der Spieler es füllt.
## Gemeldet wird immer nur eins. Was Geld bringt, kommt zuerst, denn davon wird auch der Lohn bezahlt.
static func problem(buildings: Array[Dictionary], truck: Dictionary, elves_paused := false) -> Dictionary:
	for building in buildings:
		if building["type"] == "sawmill" and building_state(building, not truck.is_empty()) == State.STUCK:
			var spot: Array = building["position"]
			return {
				"title": "HUD_ALERT_SAWMILL", "why": "HUD_ALERT_SAWMILL_WHY",
				"at": Vector3(spot[0], spot[1], spot[2]),
			}
	if not truck.is_empty() and truck_state(truck, buildings) == State.STUCK:
		return {"title": "HUD_ALERT_TRUCK", "why": "HUD_ALERT_TRUCK_WHY", "at": truck["position"]}
	if elves_paused:
		# Ohne Ort: An der Hütte gibt es nichts zu tun, es fehlt nur Geld.
		return {"title": "HUD_ALERT_ELVES", "why": "HUD_ALERT_ELVES_WHY"}
	return {}


## Ein einzelner freier Platz zählt als voll. Der LKW füllt ihn sofort wieder, sonst flackerte seine
## Lampe im Takt der Säge.
static func _waits_for_room(truck: Dictionary, buildings: Array[Dictionary]) -> bool:
	var mill := TruckSim.sawmill(buildings)
	return truck["logs"] > 0 and not mill.is_empty() \
			and FactorySim.input_capacity(mill) - mill["input"] <= 1


static func _wood_is_out_of_reach(truck: Dictionary, buildings: Array[Dictionary]) -> bool:
	if not TruckSim.storage_in_reach(TruckSim.bay(truck["sign"], truck["turn"]), buildings).is_empty():
		return false
	for building in buildings:
		if building["type"] == "storage" and building["input"] > 0:
			return true
	return false
