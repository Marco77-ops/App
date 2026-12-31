extends GutTest
## Unit-Tests für die Abkürzungen zum Testen: Sicherungen, Geld, Tempo, fertige Spielstände.
## Die Regeln stehen in docs/specs/testabkuerzungen.md.

## Steht hier für den echten Spielstand des Spielers.
const REAL_SAVE := "user://unit_test_dev_real_save.json"
## Steht hier für die Datei, in die der Testmodus speichert.
const DEV_SAVE := "user://unit_test_dev_test_save.json"

var _real_save_path: String
var _dev_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path
	_dev_save_path = DevTools.test_save_path


func before_each() -> void:
	_remove_saves()
	DevTools.reset()
	DevTools.test_save_path = DEV_SAVE
	GameState.save_path = REAL_SAVE
	GameState.new_game()


func after_each() -> void:
	DevTools.reset()


func after_all() -> void:
	_remove_saves()
	GameState.new_game()
	GameState.save_path = _real_save_path
	DevTools.test_save_path = _dev_save_path


func _remove_saves() -> void:
	for path: String in [REAL_SAVE, DEV_SAVE]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _standing(felled: Array[int]) -> Array[Vector2]:
	var plan := ForestPlan.trees(DevTools.PRESET_SEED)
	var spots: Array[Vector2] = []
	for i in plan.size():
		if not felled.has(i):
			spots.append(plan[i]["spot"])
	return spots


# --- Sicherungen ---

func test_only_allowed_in_developer_builds() -> void:
	assert_false(DevTools.allowed(false), "Eine Fassung für Spieler hat keine Abkürzungen")
	assert_eq(DevTools.allowed(true), DevTools.ENABLED)


func test_test_mode_cannot_be_switched_on_where_it_is_not_allowed() -> void:
	assert_false(DevTools.toggle(false))
	assert_false(DevTools.active)


func test_toggle_switches_test_mode_on_and_off() -> void:
	assert_true(DevTools.toggle(true))
	assert_true(DevTools.active)
	assert_false(DevTools.toggle(true))
	assert_false(DevTools.active)


func test_without_test_mode_nothing_happens() -> void:
	assert_false(DevTools.give_money())
	assert_false(DevTools.toggle_fast_forward())
	assert_false(DevTools.load_preset(0))
	assert_eq(GameState.money, 0)
	assert_eq(Engine.time_scale, 1.0)
	assert_eq(GameState.save_path, REAL_SAVE, "Der Spielstand bleibt der echte")


func test_switching_test_mode_on_alone_keeps_the_real_save() -> void:
	DevTools.toggle(true)
	assert_eq(GameState.save_path, REAL_SAVE)
	assert_false(DevTools.saves_to_test_file())


func test_test_save_is_not_the_players_save() -> void:
	assert_ne(_dev_save_path, _real_save_path)
	assert_ne(_dev_save_path, "user://savegame.json")


# --- Der echte Spielstand bleibt heil ---

func test_first_shortcut_moves_saving_to_the_test_file() -> void:
	GameState.money = 77
	GameState.save_game()
	DevTools.toggle(true)
	DevTools.give_money()
	assert_true(DevTools.saves_to_test_file())
	GameState.save_game()
	assert_eq(int(SaveFile.read(REAL_SAVE)["money"]), 77, "Der echte Spielstand kennt das geschenkte Geld nicht")
	assert_eq(int(SaveFile.read(DEV_SAVE)["money"]), 77 + DevTools.MONEY_STEP)


func test_first_shortcut_asks_to_save_the_real_state_before() -> void:
	var paths: Array[String] = []
	var remember := func() -> void: paths.append(GameState.save_path)
	GameState.save_requested.connect(remember)
	DevTools.toggle(true)
	DevTools.give_money()
	DevTools.give_money()
	GameState.save_requested.disconnect(remember)
	assert_eq(paths, [REAL_SAVE] as Array[String], "Einmal, und zwar noch in den echten Spielstand")


func test_switching_test_mode_off_keeps_saving_to_the_test_file() -> void:
	DevTools.toggle(true)
	DevTools.give_money()
	DevTools.toggle(true)
	assert_true(DevTools.saves_to_test_file(), "Was einmal geschummelt ist, landet nie im echten Spielstand")


# --- Geld und Tempo ---

func test_give_money_adds_one_step() -> void:
	DevTools.toggle(true)
	watch_signals(GameState)
	assert_true(DevTools.give_money())
	assert_eq(GameState.money, DevTools.MONEY_STEP)
	assert_signal_emitted(GameState, "changed")


