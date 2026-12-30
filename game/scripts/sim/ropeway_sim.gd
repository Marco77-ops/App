class_name RopewaySim
## Die Seilbahn zwischen zwei Gebäuden (P5-03, docs/specs/foerderstrecken.md): was an ihr hängt, was sie kostet und wo
## ihre Masten stehen. Reine Rechnung ohne Szenen, die Zahlen stehen in Balance.ROPEWAY.
##
## Sie gehört dem Gebäude, an dem sie beginnt, und steht dort unter "rope": "path" ist die Strecke als Liste aus [x, z],
## "loads" ist die Ware von vorn nach hinten, "gap" sind die Meter, die der letzte Haken schon vom Start weg ist. Eine Ladung
## hat "good", "count" (samt Arten, siehe wood.gd) und "at", die Meter seit dem Start. Wohin es geht, sagt NEXT.

## Unter diesem Namen startet der Laden das Bauen.
const BUILD_TYPE := "ropeway"
## Von welchem Gebäude es zu welchem geht. Von jedem gibt es nur eins.
const NEXT := {"storage": "sawmill", "sawmill": "carpentry", "carpentry": HouseSim.WORKS}
## Unter welchem Schlüssel die Ware am Start liegt. Bretter liegen in der Schreinerei noch als Vorrat.
const TAKEN_FROM := {
	"storage": {"logs": "input"}, "sawmill": {"boards": "output"}, "carpentry": {"furniture": "output", "boards": "input"},
}
const PUT_INTO := {"logs": "input", "boards": "input", "furniture": "furniture"}
const NO_PAIR := Vector2i(-1, -1)


static func create(path: PackedVector2Array) -> Dictionary:
	var spots: Array = []
	for point in path:
		spots.append([point.x, point.y])
	return {"path": spots, "loads": [], "gap": 0.0}


## Das erste Gebäude dieser Art oder ein leeres Dictionary.
static func find(type: String, buildings: Array[Dictionary]) -> Dictionary:
	for building in buildings:
		if building["type"] == type:
			return building
	return {}


## Wohin eine Seilbahn von diesem Gebäude führt. Leer heißt, dass es das Ziel nicht gibt.
static func target(from: Dictionary, buildings: Array[Dictionary]) -> Dictionary:
	return find(NEXT[from["type"]], buildings) if NEXT.has(from["type"]) else {}


## Start und Ziel (Nummern der Gebäude) für zwei angeklickte Gebäude, egal in welcher Reihenfolge, oder NO_PAIR.
static func pair(a: int, b: int, buildings: Array[Dictionary]) -> Vector2i:
	for way: Vector2i in [Vector2i(a, b), Vector2i(b, a)]:
		if NEXT.get(buildings[way.x]["type"], "") == buildings[way.y]["type"]:
			return way
	return NO_PAIR


## Ob irgendwo eine Seilbahn hinpasst, ob gebaut oder nicht.
static func can_link(buildings: Array[Dictionary]) -> bool:
	return buildings.any(func(from: Dictionary) -> bool: return not target(from, buildings).is_empty())


## Ob eine Seilbahn diese Ware zu diesem Gebäude bringt. Bretter fürs Haus fahren durch die Schreinerei hindurch, das lohnt
## sich nur, wenn auch die ihre Bretter mit der Seilbahn bekommt. Ein LKW lädt dort höchstens 64 ab.
static func feeds(type: String, good: String, buildings: Array[Dictionary]) -> bool:
	match [type, good]:
		["sawmill", "logs"]:
			return find("storage", buildings).has("rope")
		["carpentry", "boards"]:
			return find("sawmill", buildings).has("rope")
		[HouseSim.WORKS, "furniture"]:
			return find("carpentry", buildings).has("rope")
		[HouseSim.WORKS, "boards"]:
			return find("carpentry", buildings).has("rope") and find("sawmill", buildings).has("rope")
	return false


## Wie viele Stücke dieser Ware gerade an der Seilbahn hängen, die hier beginnt.
static func on_the_way(from: Dictionary, good: String) -> int:
	var sum := 0
	for item: Dictionary in from["rope"]["loads"]:
		if item["good"] == good:
			sum += item["count"]
	return sum


## Ob sie sich gerade bewegt: Es hängt etwas daran, oder es liegt etwas bereit. "keep" sind Stämme je Art, die im Polter
## liegen bleiben.
static func is_running(from: Dictionary, buildings: Array[Dictionary], keep: Dictionary) -> bool:
	var to := target(from, buildings)
	if not from.has("rope") or to.is_empty():
		return false
	return not from["rope"]["loads"].is_empty() or not _next(from, to, buildings, keep).is_empty()


## Rechnet die Seilbahn weiter, die an diesem Gebäude beginnt. Gibt zurück, ob irgendwo etwas auf- oder abgeladen wurde.
static func step(from: Dictionary, buildings: Array[Dictionary], seconds: float, keep: Dictionary) -> bool:
	if not is_running(from, buildings, keep):
		return false
	var to := target(from, buildings)
	var rope: Dictionary = from["rope"]
	var loads: Array = rope["loads"]
	var way: float = Balance.ROPEWAY["speed"] * seconds
	var spacing: float = Balance.ROPEWAY["spacing"]
	var changed := false
	for item: Dictionary in loads:
		item["at"] += way
	var end := length(points(rope))
	while not loads.is_empty() and loads[0]["at"] >= end:
		# Abgeladen wird immer. Hat inzwischen jemand das Lager gefüllt, liegt kurz etwas mehr darin als sonst.
		var item: Dictionary = loads.pop_front()
		Wood.move(item, "count", to, PUT_INTO[item["good"]], item["count"])
		changed = true
	rope["gap"] += way
	while rope["gap"] >= spacing:
		rope["gap"] -= spacing
		var next := _next(from, to, buildings, keep)
		if not next.is_empty():
			loads.append(_hang(from, next, rope["gap"], keep))
			changed = true
	return changed


