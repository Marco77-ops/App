extends GutTest
## Unit-Tests für das Tragen, Fahren und Verkaufen von Möbeln (P5-01). Die Regeln stehen in docs/specs/schreinerei.md.

const TEST_SAVE := "user://unit_test_cargo_save.json"
const SPOT := Vector3(30.0, 0.0, 30.0)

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
	assert_true(GameState.place_building(type, SPOT, 0.0))
	return GameState.buildings[-1]


func _hold(kind: String, count: int) -> void:
	Wood.add(GameState, "carrying_furniture", kind, count)


# --- Platz ---

func test_a_piece_takes_as_much_room_as_two_logs() -> void:
	_hold("fir", 1)
	assert_eq(GameState.carry_used(), 2)
	GameState.carrying = 1
	assert_eq(GameState.carry_used(), 3)
	assert_false(GameState.add_log(), "Die Hände sind voll")


func test_hands_take_one_piece_and_the_big_sled_fifteen() -> void:
	var building := _build("carpentry")
	building["output"] = 12
	assert_eq(GameState.take_furniture(0), 1)
	assert_eq(GameState.take_furniture(0), 0, "Ein Platz ist frei, ein Möbelstück braucht zwei")
	GameState.carry_level = 2
	building["output"] = 12
	assert_eq(GameState.take_furniture(0), 12)
	building["output"] = 12
	assert_eq(GameState.take_furniture(0), 2)
	assert_eq(GameState.carrying_furniture, 15)


func test_boards_and_furniture_share_the_room() -> void:
	var building := _build("sawmill")
	building["output"] = 240
	GameState.carry_level = 1
	_hold("oak", 4)
	assert_eq(GameState.take_boards(0), 8, "Zehn Plätze, acht davon belegt")
	assert_eq(GameState.carry_used(), 10)


# --- Bringen und holen ---

func test_furniture_leaves_the_carpentry_with_its_kind() -> void:
	var building := _build("carpentry")
	Wood.add(building, "output", "oak", 1)
	Wood.add(building, "output", "fir", 1)
	assert_eq(GameState.take_furniture(0), 1)
	assert_eq(Wood.tally(GameState, "carrying_furniture"), {"oak": 1})
	assert_eq(Wood.tally(building, "output"), {"fir": 1})


func test_only_the_carpentry_hands_out_furniture() -> void:
	var mill := _build("sawmill")
	mill["output"] = 40
	GameState.carry_level = 2
	assert_eq(GameState.take_furniture(0), 0)
	assert_eq(mill["output"], 40)


func test_the_carpentry_does_not_hand_out_its_furniture_as_boards() -> void:
	var building := _build("carpentry")
	building["output"] = 5
	building["input"] = 8
	assert_eq(GameState.take_boards(0), 0)
	assert_eq(GameState.take_logs(0), 0)
	assert_eq(building["output"], 5)


func test_carpentry_and_works_take_no_logs() -> void:
	for type: String in ["carpentry", "house_works"]:
		_build(type)
		GameState.carrying = 3
		assert_eq(GameState.deliver_logs(GameState.buildings.size() - 1), 0, type)
		assert_eq(GameState.carrying, 3)


func test_boards_go_into_the_carpentry_until_it_is_full() -> void:
	var building := _build("carpentry")
	building["input"] = 60
	GameState.carry_level = 1
	Wood.add(GameState, "carrying_boards", "birch", 10)
	assert_eq(GameState.deliver_goods(0), 4)
	assert_eq(GameState.carrying_boards, 6)
	assert_eq(Wood.tally(building, "input"), {"birch": 4, "fir": 60})


func test_the_carpentry_takes_no_furniture() -> void:
	_build("carpentry")
	_hold("fir", 1)
	assert_eq(GameState.deliver_goods(0), 0)
	assert_eq(GameState.carrying_furniture, 1)


func test_the_works_take_boards_and_furniture() -> void:
	var works := _build("house_works")
	works["furniture"] = 7
	GameState.carry_level = 2
	GameState.carrying_boards = 20
	_hold("oak", 3)
	assert_eq(GameState.deliver_goods(0), 21, "20 Bretter und das eine Möbelstück, für das Platz ist")
	assert_eq(works["input"], 20)
	assert_eq(Wood.tally(works, "furniture"), {"oak": 1, "fir": 7})
	assert_eq(GameState.carrying_furniture, 2)


