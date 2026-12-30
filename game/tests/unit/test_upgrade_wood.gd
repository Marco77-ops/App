extends GutTest
## Unit-Tests dafür, dass Ausbauen auch Holz kostet (P5-08). Die Regeln stehen in docs/specs/ausbau-holz.md.

const TEST_SAVE := "user://unit_test_upgrade_wood_save.json"

var _real_save_path: String
## Die zweite Stufe des Sägewerks: Geld und Kiefern.
var _step: Dictionary = Balance.BUILDINGS["sawmill"]["levels"][0]


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()
	_build("sawmill", Vector3(30.0, 0.0, 30.0))


func after_all() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = _real_save_path
	GameState.new_game()


func _build(type: String, at: Vector3) -> Dictionary:
	GameState.money = Balance.BUILDINGS[type]["cost"]
	GameState.place_building(type, at, 0.0)
	return GameState.buildings[-1]


func _mill_step() -> Dictionary:
	return ShopModel.rows()[ShopModel.ROW_PRODUCTION]["steps"][1]


func test_upgrade_needs_the_right_wood() -> void:
	GameState.money = 99999
	Wood.add(GameState, "vehicle_load", _step["wood"], _step["wood_count"] - 1)
	Wood.add(GameState, "vehicle_load", "oak", 20)
	assert_false(GameState.upgrade_building(0))
	assert_eq(GameState.money, 99999, "Das Geld ist nicht weg")
	Wood.add(GameState, "vehicle_load", _step["wood"], 1)
	assert_true(GameState.upgrade_building(0))
	assert_eq(Wood.tally(GameState, "vehicle_load"), {"oak": 20}, "Andere Arten bleiben unberührt")


func test_hut_needs_wood_from_the_third_level() -> void:
	GameState.money = 99999
	GameState.upgrade_hut()
	assert_eq(GameState.hut_level, 1, "Die zweite Stufe kostet nur Geld")
	GameState.upgrade_hut()
	assert_eq(GameState.hut_level, 1)
	var step := GameState.next_hut_level()
	Wood.add(GameState, "carrying", step["wood"], step["wood_count"])
	GameState.upgrade_hut()
	assert_eq(GameState.hut_level, 2)
	assert_eq(GameState.carrying, 0)


func test_storage_pays_first_then_vehicle_sled_and_hands() -> void:
	var storage := _build("storage", Vector3(-30.0, 0.0, 30.0))
	var kind: String = _step["wood"]
	Wood.add(storage, "input", kind, _step["wood_count"] - 6)
	Wood.add(GameState, "vehicle_load", kind, 3)
	Wood.add(GameState, "sled_load", kind, 2)
	Wood.add(GameState, "carrying", kind, 3)
	assert_eq(GameState.logs_in_stock(kind), _step["wood_count"] + 2)
	GameState.money = _step["cost"]
	assert_true(GameState.upgrade_building(0))
	assert_eq([storage["input"], GameState.vehicle_load, GameState.sled_load, GameState.carrying], [0, 0, 0, 2])


func test_boards_and_logs_in_the_sawmill_do_not_count() -> void:
	Wood.add(GameState.buildings[0], "input", "pine", 40)
	Wood.add(GameState, "carrying_boards", "pine", 400)
	assert_eq(GameState.logs_in_stock("pine"), 0)


# --- Im Ring ---

func test_ring_keeps_the_wood_when_the_upgrade_can_be_bought() -> void:
	GameState.has_vehicle = true
	GameState.money = _step["cost"]
	Wood.add(GameState, "vehicle_load", _step["wood"], _step["wood_count"] + 4)
	Wood.add(GameState, "vehicle_load", "fir", 5)
	GameState.sell_vehicle_load()
	assert_eq(Wood.tally(GameState, "vehicle_load"), {_step["wood"]: _step["wood_count"]})
	assert_eq(GameState.money, _step["cost"] + 4 * 6 + 5 * 5)


func test_ring_counts_what_already_lies_in_the_storage() -> void:
	var storage := _build("storage", Vector3(-30.0, 0.0, 30.0))
	Wood.add(storage, "input", _step["wood"], _step["wood_count"] - 2)
	GameState.money = _step["cost"]
	Wood.add(GameState, "carrying", _step["wood"], 3)
	GameState.sell_carried()
	assert_eq(GameState.carrying, 2)


