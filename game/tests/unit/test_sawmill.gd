extends GutTest
## Unit-Tests für Bauen, Sägen und Bretter. Die Regeln stehen in docs/specs/saegewerk.md.

const TEST_SAVE := "user://unit_test_sawmill_save.json"
const SPOT := Vector3(30.0, 0.0, 30.0)

var _real_save_path: String
var _mill: Dictionary = Balance.BUILDINGS["sawmill"]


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


func _build() -> void:
	GameState.money = _mill["cost"]
	GameState.place_building("sawmill", SPOT, 0.0)


# --- Bauen ---

func test_building_costs_money_and_exists_afterwards() -> void:
	GameState.money = _mill["cost"] + 5
	assert_true(GameState.place_building("sawmill", SPOT, 1.0))
	assert_eq(GameState.money, 5)
	assert_eq(GameState.buildings.size(), 1)
	assert_true(GameState.has_building("sawmill"))


func test_building_needs_enough_money() -> void:
	GameState.money = _mill["cost"] - 1
	assert_false(GameState.place_building("sawmill", SPOT, 0.0))
	assert_eq(GameState.buildings.size(), 0)
	assert_eq(GameState.money, _mill["cost"] - 1)


func test_unknown_building_is_refused() -> void:
	GameState.money = 99999
	assert_false(GameState.place_building("gibt_es_nicht", SPOT, 0.0))
	assert_eq(GameState.money, 99999)


func test_spot_needs_distance_to_trees_buildings_and_hut() -> void:
	var trees: Array[Vector2] = [Vector2(40.0, 40.0)]
	var others: Array[Vector2] = [Vector2(-40.0, 0.0)]
	assert_true(FactorySim.spot_is_free(Vector2(20.0, 20.0), trees, others))
	assert_false(FactorySim.spot_is_free(Vector2(38.0, 40.0), trees, others), "zu nah am Baum")
	assert_false(FactorySim.spot_is_free(Vector2(-36.0, 0.0), trees, others), "zu nah am anderen Gebäude")
	assert_false(FactorySim.spot_is_free(Vector2(3.0, 3.0), trees, others), "zu nah an der Zentrale")
	assert_false(FactorySim.spot_is_free(Vector2(Balance.WORLD_SIZE, 0.0), trees, others), "außerhalb der Welt")


# --- Stämme abgeben ---

func test_deliver_moves_carried_logs_into_sawmill() -> void:
	_build()
	GameState.carrying = 3
	assert_eq(GameState.deliver_logs(0), 3)
	assert_eq(GameState.carrying, 0)
	assert_eq(GameState.buildings[0]["input"], 3)


func test_deliver_from_vehicle() -> void:
	_build()
	GameState.has_vehicle = true
	GameState.vehicle_load = 40
	assert_eq(GameState.deliver_logs(0, true), 40)
	assert_eq(GameState.vehicle_load, 0)
	assert_eq(GameState.buildings[0]["input"], 40)


func test_full_input_leaves_the_rest() -> void:
	_build()
	GameState.buildings[0]["input"] = _mill["input_storage"] - 1
	GameState.carrying = 3
	assert_eq(GameState.deliver_logs(0), 1)
	assert_eq(GameState.carrying, 2)


func test_deliver_to_missing_building_does_nothing() -> void:
	GameState.carrying = 3
	assert_eq(GameState.deliver_logs(5), 0)
	assert_eq(GameState.carrying, 3)


# --- Sägen ---

func test_sawing_takes_time_and_turns_logs_into_boards() -> void:
	_build()
	GameState.buildings[0]["input"] = 2
	GameState.tick_buildings(_mill["seconds"] * 0.5)
	assert_eq(GameState.buildings[0]["output"], 0, "nach halber Zeit ist noch nichts fertig")
	GameState.tick_buildings(_mill["seconds"] * 0.5)
	assert_eq(GameState.buildings[0]["output"], _mill["boards_out"])
	assert_eq(GameState.buildings[0]["input"], 1)


func test_long_step_saws_several_logs() -> void:
	_build()
	GameState.buildings[0]["input"] = 5
	GameState.tick_buildings(_mill["seconds"] * 3.0)
	assert_eq(GameState.buildings[0]["input"], 2)
	assert_eq(GameState.buildings[0]["output"], 3 * _mill["boards_out"])