func test_give_trinket_adds_the_next_missing_piece() -> void:
	assert_false(DevTools.give_trinket(), "Ohne Testmodus passiert nichts")
	DevTools.toggle(true)
	GameState.trinkets.assign(["straw_star"])
	watch_signals(GameState)
	assert_true(DevTools.give_trinket())
	assert_eq(GameState.trinkets, ["straw_star", "ball"] as Array[String])
	assert_signal_emitted_with_parameters(GameState, "trinket_found", ["ball"])
	assert_true(DevTools.saves_to_test_file(), "Geschenktes landet nie im echten Spielstand")
	for i in 10:
		DevTools.give_trinket()
	assert_true(GameState.has_gold_file())
	assert_false(DevTools.give_trinket(), "Mehr gibt es nicht")


func test_fast_forward_switches_speed_on_and_off() -> void:
	DevTools.toggle(true)
	assert_true(DevTools.toggle_fast_forward())
	assert_eq(Engine.time_scale, DevTools.FAST_FORWARD)
	assert_true(DevTools.fast)
	DevTools.toggle_fast_forward()
	assert_eq(Engine.time_scale, 1.0)
	assert_false(DevTools.fast)


func test_switching_test_mode_off_ends_fast_forward() -> void:
	DevTools.toggle(true)
	DevTools.toggle_fast_forward()
	DevTools.toggle(true)
	assert_eq(Engine.time_scale, 1.0)
	assert_false(DevTools.fast)


# --- Fertige Spielstände ---

func test_there_are_saves_for_five_hours() -> void:
	assert_eq(DevTools.PRESETS.size(), 5)


func test_preset_sets_the_state_it_describes() -> void:
	DevTools.toggle(true)
	for index in DevTools.PRESETS.size():
		var preset := DevTools.PRESETS[index]
		assert_true(DevTools.load_preset(index))
		assert_eq(GameState.money, preset["money"])
		assert_eq(GameState.tool_level, preset["tool_level"])
		assert_eq(GameState.carry_level, preset["carry_level"])
		assert_eq(GameState.hut_level, preset["hut_level"])
		assert_eq(GameState.has_vehicle, preset["vehicle"])
		assert_eq(GameState.felled.size(), preset["felled"])
		assert_eq(GameState.has_building("sawmill"), preset["sawmill_level"] >= 0)
		assert_eq(GameState.world_seed, DevTools.PRESET_SEED)
		assert_eq(GameState.player_position == GameState.START_POSITION, not preset.get("machines", false))
		assert_eq(GameState.machines.size(), 2 if preset.get("machines", false) else 0)


func test_preset_survives_saving_and_loading_unchanged() -> void:
	DevTools.toggle(true)
	for index in DevTools.PRESETS.size():
		DevTools.load_preset(index)
		var money := GameState.money
		var felled := GameState.felled.duplicate()
		var buildings := GameState.buildings.duplicate(true)
		GameState.new_game()
		assert_true(GameState.load_game(), "Der Spielstand liegt in der Testdatei")
		assert_eq(GameState.money, money)
		assert_eq(GameState.felled, felled)
		assert_eq(GameState.buildings, buildings, "Nichts wurde beim Laden begrenzt oder verworfen")
		assert_eq(GameState.tool_level, DevTools.PRESETS[index]["tool_level"])
		assert_eq(GameState.has_vehicle, DevTools.PRESETS[index]["vehicle"])


func test_preset_never_writes_the_real_save() -> void:
	DevTools.toggle(true)
	DevTools.load_preset(1)
	assert_false(FileAccess.file_exists(REAL_SAVE))
	assert_true(FileAccess.file_exists(DEV_SAVE))


func test_preset_fells_the_trees_around_the_hut() -> void:
	DevTools.toggle(true)
	var plan := ForestPlan.trees(DevTools.PRESET_SEED)
	for index in DevTools.PRESETS.size():
		DevTools.load_preset(index)
		var farthest_felled := 0.0
		for tree in GameState.felled:
			farthest_felled = maxf(farthest_felled, plan[tree]["spot"].length())
		for spot in _standing(GameState.felled):
			assert_true(spot.length() >= farthest_felled, "Kein stehender Baum mitten im Kahlschlag")


func test_sawmill_of_a_preset_stands_on_free_ground() -> void:
	DevTools.toggle(true)
	for index in DevTools.PRESETS.size():
		DevTools.load_preset(index)
		if not GameState.has_building("sawmill"):
			continue
		var at := GameState.building_position(0)
		assert_true(FactorySim.spot_is_free(Vector2(at.x, at.z), _standing(GameState.felled), []),
				"Das Sägewerk steht dort, wo man es auch selbst bauen dürfte")
		var recipe: Dictionary = Balance.BUILDINGS["sawmill"]
		assert_true(GameState.buildings[0]["level"] <= recipe["levels"].size())
		assert_true(GameState.buildings[0]["input"] <= recipe["input_storage"])
		assert_true(GameState.buildings[0]["output"] <= recipe["output_storage"])


