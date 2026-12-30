extends GutTest
## Unit-Tests für das Polter, das Lager als Puffer. Die Regeln stehen in docs/specs/lager.md.

const TEST_SAVE := "user://unit_test_storage_save.json"
const SPOT := Vector3(30.0, 0.0, 30.0)

var _real_save_path: String
var _recipe: Dictionary = Balance.BUILDINGS["storage"]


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


func _build(logs := 0, level := 0) -> void:
	GameState.money = _recipe["cost"]
	GameState.place_building("storage", SPOT, 0.0)
	GameState.buildings[0]["level"] = level
	GameState.buildings[0]["input"] = logs


func _stored() -> int:
	return GameState.buildings[0]["input"]


# --- Plätze und Ausbau ---

func test_places_per_level_are_the_chosen_ones() -> void:
	_build()
	var places: Array[int] = []
	for level in 3:
		GameState.buildings[0]["level"] = level
		places.append(FactorySim.input_capacity(GameState.buildings[0]))
	assert_eq(places, [120, 240, 480] as Array[int])


## Legt das Holz bereit, das diese Ausbaustufe kostet.
func _bring_wood(step: Dictionary) -> void:
	if step.has("wood"):
		Wood.add(GameState, "vehicle_load", step["wood"], step["wood_count"])


func test_sawmill_keeps_its_places_on_every_level() -> void:
	var mill := {"type": "sawmill", "input": 0, "output": 0, "progress": 0.0, "level": 2}
	assert_eq(FactorySim.input_capacity(mill), Balance.BUILDINGS["sawmill"]["input_storage"])


func test_upgrade_costs_money_and_makes_room_again() -> void:
	_build(120)
	GameState.carrying = 3
	assert_eq(GameState.deliver_logs(0), 0)
	GameState.money = _recipe["levels"][0]["cost"]
	_bring_wood(_recipe["levels"][0])
	assert_true(GameState.upgrade_building(0))
	assert_eq(GameState.money, 0)
	assert_false(FactorySim.is_full(GameState.buildings[0]))
	assert_eq(GameState.deliver_logs(0), 3)
	assert_eq(_stored(), 123)


# --- Ablegen ---

func test_deliver_fills_up_to_the_limit_and_loses_nothing() -> void:
	_build(118)
	GameState.carrying = 3
	assert_eq(GameState.deliver_logs(0), 2)
	assert_eq(_stored(), 120)
	assert_eq(GameState.carrying, 1)
	assert_true(FactorySim.is_full(GameState.buildings[0]))


func test_full_storage_takes_nothing_from_the_vehicle() -> void:
	_build(120)
	GameState.has_vehicle = true
	GameState.vehicle_load = 40
	assert_eq(GameState.deliver_logs(0, true), 0)
	assert_eq(GameState.vehicle_load, 40)
	assert_eq(_stored(), 120)


# --- Holen ---

func test_take_logs_up_to_free_hands() -> void:
	_build(50)
	assert_eq(GameState.take_logs(0), GameState.capacity())
	assert_eq(GameState.carrying, GameState.capacity())
	assert_eq(_stored(), 50 - GameState.capacity())


func test_take_logs_only_as_many_as_there_are() -> void:
	_build(2)
	assert_eq(GameState.take_logs(0), 2)
	assert_eq(_stored(), 0)
	assert_eq(GameState.take_logs(0), 0)


func test_take_logs_onto_vehicle_counts_boards() -> void:
	_build(100)
	GameState.has_vehicle = true
	GameState.vehicle_boards = 10 * Balance.BOARDS_PER_SLOT
	var room: int = Balance.VEHICLE["capacity"] - 10
	assert_eq(GameState.take_logs(0, true), room)
	assert_eq(GameState.vehicle_load, room)
	assert_eq(GameState.carrying, 0)


func test_take_logs_without_vehicle_or_building_does_nothing() -> void:
	_build(100)
	assert_eq(GameState.take_logs(0, true), 0)
	assert_eq(GameState.take_logs(5), 0)
	assert_eq(_stored(), 100)


func test_logs_and_boards_come_only_from_their_own_building() -> void:
	_build(100)
	assert_eq(GameState.take_boards(0), 0)
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", -SPOT, 0.0)
	GameState.buildings[1]["input"] = 10
	assert_eq(GameState.take_logs(1), 0)
	assert_eq(GameState.buildings[1]["input"], 10)


# --- Was E tut ---

func test_e_delivers_first_and_takes_when_nobody_has_logs() -> void:
	_build(10)
	GameState.carrying = 2
	assert_eq(StorageModel.next_action(0, false), StorageModel.Action.DELIVER)
	assert_eq(StorageModel.run(0, false), 2)
	assert_eq(_stored(), 12)
	assert_eq(StorageModel.next_action(0, false), StorageModel.Action.TAKE)
	assert_eq(StorageModel.run(0, false), 3)
	assert_eq(_stored(), 9)


func test_e_unloads_hands_and_vehicle_together_then_fills_the_vehicle() -> void:
	_build(50)
	GameState.has_vehicle = true
	GameState.vehicle_load = 30
	GameState.carrying = 3
	assert_eq(StorageModel.run(0, true), 33)
	assert_eq(_stored(), 83)
	assert_eq(StorageModel.run(0, true), Balance.VEHICLE["capacity"])
	assert_eq(GameState.vehicle_load, Balance.VEHICLE["capacity"])
	assert_eq(GameState.carrying, 0)


