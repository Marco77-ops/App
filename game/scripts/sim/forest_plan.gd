class_name ForestPlan
## Wo welcher Baum steht, ausgerechnet allein aus dem Startwert der Welt. Reine Rechnung ohne
## Szenen (siehe docs/ARCHITEKTUR.md): main.gd pflanzt danach, und alles, was wissen muss, wo
## Bäume stehen, fragt hier, ohne dass die Welt aufgebaut ist.
##
## Die Reihenfolge der Zufallszahlen darf sich nicht ändern. Spielstände merken sich gefällte
## Bäume nur als Nummer im Plan, ein anderer Plan hieße: andere Bäume sind weg. Mehr Bäume kommen
## deshalb immer ans Ende der Liste und nur außerhalb des Waldes, den es schon gab.


## Die Arten aus dem zuletzt gerechneten Plan samt Startwert. Den Plan neu zu rechnen dauert mehrere Bilder lang, und
## mitten im Spiel wird nur nach den Arten gefragt.
static var _last_seed := 0
static var _last_kinds: Array[String] = []


## Alle Bäume der Welt in der Reihenfolge, in der sie gepflanzt werden. Die Stelle in der Liste
## ist die Nummer des Baums. Je Baum: "spot" (Ort als Vector2 aus x und z), "size", "shape"
## (Zufallszahl, aus der die Ansicht eine Baumform wählt), "golden" und "kind" (Baumart aus Balance.TREE_KINDS).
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
	_choose_kinds(plan, world_seed)
	_last_seed = world_seed
	_last_kinds.clear()
	for tree in plan:
		_last_kinds.append(tree["kind"])
	return plan


## Gibt jedem Baum seine Art (docs/specs/baumarten.md). Eigener Zufall und erst nach dem Pflanzen, damit kein Baum
## deswegen woanders steht. Goldene Bäume bleiben Tannen, so heißen sie auch im Spiel.
static func _choose_kinds(plan: Array[Dictionary], world_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 3
	# Ein paar überlagerte Wellen, damit die Grenzen sich schlängeln: Richtung mal Dichte, dazu der Versatz.
	var waves: Array[Vector3] = []
	for length: float in [95.0, 60.0, 38.0]:
		var way := Vector2.from_angle(rng.randf() * TAU) * TAU / length
		waves.append(Vector3(way.x, way.y, rng.randf() * TAU))
	for tree in plan:
		# Je Baum immer gleich viele Zufallszahlen, sonst hinge die Art an den Bäumen davor.
		var blur := rng.randf_range(-Balance.KIND_BLUR, Balance.KIND_BLUR)
		var stray := rng.randf() < Balance.KIND_STRAYS
		var pick := rng.randf()
		if tree["golden"]:
			tree["kind"] = Wood.PLAIN
		elif stray:
			tree["kind"] = _stray_kind(pick)
		else:
			tree["kind"] = _area_kind(_depth(tree["spot"], waves) + blur)


## Abstand zur Mitte, im Quadrat gemessen wie die Welt, mit geschlängelter Grenze.
static func _depth(spot: Vector2, waves: Array[Vector3]) -> float:
	var wobble := 0.0
	for wave in waves:
		wobble += sin(spot.x * wave.x + spot.y * wave.y + wave.z)
	return maxf(absf(spot.x), absf(spot.y)) + wobble / waves.size() * Balance.KIND_WOBBLE


static func _area_kind(depth: float) -> String:
	var found := Wood.PLAIN
	for kind: String in Balance.TREE_KINDS:
		if depth >= Balance.TREE_KINDS[kind]["from"]:
			found = kind
	return found


## Eine Art nach Gewicht. "pick" liegt zwischen 0 und 1.
static func _stray_kind(pick: float) -> String:
	var total := 0.0
	for kind: String in Balance.TREE_KINDS:
		total += Balance.TREE_KINDS[kind]["stray"]
	var left := pick * total
	for kind: String in Balance.TREE_KINDS:
		left -= Balance.TREE_KINDS[kind]["stray"]
		if left < 0.0:
			return kind
	return Wood.PLAIN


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


## Wie viele Stämme je Baumart noch im Wald stehen.
static func standing(world_seed: int, felled: Array[int]) -> Dictionary:
	var gone := {}
	for index in felled:
		gone[index] = true
	var logs := {}
	if _last_seed != world_seed or _last_kinds.is_empty():
		trees(world_seed)
	for index in _last_kinds.size():
		if not gone.has(index):
			var kind := _last_kinds[index]
			logs[kind] = logs.get(kind, 0) + Balance.TREE_KINDS[kind]["logs"]
	return logs


## Die Nummern der Bäume, die einem Punkt am nächsten stehen, der nächste zuerst.
static func nearest(plan: Array[Dictionary], point: Vector2, count: int) -> Array[int]:
	var order: Array[int] = []
	for i in plan.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return point.distance_squared_to(plan[a]["spot"]) < point.distance_squared_to(plan[b]["spot"]))
	return order.slice(0, clampi(count, 0, order.size()))
