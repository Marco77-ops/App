extends GutTest
## Unit-Tests für die Sammelobjekte (P3-13, docs/specs/sammelobjekte.md): wo sie hängen, wann man sie findet, was im
## Spielstand steht und was das ganze Set bringt.

const TEST_SAVE := "user://unit_test_trinkets_save.json"
const SEEDS: Array[int] = [20261216, 20261217, 7, 99, 123456]

## Der Plan dauert, deshalb je Welt nur einmal.
var _plans := {}
var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path
	for world_seed in SEEDS:
		_plans[world_seed] = ForestPlan.trees(world_seed)


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()


func after_all() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = _real_save_path
	GameState.new_game()


## Nussknacker in Baum 5, Socke in Baum 8.
func _hang_two() -> void:
	GameState.register_trees(100, 100)
	GameState.register_trinkets({"nutcracker": 5, "sock": 8})


func _all_pieces() -> Array[String]:
	var all: Array[String] = []
	all.assign(Trinkets.PIECES.keys())
	return all


func _write_save(changes: Dictionary, without: Array[String] = []) -> void:
	GameState.save_game()
	var data := SaveFile.read(TEST_SAVE)
	data.merge(changes, true)
	for key in without:
		data.erase(key)
	SaveFile.write(TEST_SAVE, data)


# --- Wo sie hängen ---

func test_the_set_has_twelve_pieces() -> void:
	assert_eq(Trinkets.PIECES.size(), 12)


func test_same_world_hides_them_in_the_same_trees() -> void:
	assert_eq(Trinkets.place(_plans[7], 7), Trinkets.place(_plans[7], 7))
	assert_ne(Trinkets.place(_plans[7], 7), Trinkets.place(_plans[99], 99))


func test_every_piece_has_its_own_tree_and_none_is_golden() -> void:
	for world_seed in SEEDS:
		var trees := Trinkets.place(_plans[world_seed], world_seed)
		assert_eq(trees.keys().size(), 12)
		var used := {}
		for piece: String in trees:
			used[trees[piece]] = true
			assert_false(_plans[world_seed][trees[piece]]["golden"], "%s in Welt %d" % [piece, world_seed])
		assert_eq(used.size(), 12, "Zwölf verschiedene Bäume in Welt %d" % world_seed)


func test_the_ball_hangs_close_to_the_centre_in_a_fir() -> void:
	for world_seed in SEEDS:
		var tree: Dictionary = _plans[world_seed][Trinkets.place(_plans[world_seed], world_seed)["ball"]]
		assert_lt(tree["spot"].length(), 26.0, "Welt %d" % world_seed)
		assert_eq(tree["kind"], "fir")


func test_the_star_hangs_furthest_out() -> void:
	for world_seed in SEEDS:
		var trees := Trinkets.place(_plans[world_seed], world_seed)
		var furthest := ""
		var depth := 0.0
		for piece: String in trees:
			var spot: Vector2 = _plans[world_seed][trees[piece]]["spot"]
			var here := maxf(absf(spot.x), absf(spot.y))
			if here > depth:
				depth = here
				furthest = piece
		assert_eq(furthest, "star", "Welt %d" % world_seed)
		assert_gt(depth, 120.0)


func test_pieces_are_spread_out() -> void:
	for world_seed in SEEDS:
		var trees := Trinkets.place(_plans[world_seed], world_seed)
		var closest := INF
		for a: String in trees:
			for b: String in trees:
				if a != b:
					closest = minf(closest, _plans[world_seed][trees[a]]["spot"].distance_to(_plans[world_seed][trees[b]]["spot"]))
		assert_gt(closest, 20.0, "Welt %d" % world_seed)


func test_a_tiny_forest_is_no_problem() -> void:
	var few: Array[Dictionary] = []
	few.assign(_plans[7].slice(0, 5))
	var trees := Trinkets.place(few, 7)
	assert_lte(trees.size(), 5)
	assert_eq(Trinkets.place([] as Array[Dictionary], 7), {})


# --- Wo ein Stück im Schnee liegt ---

func test_a_piece_lies_next_to_the_stump_towards_the_centre() -> void:
	var spot := Trinkets.rest_spot(Vector2(30.0, 0.0), [] as Array[Vector3])
	assert_almost_eq(spot.distance_to(Vector2(30.0, 0.0)), Trinkets.BESIDE_STUMP, 0.01)
	assert_lt(spot.x, 30.0)


