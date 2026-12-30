class_name TruckSim
## Die Runde des Holz-LKW: Ladeplatz, Sägewerk, Schreinerei, Fertighaus-Werk, Zentrale (P4-03, docs/specs/holz-lkw.md,
## und P5-01, docs/specs/schreinerei.md). Wo eine Seilbahn die Ware bringt, lässt er sie liegen (P5-03,
## docs/specs/foerderstrecken.md).
## Reine Rechnung ohne Szenen. Der Zustand ist ein Dictionary in GameState.truck, truck.gd zeigt ihn an.
##
## Felder: "sign" und "turn" (Ort und Drehung des Schilds), "position", "heading", "speed", "stop" (Halt,
## an dem er steht oder zu dem er fährt), "driving", "route" (Rest der Strecke, leer heißt: noch suchen),
## "logs", "boards", "furniture", "work" (angesparte Zeit für den nächsten Handgriff), "idle" (Sekunden ohne Arbeit),
## "blocked" (Sekunden, die ihm unterwegs jemand im Weg steht) und "wood" (Art des zuletzt geladenen Stamms).

## Die Zahlen stehen im Spielstand, deshalb kommen neue Halte hinten dran.
enum Stop { SIGN, MILL, HUT, CARPENTRY, HOUSE_WORKS }
## Was in einem Schritt passiert ist, für Ton, Bild und Kasse.
enum Event { ARRIVED, LEFT, LOADED_GROUND, LOADED_STORAGE, TRADED, SELL }

## Unter diesem Namen startet der Bau-Umriss für den Ladeplatz.
const BUILD_TYPE := "loading"
## Mitte des Ladeplatzes vom Schild aus gesehen. Dort hält der LKW.
const BAY_OFFSET := Vector3(0.0, 0.0, 4.6)
## So weit neben der Mitte des Sägewerks hält er, vorn oder hinten.
const MILL_OFFSET := 7.5
## So weit vor dem Werk. Dort hält er quer vor dem Hof, hinten steht die Halle im Weg.
const YARD_OFFSET := 11.5
## Welches Gebäude zu welchem Halt gehört, in der Reihenfolge der Runde.
const BUILDING_STOPS := {Stop.MILL: "sawmill", Stop.CARPENTRY: "carpentry", Stop.HOUSE_WORKS: HouseSim.WORKS}
## Schaut er weiter als das (Radiant) an der Strecke vorbei, dreht er erst auf der Stelle.
const TURN_FIRST := 0.6


static func create(sign_at: Vector3, turn: float) -> Dictionary:
	return {
		"sign": sign_at, "turn": turn, "position": Balance.TRUCK_HUT_STOP, "heading": 0.0, "speed": 0.0,
		"stop": Stop.SIGN, "driving": true, "route": PackedVector2Array(),
		"logs": 0, "boards": 0, "furniture": 0, "work": 0.0, "idle": 0.0, "blocked": 0.0, "wood": Wood.PLAIN,
	}


## Wo er auf Arbeit wartet: am Ladeplatz. Leert eine Seilbahn das Polter, ist dort nur noch etwas zu tun, wenn Stämme am Boden
## liegen. Sonst wartet er am Sägewerk auf Bretter.
static func home(buildings: Array[Dictionary], lying := 0) -> Stop:
	return Stop.MILL if lying == 0 and RopewaySim.feeds("sawmill", "logs", buildings) and not sawmill(buildings).is_empty() \
			else Stop.SIGN


## Rechnet den LKW weiter. "lying" ist die Zahl der Stämme, die am Ladeplatz am Boden liegen, "lying_kind" die Art
## des nächsten davon, "blocked" heißt, dass jemand im Weg steht. Beides weiß nur die Welt. Was in "keep" steht (Stämme je
## Art), lässt er im Polter liegen.
static func step(truck: Dictionary, buildings: Array[Dictionary], seconds: float, lying: int, blocked: bool,
		lying_kind := Wood.PLAIN, keep := {}) -> Array[Event]:
	if truck["driving"]:
		return _drive(truck, seconds, blocked)
	match truck["stop"]:
		Stop.SIGN:
			return _load(truck, buildings, seconds, lying, lying_kind, keep)
		Stop.MILL:
			return _trade(truck, buildings, seconds, lying)
		Stop.CARPENTRY, Stop.HOUSE_WORKS:
			return _deliver(truck, buildings, seconds)
	return _sell(truck, buildings, seconds, lying)


