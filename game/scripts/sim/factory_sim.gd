class_name FactorySim
## Rechnet Gebäude weiter und prüft Bauplätze. Reine Rechnung ohne Szenen, deshalb in
## Unit-Tests prüfbar (siehe docs/ARCHITEKTUR.md). Die Rezepte stehen in Balance.BUILDINGS.


## Rechnet alle Gebäude um "seconds" weiter. Gibt zurück, wie viele Durchgänge fertig wurden.
static func step(building: Dictionary, seconds: float) -> int:
	if building["type"] == HouseSim.WORKS:
		return HouseSim.step(building, seconds)
	var recipe: Dictionary = Balance.BUILDINGS.get(building["type"], {})
	# Ein Lager arbeitet nicht, es hat kein Rezept.
	if _needed(recipe) == 0:
		return 0
	var finished := 0
	var left := seconds
	while left > 0.0 and can_work(building):
		var run := seconds_per_run(building)
		var needed: float = (1.0 - building["progress"]) * run
		if left < needed:
			building["progress"] += left / run
			break
		left -= needed
		building["progress"] = 0.0
		# Was herauskommt, ist von der Art des Holzes, das gerade durchlief.
		var kind := next_kind(building)
		Wood.take(building, "input", kind, _needed(recipe))
		Wood.add(building, "output", kind, _made(recipe))
		finished += 1
	if not can_work(building):
		building["progress"] = 0.0
	return finished


## Dauer eines Durchgangs in Sekunden, je nach Ausbaustufe des Gebäudes.
static func seconds_per_run(building: Dictionary) -> float:
	var recipe: Dictionary = Balance.BUILDINGS[building["type"]]
	var level: int = building.get("level", 0)
	if level <= 0:
		return recipe["seconds"]
	var levels: Array = recipe["levels"]
	return levels[mini(level, levels.size()) - 1]["seconds"]


## So viele Stämme passen hinein, je nach Ausbaustufe.
static func input_capacity(building: Dictionary) -> int:
	var recipe: Dictionary = Balance.BUILDINGS[building["type"]]
	var level := mini(building["level"], recipe["levels"].size())
	if level <= 0:
		return recipe["input_storage"]
	# Beim Sägewerk ändert der Ausbau nur das Tempo, dort steht in den Stufen kein Lager.
	return recipe["levels"][level - 1].get("input_storage", recipe["input_storage"])


## Ob kein Stamm mehr hineinpasst. Wer Holz bringt, wartet dann.
static func is_full(building: Dictionary) -> bool:
	return building["input"] >= input_capacity(building)


## Ob das Gebäude arbeiten kann: genug Holz einer Art da und Platz für das, was herauskommt. Ein Lager arbeitet nie.
static func can_work(building: Dictionary) -> bool:
	if building["type"] == HouseSim.WORKS:
		return HouseSim.can_work(building)
	var recipe: Dictionary = Balance.BUILDINGS[building["type"]]
	return next_kind(building) != "" and building["output"] + _made(recipe) <= recipe["output_storage"]


## Die Holzart, die als Nächstes drankommt: die wertvollste, von der genug für einen Durchgang da ist. Leer heißt, dass
## es von keiner reicht oder das Gebäude nichts verarbeitet.
static func next_kind(building: Dictionary) -> String:
	var needed := _needed(Balance.BUILDINGS[building["type"]])
	if needed > 0:
		var kinds := Wood.tally(building, "input")
		for kind: String in kinds:
			if kinds[kind] >= needed:
				return kind
	return ""


## Ob man hier Stämme abladen kann. Schreinerei und Werk nehmen nur Bretter und Möbel.
static func takes_logs(type: String) -> bool:
	return type == "storage" or Balance.BUILDINGS[type].has("logs_in")


## Wie viel von dieser Ware ("boards" oder "furniture") man hier noch abgeben kann. Nur Schreinerei und Werk nehmen etwas.
static func room_for(building: Dictionary, good: String) -> int:
	var recipe: Dictionary = Balance.BUILDINGS[building["type"]]
	var is_works: bool = building["type"] == HouseSim.WORKS
	if good == "boards" and (is_works or recipe.has("boards_in")):
		return maxi(0, input_capacity(building) - building["input"])
	if good == "furniture" and is_works:
		return maxi(0, recipe["furniture_storage"] - building["furniture"])
	return 0


## Wie viele Stücke ein Durchgang verbraucht, 0 heißt: Hier wird nichts verarbeitet.
static func _needed(recipe: Dictionary) -> int:
	return recipe.get("logs_in", recipe.get("boards_in", 0))


static func _made(recipe: Dictionary) -> int:
	return recipe.get("boards_out", recipe.get("furniture_out", 0))


## Die Punkte in der Welt, an denen dieses Gebäude Platz braucht. Meistens ist das nur seine Mitte.
static func spots(type: String, at: Vector3, turn: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var recipe: Dictionary = Balance.BUILDINGS[type]
	for spot: Vector2 in recipe.get("spots", [Vector2.ZERO]):
		var turned := Vector3(spot.x, 0.0, spot.y).rotated(Vector3.UP, turn)
		found.append(Vector2(at.x + turned.x, at.z + turned.z))
	return found


## Alle Punkte, von denen ein neues Gebäude Abstand halten muss.
static func occupied(buildings: Array[Dictionary]) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for building in buildings:
		var spot: Array = building["position"]
		found.append_array(spots(building["type"], Vector3(spot[0], spot[1], spot[2]), building["rotation"]))
	return found


## Ob dieses Gebäude hier ganz hineinpasst. "others" sind die Punkte aus occupied.
static func fits(type: String, at: Vector3, turn: float, trees: Array[Vector2], others: Array[Vector2]) -> bool:
	return spots(type, at, turn).all(func(spot: Vector2) -> bool: return spot_is_free(spot, trees, others))


## Ob an dieser Stelle gebaut werden darf: Abstand zu stehenden Bäumen, anderen Gebäuden
## und der Zentrale, und innerhalb der Welt.
static func spot_is_free(spot: Vector2, trees: Array[Vector2], others: Array[Vector2],
		building_distance := Balance.BUILD_DISTANCE_BUILDING) -> bool:
	if spot.length() < Balance.BUILD_DISTANCE_HUT:
		return false
	var half := Balance.WORLD_SIZE / 2.0 - Balance.BUILD_DISTANCE_TREE
	if absf(spot.x) > half or absf(spot.y) > half:
		return false
	for tree in trees:
		if spot.distance_to(tree) < Balance.BUILD_DISTANCE_TREE:
			return false
	for other in others:
		if spot.distance_to(other) < building_distance:
			return false
	return true