func test_goods_come_from_the_vehicle_too() -> void:
	var works := _build("house_works")
	GameState.has_vehicle = true
	GameState.vehicle_boards = 30
	GameState.vehicle_furniture = 2
	assert_eq(GameState.deliver_goods(0, true), 32)
	assert_eq(works["input"], 30)
	assert_eq(works["furniture"], 2)
	assert_eq(GameState.vehicle_used(), 0)


func test_other_buildings_take_no_goods() -> void:
	_build("storage")
	GameState.carrying_boards = 4
	assert_eq(GameState.deliver_goods(0), 0)
	assert_eq(GameState.carrying_boards, 4)


# --- Schlitten und Rückewagen ---

func test_a_parked_sled_keeps_the_furniture() -> void:
	GameState.carry_level = 1
	_hold("birch", 3)
	assert_true(GameState.park_sled(Vector3.ZERO, 0.0))
	assert_eq(GameState.carrying_furniture, 0)
	assert_eq(GameState.sled_used(), 6)
	assert_true(GameState.take_sled())
	assert_eq(Wood.tally(GameState, "carrying_furniture"), {"birch": 3})


func test_furniture_in_hand_goes_onto_the_sled_or_stays() -> void:
	GameState.carry_level = 1
	GameState.carrying = 9
	GameState.park_sled(Vector3.ZERO, 0.0)
	_hold("fir", 1)
	assert_false(GameState.take_sled(), "Ein Platz ist frei, zwei wären nötig")
	assert_eq(GameState.carrying_furniture, 1)
	GameState.sled_load = 8
	assert_true(GameState.take_sled())
	assert_eq(GameState.carrying_furniture, 1)
	assert_eq(GameState.carrying, 8)


func test_furniture_goes_onto_the_vehicle() -> void:
	GameState.has_vehicle = true
	GameState.vehicle_load = 57
	GameState.carry_level = 1
	_hold("oak", 2)
	assert_eq(GameState.load_vehicle(), 1)
	assert_eq(Wood.tally(GameState, "vehicle_furniture"), {"oak": 1})
	assert_eq(GameState.vehicle_used(), 59)
	assert_false(GameState.crane_load() and GameState.crane_load(), "Danach passt noch genau ein Stamm")


# --- Verkaufen ---

func test_furniture_sells_at_its_price_times_the_centre_level() -> void:
	GameState.hut_level = 1
	_hold("oak", 1)
	_hold("fir", 1)
	GameState.sell_carried()
	assert_eq(GameState.money, roundi((240 + 48) * 1.2))
	assert_eq(GameState.carrying_furniture, 0)


func test_the_vehicle_sells_its_furniture() -> void:
	GameState.has_vehicle = true
	Wood.add(GameState, "vehicle_furniture", "pine", 2)
	GameState.sell_vehicle_load()
	assert_eq(GameState.money, 128)
	assert_eq(GameState.vehicle_used(), 0)


func test_sold_furniture_counts_for_the_order_with_its_boards() -> void:
	GameState.order = {"kind": "birch", "count": 10, "parts": 0}
	_hold("birch", 1)
	GameState.sell_carried()
	assert_eq(GameState.order["parts"], 8)


# --- Spielstand ---

func test_furniture_survives_saving_everywhere() -> void:
	GameState.has_vehicle = true
	GameState.carry_level = 1
	_hold("oak", 2)
	GameState.park_sled(Vector3(3.0, 0.0, 3.0), 0.0)
	_hold("birch", 1)
	Wood.add(GameState, "vehicle_furniture", "pine", 5)
	GameState.save_game()
	GameState.new_game()
	assert_eq(GameState.carrying_furniture + GameState.vehicle_furniture + GameState.sled_furniture, 0)
	assert_true(GameState.load_game())
	assert_eq(Wood.tally(GameState, "sled_furniture"), {"oak": 2})
	assert_eq(Wood.tally(GameState, "carrying_furniture"), {"birch": 1})
	assert_eq(Wood.tally(GameState, "vehicle_furniture"), {"pine": 5})