func test_hour_two_is_further_than_hour_one() -> void:
	var one := DevTools.PRESETS[0]
	var two := DevTools.PRESETS[1]
	assert_gt(two["money"], one["money"])
	assert_gt(two["felled"], one["felled"])
	assert_lt(two["felled"], Balance.TREE_COUNT, "Es stehen noch Bäume zum Testen")
	assert_true(two["vehicle"] and two["sawmill_level"] >= 0)


func test_every_preset_has_a_fitting_place_on_the_ladder() -> void:
	DevTools.toggle(true)
	var places: Array[int] = []
	for index in DevTools.PRESETS.size():
		DevTools.load_preset(index)
		assert_eq(GameState.money, DevTools.PRESETS[index]["money"], "Ohne Prämie")
		places.append(GameState.career)
	assert_eq(places, [2, 3, 4, 4, 4])


func test_everything_in_hour_three_stands_on_free_ground() -> void:
	DevTools.toggle(true)
	DevTools.load_preset(2)
	_check_places()


func test_hour_four_has_the_whole_chain_with_wood_to_start() -> void:
	DevTools.toggle(true)
	DevTools.load_preset(3)
	_check_places()
	for type: String in ["storage", "sawmill", "carpentry", "house_works", "elf_hut"]:
		assert_true(GameState.has_building(type), type)
	assert_true(GameState.has_truck())
	var works := TruckSim.building_at(TruckSim.Stop.HOUSE_WORKS, GameState.buildings)
	assert_gt(works["used"], 0, "Ein Haus ist angefangen")


func test_hour_five_has_ropeways_that_touch_no_tree() -> void:
	DevTools.toggle(true)
	DevTools.load_preset(4)
	_check_places()
	assert_eq(RopewaySim.find("sawmill", GameState.buildings)["level"], Balance.BUILDINGS["sawmill"]["levels"].size())
	assert_gt(RopewaySim.find("storage", GameState.buildings)["input"], 200, "Es liegt genug zum Fahren bereit")
	for type: String in RopewaySim.NEXT:
		var from := RopewaySim.find(type, GameState.buildings)
		assert_true(from.has("rope"), type)
		var path := RopewaySim.points(from["rope"])
		assert_true(RopewayRoute.docks(from).any(func(dock: Vector2) -> bool: return dock.distance_to(path[0]) < 0.1), type)
		assert_true(RopewayRoute.docks(RopewaySim.target(from, GameState.buildings)).any(
				func(dock: Vector2) -> bool: return dock.distance_to(path[-1]) < 0.1), type)
	for tree in _standing(GameState.felled):
		assert_true(RopewaySim.is_clear(tree, GameState.buildings, 1.5), "Kein Baum unter dem Seil bei %s" % tree)


func _check_places() -> void:
	var standing := _standing(GameState.felled)
	for i in GameState.buildings.size():
		var others := GameState.buildings.duplicate()
		others.remove_at(i)
		assert_true(FactorySim.fits(GameState.buildings[i]["type"], GameState.building_position(i),
				GameState.buildings[i]["rotation"], standing, FactorySim.occupied(others)), GameState.buildings[i]["type"])
	assert_true(TruckSim.spot_is_free(GameState.truck["sign"], GameState.truck["turn"], standing, []))
	assert_false(TruckSim.storage_in_reach(TruckSim.bay(GameState.truck["sign"], GameState.truck["turn"]),
			GameState.buildings).is_empty(), "Der LKW kommt ans Polter")
	var trees := standing.filter(func(at: Vector2) -> bool:
		return Territory.contains(DevTools.FLAG_SPOT, Vector3(at.x, 0.0, at.y)))
	assert_gt(trees.size(), 15, "Im Revier gibt es Arbeit")
	for spot: Vector3 in [DevTools.HARVESTER_SPOT, DevTools.SKIDDER_SPOT, GameState.player_position]:
		for tree in standing:
			assert_gt(tree.distance_to(TruckSim.flat(spot)), 4.0)


func test_unknown_preset_does_nothing() -> void:
	DevTools.toggle(true)
	GameState.money = 5
	assert_false(DevTools.load_preset(-1))
	assert_false(DevTools.load_preset(DevTools.PRESETS.size()))
	assert_eq(GameState.money, 5)
	assert_eq(GameState.save_path, REAL_SAVE)


func test_preset_replaces_what_was_there_before() -> void:
	DevTools.toggle(true)
	DevTools.load_preset(1)
	GameState.carrying = 3
	DevTools.load_preset(0)
	assert_eq(GameState.carrying, 0)
	assert_false(GameState.has_vehicle)
	assert_true(GameState.buildings.is_empty())