static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func bay(sign_at: Vector3, turn: float) -> Vector3:
	return sign_at + BAY_OFFSET.rotated(Vector3.UP, turn)


## Wo der LKW am aktuellen Halt stehen soll.
static func stop_position(truck: Dictionary, buildings: Array[Dictionary]) -> Vector3:
	if truck["stop"] == Stop.SIGN:
		return bay(truck["sign"], truck["turn"])
	var building := building_at(truck["stop"], buildings)
	if building.is_empty():
		return Balance.TRUCK_HUT_STOP
	var offset := YARD_OFFSET if truck["stop"] == Stop.HOUSE_WORKS else MILL_OFFSET
	var side := Vector3(0.0, 0.0, offset).rotated(Vector3.UP, building["rotation"])
	var front := _place(building) + side
	var back := _place(building) - side
	var at: Vector3 = truck["position"]
	if truck["stop"] == Stop.HOUSE_WORKS or at.distance_to(front) <= at.distance_to(back):
		return front
	return back


static func sawmill(buildings: Array[Dictionary]) -> Dictionary:
	return building_at(Stop.MILL, buildings)


## Das Gebäude zu diesem Halt oder ein leeres Dictionary, wenn es keins gibt.
static func building_at(stop: Stop, buildings: Array[Dictionary]) -> Dictionary:
	if BUILDING_STOPS.has(stop):
		for building in buildings:
			if building["type"] == BUILDING_STOPS[stop]:
				return building
	return {}


## Wohin es nach diesem Halt weitergeht. Schreinerei und Werk lässt er aus, wenn er dort nichts zu tun hat. Hat er danach
## nichts mehr zu verkaufen, spart er sich auch die Zentrale.
static func next_stop(truck: Dictionary, buildings: Array[Dictionary]) -> Stop:
	var round_trip: Array = BUILDING_STOPS.keys()
	for stop: Stop in round_trip.slice(round_trip.find(truck["stop"]) + 1):
		if building_at(stop, buildings).is_empty():
			continue
		if stop == Stop.MILL or not _handover(truck, stop, buildings).is_empty():
			return stop
	var delivered: bool = truck["stop"] in [Stop.CARPENTRY, Stop.HOUSE_WORKS]
	var sells_logs: bool = truck["logs"] > 0 and sawmill(buildings).is_empty()
	if delivered and truck["boards"] + truck["furniture"] == 0 and not sells_logs:
		return home(buildings)
	return Stop.HUT


## Was an Schreinerei oder Werk den Besitzer wechselt, je Eintrag Ware und Stückzahl: "boards" und "furniture" lädt er ab,
## "pick_up" sind Möbel, die er mitnimmt. Leer heißt, dass er hier nichts zu tun hat.
static func _handover(truck: Dictionary, stop: Stop, buildings: Array[Dictionary]) -> Dictionary:
	var building := building_at(stop, buildings)
	var found := {}
	if building.is_empty():
		return found
	var type: String = building["type"]
	var boards: int = truck["boards"]
	if stop == Stop.CARPENTRY:
		# Das Haus geht vor. Bekäme die Schreinerei zuerst, entstünde mit wenig Holz nie eins.
		var works := building_at(Stop.HOUSE_WORKS, buildings)
		boards -= 0 if works.is_empty() else HouseSim.missing(works, "boards")
		found["pick_up"] = mini(_spare_furniture(building, buildings), Balance.TRUCK["furniture"] - truck["furniture"])
	if not RopewaySim.feeds(type, "boards", buildings):
		found["boards"] = mini(boards, FactorySim.room_for(building, "boards"))
	if not RopewaySim.feeds(type, "furniture", buildings):
		found["furniture"] = mini(truck["furniture"], FactorySim.room_for(building, "furniture"))
	for good: String in found.keys():
		if found[good] <= 0:
			found.erase(good)
	return found


## Fertige Möbel, die der LKW mitnehmen darf. Fährt eine Seilbahn ins Werk, sind es nur die, die dort nicht mehr hineinpassen.
static func _spare_furniture(shop: Dictionary, buildings: Array[Dictionary]) -> int:
	var works := building_at(Stop.HOUSE_WORKS, buildings)
	if works.is_empty() or not RopewaySim.feeds(HouseSim.WORKS, "furniture", buildings):
		return shop["output"]
	var wanted := FactorySim.room_for(works, "furniture") - RopewaySim.on_the_way(shop, "furniture")
	return maxi(0, shop["output"] - maxi(0, wanted))


