class_name ForestPlan
## Wo welcher Baum steht, ausgerechnet allein aus dem Startwert der Welt. Reine Rechnung ohne
## Szenen (siehe docs/ARCHITEKTUR.md): main.gd pflanzt danach, und alles, was wissen muss, wo
## Bäume stehen, fragt hier, ohne dass die Welt aufgebaut ist.
##
## Die Reihenfolge der Zufallszahlen darf sich nicht ändern. Spielstände merken sich gefällte
## Bäume nur als Nummer im Plan, ein anderer Plan hieße: andere Bäume sind weg. Mehr Bäume kommen
## deshalb immer ans Ende der Liste und nur außerhalb des Waldes, den es schon gab.


## Alle Bäume der Welt in der Reihenfolge, in der sie gepflanzt werden. Die Stelle in der Liste
## ist die Nummer des Baums. Je Baum: "spot" (Ort als Vector2 aus x und z), "size", "shape"
## (Zufallszahl, aus der die Ansicht eine Baumform wählt) und "golden".
static func trees(world_seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	# Eigener Zufall für Gold, damit sich der Wald alter Spielstände nicht verschiebt.
	var gold_rng := RandomNumberGenerator.new()
	gold_rng.seed = world_seed + 2
	var plan: Array[Dictionary] = []
	var taken := {}
	_plant(plan, taken, Balance.CORE_TREE_COUNT, Balance.CORE_SIZE, 0.0, rng, gold_rng)
	_plant(plan, taken, Balance.TREE_COUNT, Balance.WORLD_SIZE, Balance.CORE_SIZE, rng, gold_rng)
	return plan


## Füllt den Plan bis "count" Bäume auf, in einem Quadrat der Kantenlänge "size". Das Quadrat "hole" in
## der Mitte bleibt frei. "taken" merkt sich die Orte nach Feldern, damit nicht jeder Baum gegen alle
## anderen geprüft werden muss.
static func _plant(plan: Array[Dictionary], taken: Dictionary, count: int, size: float, hole: float,
		rng: RandomNumberGenerator, gold_rng: RandomNumberGenerator) -> void:
	var half := size / 2.0
	var tries := 0
	while plan.size() < count and tries < count * 100:
		tries += 1
		var spot := Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
		if spot.length() < Balance.CLEARING_RADIUS or maxf(absf(spot.x), absf(spot.y)) < hole / 2.0:
			continue
		if not _has_room(taken, spot):
			continue
		var cell := _cell(spot)
		if not taken.has(cell):
			taken[cell] = []
		taken[cell].append(spot)
		plan.append({
			"spot": spot,
			"size": rng.randf_range(0.8, 1.5),
			"shape": rng.randi(),
			"golden": gold_rng.randf() < Balance.GOLD_TREE_CHANCE,
		})


static func _cell(spot: Vector2) -> Vector2i:
	return Vector2i((spot / Balance.MIN_TREE_DISTANCE).floor())


## Ein Feld ist so breit wie der Mindestabstand, also reichen das eigene Feld und die acht darum.
static func _has_room(taken: Dictionary, spot: Vector2) -> bool:
	var cell := _cell(spot)
	for x in range(cell.x - 1, cell.x + 2):
		for y in range(cell.y - 1, cell.y + 2):
			for other: Vector2 in taken.get(Vector2i(x, y), []):
				if spot.distance_to(other) < Balance.MIN_TREE_DISTANCE:
					return false
	return true


## Die Nummern der Bäume, die einem Punkt am nächsten stehen, der nächste zuerst.
static func nearest(plan: Array[Dictionary], point: Vector2, count: int) -> Array[int]:
	var order: Array[int] = []
	for i in plan.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return point.distance_squared_to(plan[a]["spot"]) < point.distance_squared_to(plan[b]["spot"]))
	return order.slice(0, clampi(count, 0, order.size()))
