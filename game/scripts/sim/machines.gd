class_name Machines
## Regeln für Harvester und Skidder (P5-02, docs/specs/maschinen.md): was im Spielstand steht, was der Skidder greift und
## woher der Elf am Steuer kommt. Reine Rechnung ohne Szenen. Den Zustand hält GameState.machines.
##
## Jede Maschine ist ein Dictionary mit "position" und "rotation". Der Skidder hat dazu "logs" (siehe sim/wood.gd), der
## Harvester "hut" (Nummer der Hütte, deren Elf ihn fährt, -1 heißt: keiner) und "idle" (der Elf findet keinen Baum).

enum SkidderAction { NONE, STORE, GRAB }

const NOBODY := -1


static func create(type: String) -> Dictionary:
	var machine := {"position": Balance.MACHINES[type]["start"], "rotation": 0.0}
	match type:
		"harvester":
			machine["hut"] = NOBODY
			machine["idle"] = false
		"skidder":
			machine["logs"] = 0
	return machine


static func to_save(machines: Dictionary) -> Dictionary:
	var saved := {}
	for type: String in machines:
		var entry: Dictionary = machines[type].duplicate(true)
		var at: Vector3 = entry["position"]
		entry["position"] = [at.x, at.y, at.z]
		entry.erase("idle")
		saved[type] = entry
	return saved


## Unbekannte Maschinen fallen mit einer Warnung weg, kaputte Werte werden begrenzt.
static func from_save(saved: Variant, buildings: Array[Dictionary]) -> Dictionary:
	var machines := {}
	if not saved is Dictionary:
		return machines
	for type: Variant in saved:
		if not Balance.MACHINES.has(type) or not saved[type] is Dictionary:
			push_warning("Unbekannte Maschine im Spielstand wird übersprungen.")
			continue
		var entry: Dictionary = saved[type]
		var machine := create(type)
		var spot: Variant = entry.get("position")
		if is_place(spot):
			machine["position"] = Vector3(spot[0], spot[1], spot[2])
		machine["rotation"] = float(entry.get("rotation", 0.0))
		if type == "skidder":
			machine["logs"] = clampi(int(entry.get("logs", 0)), 0, Balance.SKIDDER["capacity"])
			machine["logs" + Wood.SUFFIX] = Wood.from_save(entry.get("logs" + Wood.SUFFIX), machine["logs"])
		else:
			var hut := int(entry.get("hut", NOBODY))
			if hut >= 0 and hut < buildings.size() and buildings[hut].get("elves", 0) > 0:
				machine["hut"] = hut
		machines[type] = machine
	return machines


static func is_place(spot: Variant) -> bool:
	return spot is Array and spot.size() == 3 \
			and spot.all(func(part: Variant) -> bool: return part is float or part is int)


## Die Nummern der nächsten Orte in Reichweite, der nächste zuerst, höchstens so viele.
static func nearest(at: Vector2, spots: Array[Vector2], reach: float, most: int) -> Array[int]:
	var found: Array[int] = []
	for i in spots.size():
		if at.distance_to(spots[i]) <= reach:
			found.append(i)
	found.sort_custom(func(a: int, b: int) -> bool:
		return at.distance_squared_to(spots[a]) < at.distance_squared_to(spots[b]))
	return found.slice(0, maxi(most, 0))


static func room(skidder: Dictionary) -> int:
	return Balance.SKIDDER["capacity"] - skidder["logs"]


## Was ein Klick tut. "lying" sagt, wie viele Stämme am Greifer liegen, "storage_free", wie viel ins Polter daneben passt
## (0 ohne Polter). Abladen geht vor, sonst griffe er am Polter nach dem, was dort herumliegt.
static func skidder_action(skidder: Dictionary, lying: int, storage_free: int) -> SkidderAction:
	if skidder["logs"] > 0 and storage_free > 0:
		return SkidderAction.STORE
	return SkidderAction.GRAB if lying > 0 and room(skidder) > 0 else SkidderAction.NONE


## Das Polter, vor dem der Skidder steht, als Nummer in "buildings", oder -1.
static func storage_near(at: Vector3, buildings: Array[Dictionary]) -> int:
	var best := -1
	var best_distance: float = Balance.SKIDDER["storage_reach"]
	for i in buildings.size():
		var spot: Array = buildings[i]["position"]
		var distance := TruckSim.flat(at).distance_to(Vector2(spot[0], spot[2]))
		if buildings[i]["type"] == "storage" and distance <= best_distance:
			best = i
			best_distance = distance
	return best


## Die Hütte, aus der ein Elf ans Steuer geht: die mit der nächsten Fahne, in der jemand wohnt. Sonst NOBODY.
static func hut_with_elf(at: Vector3, buildings: Array[Dictionary]) -> int:
	var best := NOBODY
	var best_distance := INF
	for i in buildings.size():
		if buildings[i].get("elves", 0) <= 0:
			continue
		var flag: Array = buildings[i]["flag"]
		var distance := TruckSim.flat(at).distance_to(Vector2(flag[0], flag[2]))
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## Die Hütte, deren Elf den Harvester fährt, oder NOBODY.
static func driver_hut(machines: Dictionary) -> int:
	return machines["harvester"]["hut"] if machines.has("harvester") else NOBODY


## Wie viele Elfen dieser Hütte zu Fuß unterwegs sind.
static func walkers(hut: int, buildings: Array[Dictionary], machines: Dictionary) -> int:
	return maxi(0, buildings[hut].get("elves", 0) - (1 if driver_hut(machines) == hut else 0))