## Bretter, die der LKW aus dem Sägewerk mitnehmen darf. Führt dort eine Seilbahn weg, bleibt ihr ein Vorrat.
static func _spare_boards(mill: Dictionary, buildings: Array[Dictionary]) -> int:
	var reserve: int = Balance.ROPEWAY["reserve"] if RopewaySim.feeds("carpentry", "boards", buildings) else 0
	return maxi(0, mill["output"] - reserve)


## Das nächste Polter in Reichweite dieses Ladeplatzes oder ein leeres Dictionary.
static func storage_in_reach(at: Vector3, buildings: Array[Dictionary]) -> Dictionary:
	var best := {}
	var best_distance: float = Balance.TRUCK["storage_reach"]
	for building in buildings:
		var distance := flat(at).distance_to(flat(_place(building)))
		if building["type"] == "storage" and distance <= best_distance:
			best = building
			best_distance = distance
	return best


## Ob hier ein Schild samt Ladeplatz stehen darf.
static func spot_is_free(sign_at: Vector3, turn: float, trees: Array[Vector2], others: Array[Vector2]) -> bool:
	if not FactorySim.spot_is_free(flat(bay(sign_at, turn)), trees, others, Balance.TRUCK_DISTANCE_BUILDING):
		return false
	for tree in trees:
		if flat(sign_at).distance_to(tree) < Balance.TRUCK_SIGN_DISTANCE_TREE:
			return false
	return true


## Schickt den LKW zu einem Halt. Die Strecke sucht danach die Ansicht, sie kennt die Hindernisse.
static func send_to(truck: Dictionary, stop: Stop) -> void:
	truck["stop"] = stop
	truck["driving"] = true
	truck["route"] = PackedVector2Array()
	truck["work"] = 0.0
	truck["idle"] = 0.0
	truck["blocked"] = 0.0


## Ob die Strecke auf den nächsten "ahead" Metern näher als "radius" an einem Punkt vorbeiführt.
static func route_hits(truck: Dictionary, point: Vector2, radius: float, ahead: float) -> bool:
	var at := flat(truck["position"])
	for next: Vector2 in truck["route"]:
		var end := at.move_toward(next, ahead)
		if Geometry2D.get_closest_point_to_segment(point, at, end).distance_to(point) < radius:
			return true
		ahead -= at.distance_to(next)
		if ahead <= 0.0:
			return false
		at = next
	return false


static func _load(truck: Dictionary, buildings: Array[Dictionary], seconds: float, lying: int,
		lying_kind: String, keep: Dictionary) -> Array[Event]:
	if truck["logs"] >= Balance.TRUCK["logs"]:
		return _leave_for_next(truck, buildings)
	var storage := storage_in_reach(bay(truck["sign"], truck["turn"]), buildings)
	var from_ground := lying > 0
	var stored := {} if storage.is_empty() or storage.has("rope") else Wood.spare(storage, "input", keep)
	if from_ground or not stored.is_empty():
		truck["idle"] = 0.0
		truck["work"] += seconds
		if truck["work"] < Balance.TRUCK["load_seconds"]:
			return []
		truck["work"] -= Balance.TRUCK["load_seconds"]
		truck["wood"] = lying_kind if from_ground else stored.keys()[0]
		if not from_ground:
			Wood.take(storage, "input", truck["wood"], 1)
		Wood.add(truck, "logs", truck["wood"])
		return [Event.LOADED_GROUND if from_ground else Event.LOADED_STORAGE]
	truck["work"] = 0.0
	truck["idle"] += seconds
	var ready: int = truck["logs"] + truck["boards"] + truck["furniture"]
	var mill := sawmill(buildings)
	var shop := building_at(Stop.CARPENTRY, buildings)
	ready += 0 if mill.is_empty() else _spare_boards(mill, buildings)
	ready += 0 if shop.is_empty() else _spare_furniture(shop, buildings)
	if ready > 0 and truck["idle"] >= Balance.TRUCK["patience"]:
		return _leave_for_next(truck, buildings)
	return []


