extends GutTest
## Unit-Tests für den Waldplan: Wo welcher Baum steht, ergibt sich allein aus dem Startwert der Welt.
## Wichtigste Regel: Der Plan darf sich nie still ändern, sonst stehen in alten Spielständen
## andere Bäume als die, die der Spieler gefällt hat.

const SEED := 20261216


func test_same_seed_gives_same_forest() -> void:
	assert_eq(ForestPlan.trees(SEED), ForestPlan.trees(SEED))


func test_other_seed_gives_other_forest() -> void:
	assert_ne(ForestPlan.trees(SEED)[0]["spot"], ForestPlan.trees(SEED + 1)[0]["spot"])


func test_plants_as_many_trees_as_balance_says() -> void:
	assert_eq(ForestPlan.trees(SEED).size(), Balance.TREE_COUNT)


func test_trees_keep_clearing_world_and_distance() -> void:
	var plan := ForestPlan.trees(SEED)
	var half := Balance.WORLD_SIZE / 2.0
	var too_close := 0
	for i in plan.size():
		var spot: Vector2 = plan[i]["spot"]
		assert_true(spot.length() >= Balance.CLEARING_RADIUS, "Baum %d steht auf der Lichtung" % i)
		assert_true(absf(spot.x) <= half and absf(spot.y) <= half, "Baum %d steht außerhalb der Welt" % i)
		for j in i:
			if spot.distance_to(plan[j]["spot"]) < Balance.MIN_TREE_DISTANCE:
				too_close += 1
	assert_eq(too_close, 0, "Bäume halten den Mindestabstand")


## Diese Werte stammen aus dem Wald, wie ihn main.gd bis zum 17.12.2026 selbst gepflanzt hat.
## Schlägt der Test fehl, hat sich der Wald bestehender Spielstände verschoben.
func test_forest_of_old_saves_stays_the_same() -> void:
	var plan := ForestPlan.trees(SEED)
	_assert_tree(plan[1], Vector2(53.833466, -51.02038), 1.3640538, 2, false)
	_assert_tree(plan[2], Vector2(28.277588, -42.09019), 1.0245379, 0, false)
	_assert_tree(plan[6], Vector2(60.68486, -46.396122), 1.3164577, 2, true)
	var golden := 0
	for entry in plan:
		if entry["golden"]:
			golden += 1
	assert_eq(golden, 8)


func test_nearest_gives_closest_trees_first() -> void:
	var plan := ForestPlan.trees(SEED)
	var point := Vector2(20.0, -5.0)
	var picked := ForestPlan.nearest(plan, point, 5)
	assert_eq(picked.size(), 5)
	var farthest_picked := 0.0
	for i in picked.size():
		var distance: float = point.distance_to(plan[picked[i]]["spot"])
		assert_true(distance >= farthest_picked, "Reihenfolge von nah nach fern")
		farthest_picked = distance
	for i in plan.size():
		if not picked.has(i):
			assert_true(point.distance_to(plan[i]["spot"]) >= farthest_picked, "Baum %d wäre näher gewesen" % i)


func test_nearest_never_gives_more_trees_than_there_are() -> void:
	var plan := ForestPlan.trees(SEED)
	assert_eq(ForestPlan.nearest(plan, Vector2.ZERO, plan.size() + 50).size(), plan.size())
	assert_eq(ForestPlan.nearest(plan, Vector2.ZERO, 0).size(), 0)
	assert_eq(ForestPlan.nearest(plan, Vector2.ZERO, -3).size(), 0)


func _assert_tree(entry: Dictionary, spot: Vector2, size: float, variant: int, golden: bool) -> void:
	assert_almost_eq(entry["spot"].x, spot.x, 0.001)
	assert_almost_eq(entry["spot"].y, spot.y, 0.001)
	assert_almost_eq(entry["size"], size, 0.0001)
	assert_eq(entry["shape"] % LowPoly.FIR_VARIANTS.size(), variant)
	assert_eq(entry["golden"], golden)
