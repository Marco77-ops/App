extends GutTest
## Unit-Tests für das, was Schreinerei und Fertighaus-Werk in der Welt tun (P5-01), soweit es ohne Fenster prüfbar ist.

const TEST_SAVE := "user://unit_test_goods_views_save.json"
const AT := Vector3(30.0, 0.0, 30.0)

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	_remove_save()
	GameState.new_game()


func after_all() -> void:
	_remove_save()
	GameState.save_path = _real_save_path


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _add(type: String, turn := 0.0) -> void:
	GameState.money = Balance.BUILDINGS[type]["cost"]
	assert_true(GameState.place_building(type, AT, turn))


func _show(node: Building) -> Building:
	node.index = GameState.buildings.size() - 1
	node.position = AT
	node.rotation.y = GameState.buildings[node.index]["rotation"]
	add_child_autofree(node)
	return node


func _rock(at: Vector3) -> Node3D:
	var rock := Node3D.new()
	rock.add_to_group("rock")
	add_child_autofree(rock)
	rock.global_position = at
	return rock


func test_nothing_sticks_out_of_the_yard() -> void:
	var stump := LowPoly.make_stump(AT + Vector3(1.0, 0.0, 4.0), 1.0)
	add_child(stump)
	var rock := _rock(AT + Vector3(0.0, 0.0, 12.0))
	var far := _rock(AT + Vector3(12.0, 0.0, 0.0))
	_add(HouseSim.WORKS)
	_show(HouseWorks.new())
	assert_true(stump.is_queued_for_deletion(), "Der Stumpf ragte sonst durch den Boden des Hauses")
	assert_false(rock.is_in_group("rock"), "Der Tieflader führe sonst durch den Felsen")
	assert_true(far.is_in_group("rock"), "Außerhalb bleibt alles, wie es war")


func test_the_cleared_ground_turns_with_the_building() -> void:
	var beside := _rock(AT + Vector3(12.0, 0.0, 0.0))
	var before := _rock(AT + Vector3(0.0, 0.0, 12.0))
	_add(HouseSim.WORKS, PI / 2.0)
	_show(HouseWorks.new())
	assert_false(beside.is_in_group("rock"), "Hier ist jetzt die Ausfahrt")
	assert_true(before.is_in_group("rock"))


func test_the_loader_drives_under_the_lifted_house_and_away() -> void:
	assert_false(LowLoader.is_there(0.0), "Das fertige Haus steht erst eine Weile da")
	var recipe: Dictionary = Balance.BUILDINGS[HouseSim.WORKS]
	assert_almost_eq(LowLoader.COMES, 1.0 - recipe["pickup_seconds"] / recipe["sell_seconds"], 0.001, "Regel und Bild passen zusammen")
	assert_almost_eq(LowLoader.lift(0.0), 0.0, 0.001)
	assert_almost_eq(LowLoader.shift(LowLoader.UNDER), 0.0, 0.001)
	assert_gt(LowLoader.lift(LowLoader.COMES + 0.12), LowLoader.DECK, "Er passt darunter, bevor er ankommt")
	assert_gt(LowLoader.shift(LowLoader.COMES + 0.12), 3.0)
	assert_almost_eq(LowLoader.lift(LowLoader.LOADED), LowLoader.DECK, 0.001)
	assert_almost_eq(LowLoader.shift(1.0), LowLoader.WAY, 0.001)


func test_buildings_stay_calm_while_another_save_is_loaded() -> void:
	# Kurz bevor die Welt neu aufgebaut wird, steht unter derselben Nummer schon ein Gebäude aus dem neuen Spielstand.
	var types := {"carpentry": Carpentry, HouseSim.WORKS: HouseWorks, "elf_hut": ElfHut, "storage": Storage, "sawmill": Sawmill}
	for type: String in types:
		for other: String in ["sawmill", "storage", "carpentry"]:
			GameState.new_game()
			_add(type)
			var node := _show(types[type].new())
			GameState.new_game()
			if other != type:
				_add(other)
			GameState.changed.emit()
			node.set("_near", true)
			node._physics_process(0.1)
			if node.has_method("_process"):
				node.call("_process", 0.1)
			assert_true(GameState.building_hint.is_empty(), "%s hat hier nichts mehr zu melden" % type)
			node.free()
