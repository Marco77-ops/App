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
	var spots := PackedVector2Array()
	for i in plan.size():
		var spot: Vector2 = plan[i]["spot"]
		assert_true(spot.length() >= Balance.CLEARING_RADIUS, "Baum %d steht auf der Lichtung" % i)
		assert_true(absf(spot.x) <= half and absf(spot.y) <= half, "Baum %d steht außerhalb der Welt" % i)
		for other in spots:
			if spot.distance_squared_to(other) < Balance.MIN_TREE_DISTANCE * Balance.MIN_TREE_DISTANCE:
				too_close += 1
		spots.append(spot)
	assert_eq(too_close, 0, "Bäume halten den Mindestabstand")


## Diese Werte stammen aus dem Wald, wie ihn main.gd bis zum 17.12.2026 selbst gepflanzt hat.
## Schlägt der Test fehl, hat sich der Wald bestehender Spielstände verschoben.
func test_forest_of_old_saves_stays_the_same() -> void:
	var plan := ForestPlan.trees(SEED)
	_assert_tree(plan[1], Vector2(53.833466, -51.02038), 1.3640538, 2, false)
	_assert_tree(plan[2], Vector2(28.277588, -42.09019), 1.0245379, 0, false)
	_assert_tree(plan[6], Vector2(60.68486, -46.396122), 1.3164577, 2, true)


## Fingerabdruck der ersten 380 Bäume, genommen vom Wald vor P4-11. Ein einziger verschobener Baum ändert ihn.
func test_every_tree_of_the_old_forest_is_still_there() -> void:
	var before := {
		20261216: "c65fe4e8cbbc217fac72893d93cfaebb",
		20261217: "b6a2ffd52e2276ec90ad050e7b484301",
		7: "1f3e126882d618e593f24887ac599f15",
	}
	for world_seed: int in before:
		var plan := ForestPlan.trees(world_seed)
		var text := ""
		for i in 380:
			var tree := plan[i]
			text += "%.3f %.3f %.4f %d %s\n" % [tree["spot"].x, tree["spot"].y, tree["size"], tree["shape"], tree["golden"]]
		assert_eq(text.md5_text(), before[world_seed], "Welt %d" % world_seed)


func test_new_trees_stand_only_around_the_old_forest() -> void:
	# Innen darf nichts dazukommen: Dort hat der Spieler vielleicht schon gerodet und gebaut.
	var plan := ForestPlan.trees(SEED)
	var core := Balance.CORE_SIZE / 2.0
	var inside := 0
	for i in range(Balance.CORE_TREE_COUNT, plan.size()):
		var spot: Vector2 = plan[i]["spot"]
		if absf(spot.x) < core and absf(spot.y) < core:
			inside += 1
	assert_eq(inside, 0)


func test_forest_is_big_and_denser_outside() -> void:
	assert_eq(Balance.TREE_COUNT, 2000)
	var core := Balance.CORE_SIZE * Balance.CORE_SIZE
	var ring := Balance.WORLD_SIZE * Balance.WORLD_SIZE - core
	assert_gt((Balance.TREE_COUNT - Balance.CORE_TREE_COUNT) / ring, Balance.CORE_TREE_COUNT / core)


func test_gold_is_as_rare_outside_as_inside() -> void:
	var golden := 0
	for world_seed: int in [SEED, SEED + 1, 7]:
		for tree in ForestPlan.trees(world_seed).slice(Balance.CORE_TREE_COUNT):
			golden += int(tree["golden"])
	var expected := 3 * (Balance.TREE_COUNT - Balance.CORE_TREE_COUNT) * Balance.GOLD_TREE_CHANCE
	assert_between(float(golden), expected * 0.7, expected * 1.3)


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