## Was als Nächstes an den Haken kommt: "good" und "count", oder leer.
static func _next(from: Dictionary, to: Dictionary, buildings: Array[Dictionary], keep: Dictionary) -> Dictionary:
	for good: String in TAKEN_FROM[from["type"]]:
		var ready: int = from[TAKEN_FROM[from["type"]][good]]
		var room := 0
		match good:
			"logs":
				var free := Wood.spare(from, "input", keep)
				ready = 0
				for kind: String in free:
					ready += free[kind]
				room = FactorySim.input_capacity(to) - to["input"]
			"boards" when to["type"] == HouseSim.WORKS:
				room = HouseSim.missing(to, good) if feeds(HouseSim.WORKS, good, buildings) else 0
			_:
				room = FactorySim.room_for(to, good)
		var count := mini(mini(Balance.ROPEWAY["load"][good], ready), room - on_the_way(from, good))
		if count > 0:
			return {"good": good, "count": count}
	return {}


static func _hang(from: Dictionary, next: Dictionary, at: float, keep: Dictionary) -> Dictionary:
	var item := {"good": next["good"], "count": 0, "at": at}
	var key: String = TAKEN_FROM[from["type"]][next["good"]]
	if next["good"] != "logs":
		Wood.move(from, key, item, "count", next["count"])
		return item
	var free := Wood.spare(from, key, keep)
	for kind: String in free:
		var part := mini(free[kind], next["count"] - item["count"])
		if part > 0:
			Wood.add(item, "count", kind, Wood.take(from, key, kind, part))
	return item


## Nimmt die Seilbahn weg und legt zurück, was daran hing.
static func take_down(from: Dictionary) -> void:
	for item: Dictionary in from["rope"]["loads"]:
		Wood.move(item, "count", from, TAKEN_FROM[from["type"]][item["good"]], item["count"])
	from.erase("rope")


# --- Strecke, Preis und Masten ---

static func points(rope: Dictionary) -> PackedVector2Array:
	var found := PackedVector2Array()
	for spot: Array in rope["path"]:
		found.append(Vector2(spot[0], spot[1]))
	return found


static func length(path: PackedVector2Array) -> float:
	var sum := 0.0
	for i in path.size() - 1:
		sum += path[i].distance_to(path[i + 1])
	return sum


static func price(path: PackedVector2Array) -> int:
	return roundi(length(path)) * Balance.ROPEWAY["cost"]


## Wo Masten stehen: an beiden Enden, an jeder Ecke und dazwischen so viele, dass die Seile nicht zu weit hängen.
static func masts(path: PackedVector2Array) -> PackedVector2Array:
	var found := PackedVector2Array([path[0]])
	for i in path.size() - 1:
		var spans := maxi(1, ceili(path[i].distance_to(path[i + 1]) / Balance.ROPEWAY["mast_distance"]))
		for n in spans:
			found.append(path[i].lerp(path[i + 1], float(n + 1) / spans))
	return found


## Ob dieser Punkt weit genug von allen Seilbahnen weg ist. Danach richten sich neue Gebäude.
static func is_clear(spot: Vector2, buildings: Array[Dictionary], distance: float) -> bool:
	for building in buildings:
		if not building.has("rope"):
			continue
		var path := points(building["rope"])
		for i in path.size() - 1:
			if Geometry2D.get_closest_point_to_segment(spot, path[i], path[i + 1]).distance_to(spot) < distance:
				return false
	return true


# --- Spielstand ---

## Liest eine Seilbahn aus dem Spielstand. Leer heißt, dass der Eintrag kaputt ist. Kaputte Ware fällt weg.
static func from_save(saved: Variant) -> Dictionary:
	if not saved is Dictionary or not saved.get("path") is Array:
		return {}
	var path := PackedVector2Array()
	for spot: Variant in saved["path"]:
		if not spot is Array or spot.size() != 2 or not _is_number(spot[0]) or not _is_number(spot[1]):
			return {}
		path.append(Vector2(spot[0], spot[1]))
	var end := length(path)
	if end < 1.0:
		return {}
	var rope := create(path)
	rope["gap"] = clampf(saved["gap"], 0.0, Balance.ROPEWAY["spacing"]) if _is_number(saved.get("gap")) else 0.0
	var loads: Variant = saved.get("loads")
	for entry: Variant in loads if loads is Array else []:
		if not entry is Dictionary or not PUT_INTO.has(entry.get("good")) or not _is_number(entry.get("count")) \
				or not _is_number(entry.get("at")):
			continue
		var item := {
			"good": String(entry["good"]), "count": clampi(int(entry["count"]), 0, Balance.ROPEWAY["load"][entry["good"]]),
			"at": clampf(entry["at"], 0.0, end),
		}
		item["count" + Wood.SUFFIX] = Wood.from_save(entry.get("count" + Wood.SUFFIX), item["count"])
		rope["loads"].append(item)
	return rope


static func _is_number(value: Variant) -> bool:
	return value is float or value is int