func test_money_from_the_rest_of_the_load_counts() -> void:
	GameState.money = _step["cost"] - 25
	Wood.add(GameState, "vehicle_load", _step["wood"], _step["wood_count"])
	Wood.add(GameState, "vehicle_load", "oak", 1)
	GameState.sell_vehicle_load()
	assert_eq(GameState.vehicle_load, _step["wood_count"])
	assert_eq(GameState.money, _step["cost"])


func test_ring_sells_everything_when_money_or_wood_is_missing() -> void:
	GameState.money = _step["cost"] - 1
	Wood.add(GameState, "vehicle_load", _step["wood"], _step["wood_count"])
	GameState.sell_vehicle_load()
	assert_eq(GameState.vehicle_load, 0, "Geld fehlt")
	GameState.money = _step["cost"]
	Wood.add(GameState, "carrying", _step["wood"], 3)
	GameState.sell_carried()
	assert_eq(GameState.carrying, 0, "Holz fehlt")


# --- LKW ---

func test_truck_leaves_the_wood_for_the_next_upgrade() -> void:
	var storage := _build("storage", Vector3(0.0, 0.0, 40.0))
	GameState.truck = TruckSim.create(Vector3(0.0, 0.0, 30.0), 0.0)
	var truck := GameState.truck
	truck["position"] = TruckSim.stop_position(truck, GameState.buildings)
	truck["driving"] = false
	Wood.add(storage, "input", "pine", 33)
	Wood.add(storage, "input", "fir", 4)
	GameState.money = _step["cost"]
	for i in 40:
		if truck["driving"]:
			break
		GameState.tick_truck(Balance.TRUCK["load_seconds"], 0, false)
	assert_eq(Wood.tally(storage, "input"), {"pine": 30})
	assert_eq(Wood.tally(truck, "logs"), {"pine": 3, "fir": 4})


func test_same_kind_is_put_aside_only_once() -> void:
	_build("storage", Vector3(0.0, 0.0, 40.0))
	GameState.hut_level = 1
	GameState.money = _step["cost"] - 1
	assert_eq(GameState.wanted_wood(), {"birch": 20}, "Zurückgelegt wird erst, wenn das Geld da ist")
	GameState.money = 99999
	assert_eq(GameState.wanted_wood(), {"pine": 30, "birch": 20}, "Polter und Zentrale wollen beide 20 Birken")
	for building in GameState.buildings:
		building["level"] = Balance.BUILDINGS[building["type"]]["levels"].size()
	GameState.hut_level = 3
	assert_eq(GameState.wanted_wood(), {})


func test_put_aside_wood_never_fills_the_smallest_storage() -> void:
	var most := {}
	for levels: Array in [Balance.HUT_LEVELS, Balance.BUILDINGS["sawmill"]["levels"], Balance.BUILDINGS["storage"]["levels"]]:
		for step: Dictionary in levels:
			if step.has("wood"):
				assert_true(Balance.TREE_KINDS.has(step["wood"]))
				most[step["wood"]] = maxi(most.get(step["wood"], 0), step["wood_count"])
	var total := 0
	for kind: String in most:
		total += most[kind]
	assert_lt(total, Balance.BUILDINGS["storage"]["input_storage"])


# --- Laden und Ziel ---

func test_shop_shows_the_wood() -> void:
	GameState.money = _step["cost"]
	Wood.add(GameState, "vehicle_load", _step["wood"], 12)
	var step := _mill_step()
	assert_eq([step["wood"], step["wood_count"], step["wood_have"]], [_step["wood"], _step["wood_count"], 12])
	assert_eq(step["state"], ShopModel.State.POOR)
	var before := ShopModel.signature()
	Wood.add(GameState, "vehicle_load", _step["wood"], _step["wood_count"])
	assert_ne(ShopModel.signature(), before)
	assert_eq(_mill_step()["state"], ShopModel.State.BUY)


func test_goal_is_ready_only_with_the_wood() -> void:
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.carry_level = Balance.CARRY.size() - 1
	GameState.hut_level = Balance.HUT_LEVELS.size() - 1
	var goal := GoalModel.current(_step["cost"])
	assert_eq(goal["name"], "BUILDING_SAWMILL")
	assert_false(goal["ready"])
	assert_almost_eq(goal["progress"], 0.5, 0.01, "Geld ist da, Holz fehlt ganz")
	Wood.add(GameState, "vehicle_load", _step["wood"], _step["wood_count"])
	assert_true(GoalModel.current(_step["cost"])["ready"])
