class_name HouseSim
## Das Fertighaus-Werk (P5-01, docs/specs/schreinerei.md): Ein Haus wächst Brett für Brett auf dem Hof, bekommt Möbel und
## wird verkauft oder behalten. Reine Rechnung ohne Szenen, die Zahlen stehen in Balance.BUILDINGS["house_works"].
##
## Das Gebäude hat dafür mehr Felder als andere: "input" und "furniture" sind der Vorrat an Brettern und Möbeln, "used" und
## "fitted" sind, was davon schon im Haus steckt, "progress" ist, wie weit das nächste Stück ist, "waited" sind die Sekunden,
## die ein fertiges Haus schon dasteht, und "kept" heißt, dass der Spieler es behalten will.

const WORKS := "house_works"
## So heißt ein behaltenes Haus, wenn es aufgestellt ist.
const HOUSE := "elf_house"

## Die Abschnitte in der Reihenfolge aus Balance, danach steht das Haus fertig da.
enum Stage { FLOOR, WALLS, ROOF, FURNITURE, READY }

## Je Ware der Vorrat und das, was schon verbaut ist.
const STOCK := {"boards": "input", "furniture": "furniture"}
const BUILT := {"boards": "used", "furniture": "fitted"}
## Gleicht Rundungsfehler aus, sonst bräuchte das letzte Stück manchmal einen Takt länger.
const TINY := 0.0001


## Was ein neues Werk zusätzlich zu anderen Gebäuden hat.
static func fields() -> Dictionary:
	return {"furniture": 0, "used": 0, "fitted": 0, "waited": 0.0, "kept": false}


## So viel davon steckt in einem ganzen Haus.
static func total(good: String) -> int:
	var sum := 0
	for part: Dictionary in _recipe()["stages"]:
		if part["good"] == good:
			sum += part["count"]
	return sum


## Welcher Abschnitt gerade gebaut wird.
static func stage(works: Dictionary) -> Stage:
	var left := {"boards": works["used"], "furniture": works["fitted"]}
	var parts: Array = _recipe()["stages"]
	for i in parts.size():
		left[parts[i]["good"]] -= parts[i]["count"]
		if left[parts[i]["good"]] < 0:
			return i as Stage
	return Stage.READY


static func is_ready(works: Dictionary) -> bool:
	return stage(works) == Stage.READY


## Ob es gerade weitergeht: Das Haus ist nicht fertig, und das nächste Stück liegt da.
static func can_work(works: Dictionary) -> bool:
	var now := stage(works)
	return now != Stage.READY and works[STOCK[_recipe()["stages"][now]["good"]]] > 0


## Baut so lange weiter, wie Zeit und Material reichen. Gibt zurück, wie viele Stücke dazugekommen sind.
static func step(works: Dictionary, seconds: float) -> int:
	var added := 0
	while can_work(works):
		var part: Dictionary = _recipe()["stages"][stage(works)]
		var run: float = part["seconds"] / part["count"]
		var needed: float = (1.0 - works["progress"]) * run
		if seconds < needed - TINY:
			works["progress"] += seconds / run
			break
		seconds -= needed
		works["progress"] = 0.0
		Wood.move(works, STOCK[part["good"]], works, BUILT[part["good"]], 1)
		added += 1
	return added


## Was dem Haus auf dem Hof noch fehlt. Ist es fertig, zählt schon das nächste.
static func missing(works: Dictionary, good: String) -> int:
	var built: int = 0 if is_ready(works) else works[BUILT[good]]
	return maxi(0, total(good) - built - works[STOCK[good]])


## Was die Tafel als "schon da" zeigt: verbaut oder auf Vorrat, nie mehr, als ein Haus braucht.
static func shown(works: Dictionary, good: String) -> int:
	return mini(total(good), works[BUILT[good]] + works[STOCK[good]])


## Zählt, wie lange ein fertiges Haus schon wartet. Gibt true zurück, sobald es verkauft wird. "yard_taken" heißt, dass
## der Holz-LKW am Werk ist oder dorthin fährt. Dann kommt der Tieflader später. Steht er schon da, holt er es noch.
static func tick_sale(works: Dictionary, seconds: float, yard_taken := false) -> bool:
	if works["kept"] or not is_ready(works):
		return false
	if yard_taken and not loader_is_there(works):
		return false
	works["waited"] += seconds
	return works["waited"] >= _recipe()["sell_seconds"] - TINY


## Ob der Tieflader gerade auf dem Hof ist.
static func loader_is_there(works: Dictionary) -> bool:
	return works["waited"] > _recipe()["sell_seconds"] - _recipe()["pickup_seconds"]


## Was im Haus steckt, in der Form, in der auch ein Verkauf an der Zentrale zählt.
static func goods(works: Dictionary) -> Dictionary:
	var found := {"logs": 0, "boards": 0, "furniture": 0}
	for good: String in BUILT:
		var kinds := Wood.tally(works, BUILT[good])
		for kind: String in kinds:
			Wood.add(found, good, kind, kinds[kind])
	return found


static func price(works: Dictionary) -> int:
	var inside := goods(works)
	return _recipe()["value_factor"] * (Wood.value(inside, "boards", "board_price")
			+ Wood.value(inside, "furniture", "furniture_price"))


## Macht den Hof frei für das nächste Haus. Der Vorrat bleibt.
static func clear_yard(works: Dictionary) -> void:
	for key: String in BUILT.values():
		Wood.remove(works, key, works[key])
	works["progress"] = 0.0
	works["waited"] = 0.0
	works["kept"] = false


## Ob noch ein eigenes Haus dazukommen darf.
static func may_keep(buildings: Array[Dictionary]) -> bool:
	var own := 0
	for building in buildings:
		if building["type"] == HOUSE:
			own += 1
	return own < Balance.BUILDINGS[HOUSE]["most"]


## Das Werk mit einem fertigen Haus, das der Spieler behalten will, oder ein leeres Dictionary.
static func with_kept_house(buildings: Array[Dictionary]) -> Dictionary:
	for building in buildings:
		if building["type"] == WORKS and building["kept"] and is_ready(building):
			return building
	return {}


## Ergänzt ein geladenes Werk um seine eigenen Felder. Was fehlt oder kaputt ist, zählt als null.
static func load_fields(works: Dictionary, saved: Dictionary) -> void:
	works["furniture"] = clampi(_number(saved.get("furniture")), 0, _recipe()["furniture_storage"])
	works["used"] = clampi(_number(saved.get("used")), 0, total("boards"))
	# Möbel kommen erst ins Haus, wenn das Dach drauf ist.
	var room := total("furniture") if works["used"] == total("boards") else 0
	works["fitted"] = clampi(_number(saved.get("fitted")), 0, room)
	for key: String in ["furniture", "used", "fitted"]:
		var kinds := Wood.from_save(saved.get(key + Wood.SUFFIX), works[key])
		if not kinds.is_empty():
			works[key + Wood.SUFFIX] = kinds
	var waited: Variant = saved.get("waited")
	works["waited"] = clampf(waited, 0.0, _recipe()["sell_seconds"]) if waited is float or waited is int else 0.0
	works["kept"] = saved.get("kept") is bool and saved["kept"]


static func _number(value: Variant) -> int:
	return int(value) if value is float or value is int else 0


static func _recipe() -> Dictionary:
	return Balance.BUILDINGS[WORKS]
