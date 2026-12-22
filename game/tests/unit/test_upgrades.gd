extends GutTest
## Unit-Tests für die Ausbaustufen von Zentrale und Sägewerk (P3-07).

const TEST_SAVE := "user://unit_test_upgrades_save.json"

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()


func after_all() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = _real_save_path


func _build_mill() -> void:
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", Vector3(30, 0, 30), 0.0)


## Legt das Holz bereit, das diese Ausbaustufe kostet.
func _bring_wood(step: Dictionary) -> void:
	if step.has("wood"):
		Wood.add(GameState, "vehicle_load", step["wood"], step["wood_count"])


func test_hut_starts_without_bonus() -> void:
	assert_eq(GameState.hut_level, 0)
	assert_eq(GameState.price_factor(), 1.0)


func test_hut_upgrade_costs_money_and_raises_prices() -> void:
	var step: Dictionary = Balance.HUT_LEVELS[1]
	GameState.money = step["cost"]
	GameState.upgrade_hut()
	assert_eq(GameState.hut_level, 1)
	assert_eq(GameState.money, 0)
	GameState.carrying = 10
	GameState.sell_carried()
	assert_eq(GameState.money, roundi(10 * Balance.LOG_PRICE * step["price_factor"]))


func test_hut_upgrade_needs_money() -> void:
	GameState.money = Balance.HUT_LEVELS[1]["cost"] - 1
	GameState.upgrade_hut()
	assert_eq(GameState.hut_level, 0)


func test_hut_has_a_last_level() -> void:
	GameState.hut_level = Balance.HUT_LEVELS.size() - 1
	GameState.money = 999999
	GameState.upgrade_hut()
	assert_eq(GameState.hut_level, Balance.HUT_LEVELS.size() - 1)
	assert_eq(GameState.money, 999999)
	assert_true(GameState.next_hut_level().is_empty())


func test_each_hut_level_pays_better() -> void:
	for i in range(1, Balance.HUT_LEVELS.size()):
		assert_gt(Balance.HUT_LEVELS[i]["price_factor"], Balance.HUT_LEVELS[i - 1]["price_factor"])


func test_vehicle_load_gets_the_bonus_too() -> void:
	GameState.hut_level = 1
	GameState.has_vehicle = true
	GameState.vehicle_boards = 10
	GameState.sell_vehicle_load()
	assert_eq(GameState.money, roundi(10 * Balance.BOARD_PRICE * Balance.HUT_LEVELS[1]["price_factor"]))


func test_sawmill_upgrade_makes_it_faster() -> void:
	_build_mill()
	var levels: Array = Balance.BUILDINGS["sawmill"]["levels"]
	GameState.money = levels[0]["cost"]
	_bring_wood(levels[0])
	assert_true(GameState.upgrade_building(0))
	assert_eq(GameState.buildings[0]["level"], 1)
	assert_eq(GameState.money, 0)
	assert_lt(FactorySim.seconds_per_run(GameState.buildings[0]), Balance.BUILDINGS["sawmill"]["seconds"])
	GameState.buildings[0]["input"] = 1
	GameState.tick_buildings(levels[0]["seconds"])
	assert_eq(GameState.buildings[0]["output"], Balance.BUILDINGS["sawmill"]["boards_out"])


func test_sawmill_upgrade_needs_money_and_has_a_last_level() -> void:
	_build_mill()
	var levels: Array = Balance.BUILDINGS["sawmill"]["levels"]
	GameState.money = levels[0]["cost"] - 1
	_bring_wood(levels[0])
	assert_false(GameState.upgrade_building(0))
	GameState.buildings[0]["level"] = levels.size()
	GameState.money = 999999
	assert_false(GameState.upgrade_building(0))
	assert_eq(GameState.money, 999999)


func test_save_remembers_levels() -> void:
	_build_mill()
	GameState.buildings[0]["level"] = 2
	GameState.hut_level = 2
	GameState.save_game()
	GameState.new_game()
	assert_eq(GameState.hut_level, 0)
	assert_true(GameState.load_game())
	assert_eq(GameState.hut_level, 2)
	assert_eq(GameState.buildings[0]["level"], 2)


func test_gold_tree_chance_is_the_same_everywhere() -> void:
	assert_gt(Balance.GOLD_TREE_CHANCE, 0.0)
	assert_lt(Balance.GOLD_TREE_CHANCE, 0.1, "bleibt selten")
