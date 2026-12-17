class_name ForestPlan
## Wo welcher Baum steht, ausgerechnet allein aus dem Startwert der Welt. Reine Rechnung ohne
## Szenen (siehe docs/ARCHITEKTUR.md): main.gd pflanzt danach, und alles, was wissen muss, wo
## Bäume stehen, fragt hier, ohne dass die Welt aufgebaut ist.
##
## Die Reihenfolge der Zufallszahlen darf sich nicht ändern. Spielstände merken sich gefällte
## Bäume nur als Nummer im Plan, ein anderer Plan hieße: andere Bäume sind weg.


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
	var half := Balance.WORLD_SIZE / 2.0
	var tries := 0
	while plan.size() < Balance.TREE_COUNT and tries < Balance.TREE_COUNT * 100:
		tries += 1
		var spot := Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
		if spot.length() < Balance.CLEARING_RADIUS:
			continue
		var free := true
		for other in plan:
			if spot.distance_to(other["spot"]) < Balance.MIN_TREE_DISTANCE:
				free = false
				break
		if not free:
			continue
		plan.append({
			"spot": spot,
			"size": rng.randf_range(0.8, 1.5),
			"shape": rng.randi(),
			"golden": gold_rng.randf() < Balance.GOLD_TREE_CHANCE,
		})
	return plan


## Die Nummern der Bäume, die einem Punkt am nächsten stehen, der nächste zuerst.
static func nearest(plan: Array[Dictionary], point: Vector2, count: int) -> Array[int]:
	var order: Array[int] = []
	for i in plan.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return point.distance_squared_to(plan[a]["spot"]) < point.distance_squared_to(plan[b]["spot"]))
	return order.slice(0, clampi(count, 0, order.size()))