func test_vehicle_far_away_is_left_alone() -> void:
	_build(50)
	GameState.has_vehicle = true
	GameState.vehicle_load = 30
	assert_eq(StorageModel.run(0, false), 3)
	assert_eq(GameState.vehicle_load, 30)


func test_vehicle_full_of_boards_means_logs_go_into_the_hands() -> void:
	_build(50)
	GameState.has_vehicle = true
	GameState.vehicle_boards = Balance.VEHICLE["capacity"] * Balance.BOARDS_PER_SLOT
	assert_eq(StorageModel.run(0, true), GameState.capacity())
	assert_eq(GameState.carrying, GameState.capacity())


func test_full_storage_and_full_hands_do_nothing() -> void:
	_build(120)
	GameState.carrying = GameState.capacity()
	assert_eq(StorageModel.next_action(0, false), StorageModel.Action.NONE)
	assert_eq(StorageModel.run(0, false), 0)
	assert_eq(_stored(), 120)


func test_full_storage_still_fills_a_half_loaded_vehicle() -> void:
	_build(120)
	GameState.has_vehicle = true
	GameState.vehicle_load = 30
	assert_eq(StorageModel.run(0, true), 30)
	assert_eq(GameState.vehicle_load, 60)


func test_hint_says_what_e_does() -> void:
	_build()
	assert_eq(StorageModel.hint(0, false), "HUD_HINT_STORAGE_EMPTY")
	GameState.carrying = 3
	assert_eq(StorageModel.hint(0, false), "HUD_HINT_STORE")
	GameState.buildings[0]["input"] = 120
	assert_eq(StorageModel.hint(0, false), "HUD_HINT_STORAGE_FULL")
	GameState.carrying = 0
	assert_eq(StorageModel.hint(0, false), "HUD_HINT_TAKE_LOGS")


func test_hands_full_of_boards_leave_the_general_hint() -> void:
	_build(50)
	GameState.carrying_boards = GameState.capacity() * Balance.BOARDS_PER_SLOT
	assert_eq(StorageModel.hint(0, false), "")


# --- Zeit und Spielstand ---

func test_time_changes_nothing_in_the_storage() -> void:
	_build(50)
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", -SPOT, 0.0)
	GameState.buildings[1]["input"] = 1
	GameState.tick_buildings(100.0)
	assert_eq(_stored(), 50)
	assert_eq(GameState.buildings[0]["output"], 0)
	assert_eq(GameState.buildings[1]["output"], Balance.BUILDINGS["sawmill"]["boards_out"])


func test_save_remembers_content_and_level() -> void:
	_build(300, 2)
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	assert_eq(GameState.buildings[0]["type"], "storage")
	assert_eq(GameState.buildings[0]["level"], 2)
	assert_eq(_stored(), 300)


func test_too_many_logs_in_a_save_are_cut_to_the_places_of_the_level() -> void:
	_build(9999, 1)
	GameState.save_game()
	assert_true(GameState.load_game())
	assert_eq(_stored(), 240)


# --- Laden und nächstes Ziel ---

func _states() -> Array:
	# Hinter dem Polter steht in derselben Reihe die Seilbahn (test_ropeway.gd).
	return ShopModel.rows()[ShopModel.ROW_STORAGE]["steps"].slice(0, 1 + _recipe["levels"].size()).map(
			func(step: Dictionary) -> int: return step["state"])


func test_shop_builds_outside_and_then_upgrades() -> void:
	GameState.money = _recipe["cost"]
	var build: Dictionary = ShopModel.rows()[ShopModel.ROW_STORAGE]["steps"][0]
	assert_true(build["closes"])
	watch_signals(GameState)
	build["buy"].call()
	assert_signal_emitted_with_parameters(GameState, "build_requested", ["storage"])
	_build()
	GameState.money = _recipe["levels"][0]["cost"]
	_bring_wood(_recipe["levels"][0])
	assert_eq(_states(), [ShopModel.State.OWNED, ShopModel.State.BUY, ShopModel.State.LOCKED])
	ShopModel.rows()[ShopModel.ROW_STORAGE]["steps"][1]["buy"].call()
	assert_eq(GameState.buildings[0]["level"], 1)


func test_upgrades_hit_the_right_building_when_both_stand() -> void:
	_build()
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", -SPOT, 0.0)
	GameState.money = Balance.BUILDINGS["sawmill"]["levels"][0]["cost"]
	_bring_wood(Balance.BUILDINGS["sawmill"]["levels"][0])
	ShopModel.rows()[ShopModel.ROW_PRODUCTION]["steps"][1]["buy"].call()
	assert_eq(GameState.buildings[0]["level"], 0)
	assert_eq(GameState.buildings[1]["level"], 1)


func test_goal_suggests_the_storage_only_with_the_vehicle() -> void:
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.carry_level = Balance.CARRY.size() - 1
	GameState.hut_level = Balance.HUT_LEVELS.size() - 1
	assert_eq(GoalModel.current(0)["name"], "BUILDING_SAWMILL")
	GameState.has_vehicle = true
	assert_eq(GoalModel.current(0)["name"], "BUILDING_STORAGE")
