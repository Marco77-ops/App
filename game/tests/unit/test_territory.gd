extends GutTest
## Unit-Tests für Fahne und Revier (P4-01). Die Regeln stehen in docs/specs/elfen.md.

const TEST_SAVE := "user://unit_test_territory_save.json"
const HUT_AT := Vector3(40.0, 0.0, 30.0)

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()
	GameState.money = Balance.BUILDINGS["elf_hut"]["cost"]
	GameState.place_building("elf_hut", HUT_AT, PI / 2.0)


func after_all() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = _real_save_path
	GameState.new_game()


func _free(spot: Vector2, trees: Array[Vector2] = [], buildings: Array[Vector2] = []) -> bool:
	return Territory.spot_is_free(spot, trees, buildings)


func test_flag_starts_beside_its_hut() -> void:
	var at := GameState.flag_position(0)
	assert_between(at.distance_to(HUT_AT), 3.0, 7.0)
	assert_eq(at, Territory.default_flag(HUT_AT, PI / 2.0))


func test_moving_the_flag_is_free_and_needs_a_hut() -> void:
	GameState.money = 0
	assert_true(GameState.move_flag(0, Vector3(-20.0, 0.0, 50.0)))
	assert_eq(GameState.flag_position(0), Vector3(-20.0, 0.0, 50.0))
	assert_eq(GameState.money, 0)
	assert_false(GameState.move_flag(-1, Vector3.ZERO))
	assert_false(GameState.move_flag(7, Vector3.ZERO))
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", Vector3(-40.0, 0.0, 0.0), 0.0)
	assert_false(GameState.move_flag(1, Vector3.ZERO))


func test_flag_survives_saving_and_loading() -> void:
	GameState.move_flag(0, Vector3(-20.0, 0.0, 50.0))
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	assert_eq(GameState.flag_position(0), Vector3(-20.0, 0.0, 50.0))


func test_old_or_broken_save_puts_the_flag_at_the_hut() -> void:
	for broken: Variant in [null, [1.0], ["a", 0.0, "b"], "x"]:
		GameState.save_game()
		var data := SaveFile.read(TEST_SAVE)
		if broken == null:
			data["buildings"][0].erase("flag")
		else:
			data["buildings"][0]["flag"] = broken
		SaveFile.write(TEST_SAVE, data)
		assert_true(GameState.load_game())
		assert_eq(GameState.flag_position(0), Territory.default_flag(HUT_AT, PI / 2.0), str(broken))


func test_territory_is_a_circle_on_the_ground() -> void:
	var radius: float = Balance.ELF_WORK["radius"]
	assert_true(Territory.contains(HUT_AT, HUT_AT + Vector3(radius - 0.1, 5.0, 0.0)))
	assert_false(Territory.contains(HUT_AT, HUT_AT + Vector3(radius + 0.1, 0.0, 0.0)))
	assert_true(Territory.contains(HUT_AT, HUT_AT + Vector3(radius + 0.1, 0.0, 0.0), 1.0))


func test_flag_can_stand_deep_in_the_forest() -> void:
	assert_true(_free(Vector2(40.0, 40.0), [Vector2(42.0, 40.0), Vector2(38.0, 40.0)]))


func test_flag_needs_a_little_room() -> void:
	assert_false(_free(Vector2(40.0, 40.0), [Vector2(40.5, 40.0)]), "Im Baum")
	assert_false(_free(Vector2(40.0, 40.0), [], [Vector2(42.0, 40.0)]), "Im Gebäude")
	assert_false(_free(Vector2(3.0, 5.0)), "An der Zentrale")
	assert_false(_free(Vector2(Balance.WORLD_SIZE / 2.0 + 1.0, 0.0)), "Außerhalb der Welt")


func test_default_spot_is_a_valid_spot() -> void:
	var at := Territory.default_flag(HUT_AT, 1.0)
	assert_true(_free(Vector2(at.x, at.z), [], [Vector2(HUT_AT.x, HUT_AT.z)]))


func test_build_type_names_the_hut() -> void:
	assert_eq(Territory.hut_of(Territory.build_type(2)), 2)
	assert_eq(Territory.hut_of("sawmill"), -1)
	assert_eq(Territory.hut_of(TruckSim.BUILD_TYPE), -1)


func test_status_of_the_crews_is_not_saved_and_starts_empty() -> void:
	GameState.elf_status[0] = {"idle": true, "waiting": 0}
	GameState.save_game()
	assert_true(GameState.load_game())
	assert_true(GameState.elf_status.is_empty())
	GameState.elf_status[0] = {"idle": true, "waiting": 0}
	GameState.new_game()
	assert_true(GameState.elf_status.is_empty())


# --- Töne in der Ferne ---

func test_sounds_fade_with_distance() -> void:
	assert_eq(Sfx.fade_db(0.0), 0.0)
	assert_eq(Sfx.fade_db(9.0), 0.0, "Wo der Spieler selbst fällt, ändert sich nichts")
	assert_lt(Sfx.fade_db(30.0), Sfx.fade_db(15.0))
	assert_eq(Sfx.fade_db(Sfx.EARSHOT + 1.0), -INF)


# --- Wege ---

func test_walks_through_the_real_forest_without_touching_a_tree() -> void:
	for world_seed: int in [20261216, 20261217, 7]:
		var trees: Array[Vector3] = []
		for tree: Dictionary in ForestPlan.trees(world_seed):
			trees.append(Vector3(tree["spot"].x, tree["spot"].y, WalkMap.TREE_RADIUS))
		var to := Vector2(4.0, 4.0)
		var from := Vector2(trees[5].x, trees[5].y) + Vector2(ElfSim.REACH_TREE, 0.0)
		var route := WalkMap.path(from, to, WalkMap.grids(trees))
		assert_eq(route[0], from)
		assert_eq(route[-1], to)
		var nearest := INF
		for i in range(1, route.size() - 2):
			for tree in trees:
				var spot := Geometry2D.get_closest_point_to_segment(Vector2(tree.x, tree.y), route[i], route[i + 1])
				nearest = minf(nearest, spot.distance_to(Vector2(tree.x, tree.y)))
		assert_gt(nearest, 0.45, "Welt %d: Abstand zum nächsten Stamm" % world_seed)


func test_walks_straight_when_there_is_no_way() -> void:
	var wall: Array[Vector3] = []
	for i in 60:
		wall.append(Vector3(30.0 + cos(TAU * i / 60.0) * 20.0, sin(TAU * i / 60.0) * 20.0, 1.5))
	var route := WalkMap.path(Vector2(-30.0, 0.0), Vector2(30.0, 0.0), WalkMap.grids(wall))
	assert_eq(route, PackedVector2Array([Vector2(-30.0, 0.0), Vector2(30.0, 0.0)]))
