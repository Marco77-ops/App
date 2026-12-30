class_name FlowStatus
## Was in der Kette läuft, wartet oder steht (P4-05, docs/specs/uebersicht.md). Reine Rechnung ohne
## Szenen. Die Lampen (signal_lamp.gd) und die Meldung (alert_view.gd) zeigen nur an, was hier steht.

## WAITS löst sich von selbst oder braucht nur Holz. STUCK heißt: Hier geht es ohne den Spieler nicht weiter.
enum State { RUNS, WAITS, STUCK }


## "with_truck" heißt, dass hier jemand abholt, der LKW oder eine Seilbahn (is_emptied).
static func building_state(building: Dictionary, with_truck: bool) -> State:
	if building["type"] == HouseSim.WORKS and HouseSim.is_ready(building):
		# Ein Haus zum Verkauf holt der Tieflader, ein vorgemerktes wartet auf den Spieler.
		return State.STUCK if building["kept"] else State.RUNS
	if building["type"] == "storage":
		if FactorySim.is_full(building):
			return State.WAITS if with_truck else State.STUCK
		return State.RUNS if building["input"] > 0 else State.WAITS
	if FactorySim.can_work(building):
		return State.RUNS
	# Steht es trotz Holz, ist das Lager für fertige Ware voll. Der LKW räumt es von selbst leer.
	var has_wood := FactorySim.next_kind(building) != ""
	return State.STUCK if has_wood and not with_truck else State.WAITS


## Ob hier etwas von selbst abgeholt wird: von der Seilbahn, die hier beginnt, oder vom LKW. Der kommt an Sägewerk und
## Schreinerei immer vorbei, am Polter nur in Reichweite.
static func is_emptied(building: Dictionary, truck: Dictionary) -> bool:
	if building.has("rope"):
		return true
	return truck_empties(building, truck) if building["type"] == "storage" else not truck.is_empty()


## Ob der LKW dieses Polter leert, weil sein Ladeplatz nah genug steht.
static func truck_empties(storage: Dictionary, truck: Dictionary) -> bool:
	if truck.is_empty():
		return false
	var only: Array[Dictionary] = [storage]
	return not TruckSim.storage_in_reach(TruckSim.bay(truck["sign"], truck["turn"]), only).is_empty()


## Eine Hütte ohne Elfen wartet darauf, dass jemand einzieht. "status" kommt aus GameState.elf_status.
static func hut_state(building: Dictionary, paused: bool, status := {}) -> State:
	if building["elves"] == 0:
		return State.WAITS
	if paused or status.get("idle", false):
		return State.STUCK
	return State.WAITS if status.get("waiting", 0) >= building["elves"] else State.RUNS


static func truck_state(truck: Dictionary, buildings: Array[Dictionary]) -> State:
	if truck["driving"]:
		# Meist findet er nach ein paar Sekunden um den Spieler herum. Steht er so lange, gibt es keinen Weg.
		if truck["blocked"] >= Balance.TRUCK["patience"]:
			return State.STUCK
		return State.WAITS if truck["blocked"] > 0.0 else State.RUNS
	match truck["stop"]:
		TruckSim.Stop.MILL:
			# Mit einer Seilbahn vom Polter wartet er hier auf Bretter statt am Ladeplatz auf Stämme.
			var waits_for_boards: bool = truck["idle"] > 1.0 and TruckSim.home(buildings) == TruckSim.Stop.MILL
			return State.WAITS if waits_for_boards or _waits_for_room(truck, buildings) else State.RUNS
		TruckSim.Stop.SIGN:
			if truck["idle"] <= 0.0:
				return State.RUNS
			if truck["idle"] >= Balance.TRUCK["patience"] and _wood_is_out_of_reach(truck, buildings):
				return State.STUCK
			return State.WAITS
	return State.RUNS


## Wobei der Spieler gebraucht wird: "title" und "why" sind Textschlüssel, "at" ist der Ort. Leer heißt,
## dass alles von selbst läuft. Ein volles Polter gehört erst dazu, wenn Elfen davor warten und kein LKW es leert.
## Fehlendes Holz meldet sich nicht selbst. Liegt es an einem leeren Revier, steht dort der Grund.
## Gemeldet wird immer nur eins. Was Geld bringt, kommt zuerst, denn davon wird auch der Lohn bezahlt.
static func problem(buildings: Array[Dictionary], truck: Dictionary, elves_paused := false, elf_status := {}) -> Dictionary:
	for building in buildings:
		if building["type"] == "sawmill" and building_state(building, is_emptied(building, truck)) == State.STUCK:
			return {"title": "HUD_ALERT_SAWMILL", "why": "HUD_ALERT_SAWMILL_WHY", "at": _place(building["position"])}
	for building in buildings:
		if building["type"] == "carpentry" and building_state(building, is_emptied(building, truck)) == State.STUCK:
			return {"title": "HUD_ALERT_CARPENTRY", "why": "HUD_ALERT_CARPENTRY_WHY", "at": _place(building["position"])}
	if not truck.is_empty() and truck_state(truck, buildings) == State.STUCK:
		var why := "HUD_ALERT_TRUCK_BLOCKED_WHY" if truck["driving"] else "HUD_ALERT_TRUCK_WHY"
		return {"title": "HUD_ALERT_TRUCK", "why": why, "at": truck["position"]}
	for building in buildings:
		if building["type"] == HouseSim.WORKS and building_state(building, false) == State.STUCK:
			return {"title": "HUD_ALERT_HOUSE", "why": "HUD_ALERT_HOUSE_WHY", "at": _place(building["position"])}
	var waiting := 0
	for status: Dictionary in elf_status.values():
		waiting += status["waiting"]
	for building in buildings:
		if waiting > 0 and building["type"] == "storage" \
				and building_state(building, is_emptied(building, truck)) == State.STUCK:
			return {"title": "HUD_ALERT_STORAGE", "why": "HUD_ALERT_STORAGE_WHY", "at": _place(building["position"])}
	if elves_paused:
		# Ohne Ort: An der Hütte gibt es nichts zu tun, es fehlt nur Geld.
		return {"title": "HUD_ALERT_ELVES", "why": "HUD_ALERT_ELVES_WHY"}
	for hut: int in elf_status:
		if elf_status[hut]["idle"]:
			return {
				"title": "HUD_ALERT_TERRITORY", "why": "HUD_ALERT_TERRITORY_WHY", "at": _place(buildings[hut]["flag"]),
			}
	return {}


static func _place(spot: Array) -> Vector3:
	return Vector3(spot[0], spot[1], spot[2])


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
		if building["type"] == "storage" and building["input"] > 0 and not building.has("rope"):
			return true
	return false
