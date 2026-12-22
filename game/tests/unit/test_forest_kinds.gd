extends GutTest
## Unit-Tests dafür, welche Art wo steht (P5-05). Die Regeln stehen in docs/specs/baumarten.md.

const SEEDS: Array[int] = [20261216, 20261217, 7]


## Zählt die Arten aller Bäume, deren Abstand zur Mitte (wie bei den Gegenden gemessen) zwischen den Grenzen liegt.
func _count(world_seed: int, from: float, to: float) -> Dictionary:
	var found := {}
	for kind: String in Balance.TREE_KINDS:
		found[kind] = 0
	for tree in ForestPlan.trees(world_seed):
		var depth := maxf(absf(tree["spot"].x), absf(tree["spot"].y))
		if depth >= from and depth < to:
			found[tree["kind"]] += 1
	return found


## Von wo bis wo eine Gegend reicht.
func _area(kind: String) -> Vector2:
	var ids := Balance.TREE_KINDS.keys()
	var next := ids.find(kind) + 1
	var to: float = Balance.TREE_KINDS[ids[next]]["from"] if next < ids.size() else Balance.WORLD_SIZE
	return Vector2(Balance.TREE_KINDS[kind]["from"], to)


func test_same_seed_gives_same_kinds() -> void:
	assert_eq(ForestPlan.trees(7), ForestPlan.trees(7))


func test_every_tree_has_a_known_kind() -> void:
	for tree in ForestPlan.trees(SEEDS[0]):
		assert_true(Balance.TREE_KINDS.has(tree["kind"]))


func test_main_kind_leads_its_area_but_is_never_alone() -> void:
	for world_seed in SEEDS:
		for kind: String in Balance.TREE_KINDS:
			var area := _area(kind)
			var found := _count(world_seed, area.x, area.y)
			var total := 0
			for other: String in found:
				total += found[other]
				if other != kind:
					assert_gt(found[kind], found[other], "Welt %d: mehr %s als %s" % [world_seed, kind, other])
					assert_gt(found[other], 0, "Welt %d: auch %s bei %s" % [world_seed, other, kind])
			assert_between(float(found[kind]) / total, 0.45, 0.93, "Welt %d: Anteil %s %s" % [world_seed, kind, found])


func test_borders_are_soft() -> void:
	# Direkt an der Grenze sind beide Nachbarn gut vertreten.
	var ids := Balance.TREE_KINDS.keys()
	for i in range(1, ids.size()):
		var border: float = Balance.TREE_KINDS[ids[i]]["from"]
		var share := 0.0
		var total := 0.0
		for world_seed in SEEDS:
			var found := _count(world_seed, border - 4.0, border + 4.0)
			for kind: String in found:
				total += found[kind]
			share += minf(found[ids[i - 1]], found[ids[i]])
		assert_gt(share / total, 0.2, "Grenze zwischen %s und %s" % [ids[i - 1], ids[i]])


func test_trees_get_more_valuable_outwards() -> void:
	for world_seed in SEEDS:
		var before := 0.0
		for kind: String in Balance.TREE_KINDS:
			var area := _area(kind)
			var found := _count(world_seed, area.x, area.y)
			var worth := 0.0
			var total := 0
			for other: String in found:
				worth += found[other] * Balance.TREE_KINDS[other]["logs"] * Balance.TREE_KINDS[other]["log_price"]
				total += found[other]
			assert_gt(worth / total, before)
			before = worth / total


func test_oaks_are_rare_around_the_centre() -> void:
	for world_seed in SEEDS:
		assert_between(_count(world_seed, 0.0, 60.0)["oak"], 0, 12)


func test_golden_trees_are_always_firs() -> void:
	for tree in ForestPlan.trees(SEEDS[0]):
		if tree["golden"]:
			assert_eq(tree["kind"], "fir")


func test_each_kind_has_a_name_and_models() -> void:
	for kind: String in Balance.TREE_KINDS:
		assert_ne(tr(Balance.TREE_KINDS[kind]["name"]), Balance.TREE_KINDS[kind]["name"])
		assert_gt(LowPoly.variants(kind), 0)
		for i in LowPoly.variants(kind):
			assert_gt(LowPoly.tree(kind, i).get_faces().size(), 0)


func test_firs_keep_their_old_numbers() -> void:
	var fir: Dictionary = Balance.TREE_KINDS["fir"]
	assert_eq([fir["hp"], fir["logs"], fir["log_price"], fir["board_price"]],
			[Balance.TREE_HP, Balance.LOGS_PER_TREE, Balance.LOG_PRICE, Balance.BOARD_PRICE])


func test_sawing_pays_for_every_kind() -> void:
	for kind: String in Balance.TREE_KINDS:
		var numbers: Dictionary = Balance.TREE_KINDS[kind]
		var sawn: int = Balance.BUILDINGS["sawmill"]["boards_out"] * numbers["board_price"]
		assert_between(float(sawn) / numbers["log_price"], 2.0, 3.0, kind)
