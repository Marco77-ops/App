class_name FactorySim
## Rechnet Gebäude weiter und prüft Bauplätze. Reine Rechnung ohne Szenen, deshalb in
## Unit-Tests prüfbar (siehe docs/ARCHITEKTUR.md). Die Rezepte stehen in Balance.BUILDINGS.


## Rechnet alle Gebäude um "seconds" weiter. Gibt zurück, wie viele Durchgänge fertig wurden.
static func step(buildings: Array[Dictionary], seconds: float) -> int:
	var finished := 0
	for building in buildings:
		var recipe: Dictionary = Balance.BUILDINGS.get(building["type"], {})
		# Ein Lager arbeitet nicht, es hat kein Rezept.
		if not recipe.has("logs_in"):
			continue
		var left := seconds
		while left > 0.0 and can_work(building):
			var run := seconds_per_run(building)
			var needed: float = (1.0 - building["progress"]) * run
			if left < needed:
				building["progress"] += left / run
				break
			left -= needed
			building["progress"] = 0.0
			# Die Bretter sind von der Art des Stamms, der gerade durchlief.
			var kind: String = Wood.remove(building, "input", recipe["logs_in"]).keys()[0]
			Wood.add(building, "output", kind, recipe["boards_out"])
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


## Ob das Gebäude arbeiten kann: genug Stämme da und Platz für die Bretter. Ein Lager arbeitet nie.
static func can_work(building: Dictionary) -> bool:
	var recipe: Dictionary = Balance.BUILDINGS[building["type"]]
	return recipe.has("logs_in") and building["input"] >= recipe["logs_in"] \
			and building["output"] + recipe["boards_out"] <= recipe["output_storage"]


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