func test_a_piece_moves_out_from_under_a_building() -> void:
	var around: Array[Vector3] = [Vector3(28.0, 0.0, 6.0), Vector3(22.0, 0.0, 3.0)]
	var spot := Trinkets.rest_spot(Vector2(30.0, 0.0), around)
	for thing in around:
		assert_gt(spot.distance_to(Vector2(thing.x, thing.y)), thing.z, "Liegt frei")
	assert_lt(spot.distance_to(Vector2(30.0, 0.0)), 9.0, "Und nicht weiter weg als nötig")


# --- Finden ---

func test_a_piece_cannot_be_taken_from_a_standing_tree() -> void:
	_hang_two()
	assert_false(GameState.find_trinket("nutcracker"))
	assert_eq(GameState.trinkets, [] as Array[String])


func test_felling_the_tree_drops_the_piece() -> void:
	_hang_two()
	watch_signals(GameState)
	GameState.tree_felled(4)
	assert_signal_not_emitted(GameState, "trinket_dropped")
	GameState.tree_felled(5)
	assert_signal_emitted_with_parameters(GameState, "trinket_dropped", ["nutcracker"])
	GameState.tree_felled(5)
	assert_signal_emit_count(GameState, "trinket_dropped", 1)


func test_a_dropped_piece_can_be_found_once() -> void:
	_hang_two()
	GameState.tree_felled(5)
	watch_signals(GameState)
	assert_true(GameState.find_trinket("nutcracker"))
	assert_eq(GameState.trinkets, ["nutcracker"] as Array[String])
	assert_signal_emitted_with_parameters(GameState, "trinket_found", ["nutcracker"])
	assert_false(GameState.find_trinket("nutcracker"))
	assert_eq(GameState.trinkets.size(), 1)
	assert_signal_emit_count(GameState, "trinket_found", 1)


func test_unknown_pieces_are_not_found() -> void:
	_hang_two()
	assert_false(GameState.find_trinket("teapot"))
	assert_false(GameState.find_trinket("ball"), "Gibt es, hängt hier aber nirgends")


func test_finding_costs_no_room_and_no_money() -> void:
	_hang_two()
	GameState.tree_felled(5)
	var used := GameState.carry_used()
	GameState.find_trinket("nutcracker")
	assert_eq(GameState.carry_used(), used)
	assert_eq(GameState.money, 0)
	assert_eq(GameState.career, 0)


# --- Das ganze Set ---

func test_eleven_pieces_change_nothing() -> void:
	GameState.tool_level = 2
	GameState.trinkets = _all_pieces().slice(0, 11)
	assert_false(GameState.has_gold_file())
	assert_eq(GameState.current_tool()["name"], "TOOL_AXE")


func test_the_whole_set_brings_the_golden_file() -> void:
	GameState.tool_level = 3
	GameState.trinkets = _all_pieces()
	assert_true(GameState.has_gold_file())
	assert_eq(GameState.current_tool()["name"], "TOOL_GOLD_FILE")


func test_one_stroke_fells_every_kind_of_tree() -> void:
	for kind: String in Balance.TREE_KINDS:
		assert_gte(Balance.GOLD_FILE["damage"], Balance.TREE_KINDS[kind]["hp"], kind)


func test_bought_tools_still_count() -> void:
	GameState.tool_level = 3
	GameState.money = 1_000_000
	GameState.trinkets = _all_pieces()
	assert_true(GameState.machine_unlocked("harvester"))
	assert_eq(GameState.next_tool(), {})
	GameState.tool_level = 0
	assert_eq(GameState.next_tool()["name"], "TOOL_SAW", "Kaufen geht weiter, die Aufgaben brauchen es")


# --- Spielstand ---

func test_found_pieces_are_saved() -> void:
	_hang_two()
	GameState.tree_felled(5)
	GameState.find_trinket("nutcracker")
	GameState.save_game()
	GameState.new_game()
	assert_eq(GameState.trinkets, [] as Array[String], "Neues Spiel beginnt ohne Stücke")
	assert_true(GameState.load_game())
	assert_eq(GameState.trinkets, ["nutcracker"] as Array[String])


func test_old_saves_have_found_nothing() -> void:
	GameState.trinkets = _all_pieces()
	_write_save({}, ["trinkets"])
	assert_true(GameState.load_game())
	assert_eq(GameState.trinkets, [] as Array[String])


func test_broken_entries_fall_away() -> void:
	_write_save({"trinkets": ["sock", "teapot", 3, "sock", null, "bell"]})
	assert_true(GameState.load_game())
	assert_eq(GameState.trinkets, ["sock", "bell"] as Array[String])
	_write_save({"trinkets": "alles"})
	assert_true(GameState.load_game())
	assert_eq(GameState.trinkets, [] as Array[String])
