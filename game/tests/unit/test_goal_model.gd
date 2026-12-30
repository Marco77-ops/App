extends GutTest
## Unit-Tests für das nächste Ziel unter dem Kontostand (P3-10, docs/specs/belohnung.md).

const TEST_SAVE := "user://unit_test_goal_model_save.json"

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


func _buy_everything() -> void:
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.carry_level = Balance.CARRY.size() - 1
	GameState.hut_level = Balance.HUT_LEVELS.size() - 1
	GameState.has_vehicle = true
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", Vector3(30, 0, 30), 0.0)
	GameState.buildings[0]["level"] = Balance.BUILDINGS["sawmill"]["levels"].size()
	GameState.money = Balance.BUILDINGS["storage"]["cost"]
	GameState.place_building("storage", Vector3(-30, 0, 30), 0.0)
	GameState.buildings[1]["level"] = Balance.BUILDINGS["storage"]["levels"].size()
	GameState.money = Balance.TRUCK["cost"]
	GameState.place_loading_spot(Vector3(40, 0, -40), 0.0)
	for type: String in ["carpentry", "house_works"]:
		GameState.money = Balance.BUILDINGS[type]["cost"]
		GameState.place_building(type, Vector3(30, 0, -30), 0.0)
	for type: String in Balance.MACHINES:
		GameState.money = Balance.MACHINES[type]["cost"]
		GameState.buy_machine(type)
	for i: int in Balance.BUILDINGS["elf_hut"]["most"]:
		GameState.money = Balance.BUILDINGS["elf_hut"]["cost"]
		GameState.place_building("elf_hut", Vector3(-50, 0, -50 + i * 20), 0.0)


func test_first_goal_is_the_saw() -> void:
	var goal := GoalModel.current(0)
	assert_eq(goal["name"], "TOOL_SAW")
	assert_eq(goal["icon"], "handsaege")
	assert_eq(goal["cost"], Balance.TOOLS[1]["cost"])
	assert_false(goal["ready"])
	assert_eq(goal["progress"], 0.0)


func test_progress_is_money_by_cost() -> void:
	var cost: int = Balance.TOOLS[1]["cost"]
	assert_almost_eq(GoalModel.current(cost / 2)["progress"], 0.5, 0.01)


func test_ready_from_the_full_price() -> void:
	var cost: int = Balance.TOOLS[1]["cost"]
	assert_false(GoalModel.current(cost - 1)["ready"])
	var goal := GoalModel.current(cost)
	assert_true(goal["ready"])
	assert_eq(goal["progress"], 1.0)


func test_progress_never_above_one() -> void:
	assert_eq(GoalModel.current(1000000)["progress"], 1.0)


func test_after_the_saw_comes_the_sled() -> void:
	GameState.tool_level = 1
	var goal := GoalModel.current(0)
	assert_eq(goal["name"], "CARRY_SLED")
	assert_eq(goal["cost"], Balance.CARRY[1]["cost"])


func test_cheapest_next_step_across_all_rows() -> void:
	GameState.tool_level = 1
	GameState.carry_level = 1
	var cheapest: int = [
		Balance.TOOLS[2]["cost"], Balance.CARRY[2]["cost"], Balance.VEHICLE["cost"],
		Balance.BUILDINGS["sawmill"]["cost"], Balance.HUT_LEVELS[1]["cost"],
	].min()
	assert_eq(GoalModel.current(0)["cost"], cheapest)
	assert_eq(GoalModel.current(0)["name"], "TOOL_AXE")


func test_upgrade_goal_carries_its_level() -> void:
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.carry_level = Balance.CARRY.size() - 1
	GameState.has_vehicle = true
	var goal := GoalModel.current(0)
	assert_eq(goal["name"], "BUILDING_HUT")
	assert_eq(goal["level"], 2)


func test_no_goal_when_everything_is_bought() -> void:
	_buy_everything()
	assert_true(GoalModel.current(0).is_empty())


func test_goal_does_not_depend_on_real_money() -> void:
	GameState.money = 5000
	assert_eq(GoalModel.current(0)["name"], "TOOL_SAW")
	assert_false(GoalModel.current(0)["ready"])


func test_became_ready_when_price_is_reached() -> void:
	var cost: int = Balance.TOOLS[1]["cost"]
	assert_true(GoalModel.became_ready(GoalModel.current(cost - 5), GoalModel.current(cost)))


func test_ready_is_celebrated_only_once() -> void:
	var cost: int = Balance.TOOLS[1]["cost"]
	assert_false(GoalModel.became_ready(GoalModel.current(cost), GoalModel.current(cost + 15)))


func test_not_ready_is_never_celebrated() -> void:
	assert_false(GoalModel.became_ready(GoalModel.current(0), GoalModel.current(10)))


func test_next_goal_that_is_ready_at_once_is_celebrated() -> void:
	var before := GoalModel.current(1000)
	GameState.tool_level = 1
	var after := GoalModel.current(1000)
	assert_eq(after["name"], "CARRY_SLED")
	assert_true(GoalModel.became_ready(before, after))


func test_no_celebration_without_a_goal() -> void:
	var before := GoalModel.current(1000)
	_buy_everything()
	assert_false(GoalModel.became_ready(before, GoalModel.current(1000)))