static func _trade(truck: Dictionary, buildings: Array[Dictionary], seconds: float, lying: int) -> Array[Event]:
	var mill := sawmill(buildings)
	if mill.is_empty():
		return _leave_for_next(truck, buildings)
	truck["idle"] += seconds
	truck["work"] += seconds
	if truck["work"] < Balance.TRUCK["trade_seconds"]:
		return []
	truck["work"] -= Balance.TRUCK["trade_seconds"]
	var room: int = Balance.TRUCK["boards"] - truck["boards"]
	var boards: int = mini(mini(Balance.BOARDS_PER_SLOT, _spare_boards(mill, buildings)), room)
	Wood.move(mill, "output", truck, "boards", boards)
	var logs := 0 if truck["logs"] == 0 or FactorySim.is_full(mill) else 1
	Wood.move(truck, "logs", mill, "input", logs)
	var events: Array[Event] = []
	if boards + logs > 0:
		truck["idle"] = 0.0
		events.append(Event.TRADED)
	var full: bool = truck["boards"] >= Balance.TRUCK["boards"]
	var boards_done := full or _spare_boards(mill, buildings) == 0
	# Kann das Sägewerk nicht weiter und der LKW ihm nichts abnehmen, hülfe Warten keinem von beiden.
	if not boards_done or (truck["logs"] > 0 and (logs > 0 or FactorySim.can_work(mill))):
		return events
	if full or home(buildings, lying) == Stop.SIGN or not _waits_at_mill(truck, buildings):
		# Leer käme er an der Zentrale umsonst vorbei. Dann holt er gleich die Stämme vom Boden.
		var empty_run := lying > 0 and _is_empty(truck) and next_stop(truck, buildings) == Stop.HUT
		events.append_array(_leave(truck, Stop.SIGN) if empty_run else _leave_for_next(truck, buildings))
	return events


## Ob er am Sägewerk noch auf mehr Bretter wartet, wie sonst am Ladeplatz auf Stämme. Leer fährt er nur los, wenn er woanders
## etwas zu tun hat. Braucht unterwegs jemand Bretter, reicht ihm so viel, wie ein Haus kostet.
static func _waits_at_mill(truck: Dictionary, buildings: Array[Dictionary]) -> bool:
	var only_sells := next_stop(truck, buildings) == Stop.HUT
	if not only_sells and truck["boards"] >= HouseSim.total("boards"):
		return false
	return truck["idle"] < Balance.TRUCK["patience"] or (only_sells and _is_empty(truck))


static func _is_empty(truck: Dictionary) -> bool:
	return truck["logs"] + truck["boards"] + truck["furniture"] == 0


## Schreinerei und Werk: vier Bretter und ein Möbelstück je Handgriff. Warten bringt hier nichts, deshalb fährt er weiter,
## sobald nichts mehr zu tun ist.
static func _deliver(truck: Dictionary, buildings: Array[Dictionary], seconds: float) -> Array[Event]:
	truck["work"] += seconds
	if truck["work"] < Balance.TRUCK["trade_seconds"]:
		return []
	truck["work"] -= Balance.TRUCK["trade_seconds"]
	var building := building_at(truck["stop"], buildings)
	var todo := _handover(truck, truck["stop"], buildings)
	if todo.is_empty():
		return _leave_for_next(truck, buildings)
	Wood.move(truck, "boards", building, HouseSim.STOCK["boards"], mini(Balance.BOARDS_PER_SLOT, todo.get("boards", 0)))
	if todo.has("furniture"):
		Wood.move(truck, "furniture", building, HouseSim.STOCK["furniture"], 1)
	if todo.has("pick_up"):
		Wood.move(building, "output", truck, "furniture", 1)
	return [Event.TRADED]


static func _sell(truck: Dictionary, buildings: Array[Dictionary], seconds: float, lying: int) -> Array[Event]:
	truck["work"] += seconds
	if truck["work"] < Balance.TRUCK["sell_seconds"]:
		return []
	var events: Array[Event] = [Event.SELL]
	events.append_array(_leave(truck, home(buildings, lying)))
	return events


## Schickt ihn zum nächsten Halt. Holt am Werk gerade der Tieflader ein Haus ab, wartet er noch, wo er ist. Beide halten
## vor dem Hof und führen sonst durcheinander hindurch.
static func _leave_for_next(truck: Dictionary, buildings: Array[Dictionary]) -> Array[Event]:
	var stop := next_stop(truck, buildings)
	if stop == Stop.HOUSE_WORKS and HouseSim.loader_is_there(building_at(stop, buildings)):
		return []
	return _leave(truck, stop)


static func _leave(truck: Dictionary, stop: Stop) -> Array[Event]:
	send_to(truck, stop)
	return [Event.LEFT]


