extends GutTest
## Unit-Tests dafür, was E an Schreinerei und Fertighaus-Werk tut und was dazu unten steht (P5-01).
## Die Regeln stehen in docs/specs/schreinerei.md.

const TEST_SAVE := "user://unit_test_goods_model_save.json"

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


func _build(type: String) -> Dictionary:
	GameState.money = Balance.BUILDINGS[type]["cost"]
	assert_true(GameState.place_building(type, Vector3(30.0, 0.0, 30.0), 0.0))
	return GameState.buildings[-1]


func _finish(works: Dictionary) -> void:
	works["used"] = 60
	works["fitted"] = 4


# --- Schreinerei ---

func test_boards_in_hand_go_in_first() -> void:
	var building := _build("carpentry")
	building["output"] = 2
	GameState.carrying_boards = 8
	assert_eq(GoodsModel.next_action(0, false), GoodsModel.Action.DELIVER)
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_DELIVER_BOARDS")
	assert_eq(GoodsModel.run(0, false), 8)
	assert_eq(building["input"], 8)


func test_without_boards_finished_furniture_comes_along() -> void:
	var building := _build("carpentry")
	building["output"] = 2
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_TAKE_FURNITURE")
	assert_eq(GoodsModel.run(0, false), 1)
	assert_eq(GameState.carrying_furniture, 1)


func test_one_free_place_is_too_little_for_furniture() -> void:
	var building := _build("carpentry")
	building["output"] = 2
	GameState.carrying = 2
	assert_eq(GoodsModel.next_action(0, false), GoodsModel.Action.NONE)
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_NO_ROOM_FURNITURE")


func test_a_parked_vehicle_loads_and_unloads() -> void:
	var building := _build("carpentry")
	GameState.has_vehicle = true
	GameState.vehicle_boards = 24
	building["output"] = 5
	assert_eq(GoodsModel.run(0, true), 24)
	assert_eq(GoodsModel.run(0, true), 5)
	assert_eq(GameState.vehicle_furniture, 5)


func test_the_hint_says_what_is_being_made() -> void:
	var building := _build("carpentry")
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_CARPENTRY_EMPTY")
	Wood.add(building, "input", "birch", 8)
	assert_string_contains(GoodsModel.hint(0, false), "Stuhl")
	assert_string_contains(GoodsModel.hint(0, false), "Birke")


# --- Fertighaus-Werk ---

func test_goods_go_into_the_works_before_anything_else() -> void:
	var works := _build("house_works")
	GameState.carrying_furniture = 1
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_DELIVER_GOODS")
	assert_eq(GoodsModel.run(0, false), 1)
	assert_eq(works["furniture"], 1)
	assert_false(works["kept"])


func test_e_keeps_a_growing_house_and_gives_it_back() -> void:
	var works := _build("house_works")
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_KEEP_HOUSE")
	GoodsModel.run(0, false)
	assert_true(works["kept"])
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_SELL_HOUSE")
	GoodsModel.run(0, false)
	assert_false(works["kept"])


func test_e_on_a_ready_house_starts_placing_it() -> void:
	var works := _build("house_works")
	_finish(works)
	watch_signals(GameState)
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_PLACE_HOUSE")
	GoodsModel.run(0, false)
	assert_true(works["kept"], "Wer abbricht, verliert es nicht")
	assert_signal_emitted_with_parameters(GameState, "build_requested", [HouseSim.HOUSE])
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_PLACE_HOUSE", "Nach dem Abbrechen geht es noch einmal")


func test_with_three_own_houses_there_is_nothing_to_keep() -> void:
	var works := _build("house_works")
	for i in 3:
		_finish(works)
		GameState.keep_house(0, true)
		GameState.place_house(Vector3(-30.0, 0.0, 30.0 + i * 14.0), 0.0)
	assert_eq(GoodsModel.next_action(0, false), GoodsModel.Action.NONE)
	assert_eq(GoodsModel.hint(0, false), "HUD_HINT_WORKS_LIMIT")