func test_no_logs_means_no_progress() -> void:
	_build()
	GameState.tick_buildings(100.0)
	assert_eq(GameState.buildings[0]["output"], 0)
	assert_eq(GameState.buildings[0]["progress"], 0.0)


func test_full_output_stops_the_saw() -> void:
	_build()
	GameState.buildings[0]["input"] = 5
	GameState.buildings[0]["output"] = _mill["output_storage"]
	GameState.tick_buildings(100.0)
	assert_eq(GameState.buildings[0]["input"], 5)
	assert_eq(GameState.buildings[0]["output"], _mill["output_storage"])


# --- Bretter mitnehmen und verkaufen ---

func test_boards_take_a_quarter_of_a_log_slot() -> void:
	_build()
	GameState.buildings[0]["output"] = 100
	var free_slots := GameState.capacity()
	assert_eq(GameState.take_boards(0), free_slots * Balance.BOARDS_PER_SLOT)
	assert_eq(GameState.carrying_boards, free_slots * Balance.BOARDS_PER_SLOT)
	assert_false(GameState.add_log(), "mit Brettern voll beladen passt kein Stamm mehr")


func test_logs_and_boards_share_the_capacity() -> void:
	_build()
	GameState.buildings[0]["output"] = 100
	GameState.carrying = GameState.capacity() - 1
	assert_eq(GameState.take_boards(0), Balance.BOARDS_PER_SLOT)
	assert_eq(GameState.buildings[0]["output"], 100 - Balance.BOARDS_PER_SLOT)


func test_take_boards_onto_vehicle() -> void:
	_build()
	GameState.has_vehicle = true
	GameState.buildings[0]["output"] = 50
	assert_eq(GameState.take_boards(0, true), 50)
	assert_eq(GameState.vehicle_boards, 50)
	assert_eq(GameState.carrying_boards, 0)


func test_selling_boards_pays_board_price() -> void:
	GameState.carrying = 1
	GameState.carrying_boards = 8
	GameState.sell_carried()
	assert_eq(GameState.money, Balance.LOG_PRICE + 8 * Balance.BOARD_PRICE)
	assert_eq(GameState.carrying_boards, 0)


func test_selling_vehicle_boards() -> void:
	GameState.has_vehicle = true
	GameState.vehicle_boards = 20
	GameState.sell_vehicle_load()
	assert_eq(GameState.money, 20 * Balance.BOARD_PRICE)
	assert_eq(GameState.vehicle_boards, 0)


func test_loading_vehicle_takes_boards_too() -> void:
	GameState.has_vehicle = true
	GameState.carrying_boards = 12
	GameState.carrying = 2
	GameState.load_vehicle()
	assert_eq(GameState.vehicle_boards, 12)
	assert_eq(GameState.vehicle_load, 2)
	assert_eq(GameState.carrying_boards, 0)


func test_boards_are_worth_more_than_the_log() -> void:
	var as_boards: int = _mill["boards_out"] * Balance.BOARD_PRICE
	assert_gt(as_boards, int(Balance.LOG_PRICE * 1.5), "Sägen lohnt sich spürbar")


# --- Spielstand ---

func test_save_remembers_buildings_and_boards() -> void:
	_build()
	GameState.buildings[0]["input"] = 7
	GameState.buildings[0]["output"] = 12
	GameState.carrying_boards = 4
	GameState.save_game()
	GameState.new_game()
	assert_eq(GameState.buildings.size(), 0)
	assert_true(GameState.load_game())
	assert_eq(GameState.buildings.size(), 1)
	assert_eq(GameState.buildings[0]["type"], "sawmill")
	assert_eq(GameState.buildings[0]["input"], 7)
	assert_eq(GameState.buildings[0]["output"], 12)
	assert_almost_eq(GameState.building_position(0).x, SPOT.x, 0.001)
	assert_eq(GameState.carrying_boards, 4)


func test_broken_building_in_save_is_skipped() -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string('{"version": %d, "buildings": [{"type": "quatsch"}, 5, {"type": "sawmill", "position": [1, 0, 2], "input": 99999}]}' % GameState.SAVE_VERSION)
	file.close()
	assert_true(GameState.load_game())
	assert_eq(GameState.buildings.size(), 1)
	assert_eq(GameState.buildings[0]["input"], _mill["input_storage"])