static func _drive(truck: Dictionary, seconds: float, blocked: bool) -> Array[Event]:
	var route: PackedVector2Array = truck["route"]
	if route.is_empty():
		return []
	truck["blocked"] = truck["blocked"] + seconds if blocked else 0.0
	var at := flat(truck["position"])
	while route.size() > 1 and at.distance_to(route[0]) < 0.05:
		route.remove_at(0)
	var left := at.distance_to(route[0])
	for i in route.size() - 1:
		left += route[i].distance_to(route[i + 1])
	if left < 0.05:
		truck["driving"] = false
		truck["speed"] = 0.0
		truck["route"] = PackedVector2Array()
		return [Event.ARRIVED]

	var way := route[0] - at
	var wanted := atan2(-way.x, -way.y)
	var turn := deg_to_rad(Balance.TRUCK["turn"]) * seconds
	truck["heading"] = rotate_toward(truck["heading"], wanted, 0.0 if blocked else turn)
	var off_course := absf(angle_difference(truck["heading"], wanted)) > TURN_FIRST
	var acceleration: float = Balance.TRUCK["acceleration"]
	# So schnell, dass er bis zum Ziel noch bremsen kann. Ein Rest bleibt, sonst käme er nie an.
	var top := minf(Balance.TRUCK["speed"], maxf(sqrt(2.0 * acceleration * left), 0.4))
	if blocked or off_course:
		truck["speed"] = move_toward(truck["speed"], 0.0, acceleration * 4.0 * seconds)
	else:
		truck["speed"] = minf(move_toward(truck["speed"], top, acceleration * seconds), top)
	var distance: float = truck["speed"] * seconds
	while distance > 0.0 and not route.is_empty():
		var gap := at.distance_to(route[0])
		if distance < gap:
			at = at.move_toward(route[0], distance)
			break
		distance -= gap
		at = route[0]
		if route.size() == 1:
			break
		route.remove_at(0)
	truck["route"] = route
	truck["position"] = Vector3(at.x, 0.0, at.y)
	return []


static func _place(building: Dictionary) -> Vector3:
	var spot: Array = building["position"]
	return Vector3(spot[0], spot[1], spot[2])


## Was in den Spielstand kommt. Ohne LKW ein leeres Dictionary.
static func to_save(truck: Dictionary) -> Dictionary:
	if truck.is_empty():
		return {}
	var sign_at: Vector3 = truck["sign"]
	var at: Vector3 = truck["position"]
	return {
		"sign": [sign_at.x, sign_at.y, sign_at.z, truck["turn"]],
		"position": [at.x, at.y, at.z, truck["heading"]],
		"stop": truck["stop"], "driving": truck["driving"], "logs": truck["logs"], "boards": truck["boards"],
		"furniture": truck["furniture"], "logs_kinds": truck.get("logs_kinds", {}),
		"boards_kinds": truck.get("boards_kinds", {}), "furniture_kinds": truck.get("furniture_kinds", {}),
	}


## Liest den LKW aus dem Spielstand. Leer heißt, dass es keinen gibt oder der Eintrag kaputt ist.
static func from_save(saved: Variant) -> Dictionary:
	if saved is Dictionary and saved.is_empty():
		return {}
	if not saved is Dictionary or not _is_place(saved.get("sign")):
		push_warning("Holz-LKW im Spielstand ist unlesbar und wird übersprungen.")
		return {}
	var sign_at: Array = saved["sign"]
	var truck := create(Vector3(sign_at[0], sign_at[1], sign_at[2]), sign_at[3])
	if _is_place(saved.get("position")):
		var at: Array = saved["position"]
		truck["position"] = Vector3(at[0], at[1], at[2])
		truck["heading"] = float(at[3])
	var stop := int(saved.get("stop", Stop.SIGN))
	truck["stop"] = stop if stop in Stop.values() else Stop.HUT
	truck["driving"] = bool(saved.get("driving", true))
	truck["logs"] = clampi(int(saved.get("logs", 0)), 0, Balance.TRUCK["logs"])
	truck["boards"] = clampi(int(saved.get("boards", 0)), 0, Balance.TRUCK["boards"])
	truck["furniture"] = clampi(int(saved.get("furniture", 0)), 0, Balance.TRUCK["furniture"])
	for key: String in ["logs", "boards", "furniture"]:
		truck[key + Wood.SUFFIX] = Wood.from_save(saved.get(key + Wood.SUFFIX), truck[key])
	return truck


## Drei Koordinaten und eine Drehung, alles Zahlen.
static func _is_place(value: Variant) -> bool:
	return value is Array and value.size() == 4 \
			and value.all(func(part: Variant) -> bool: return part is float or part is int)
