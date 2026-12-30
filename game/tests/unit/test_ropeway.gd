extends GutTest
## Unit-Tests für die Seilbahn (P5-03): was sie trägt, was sie kostet, Bauen, Abreißen und Spielstand.
## Die Regeln stehen in docs/specs/foerderstrecken.md.

const TEST_SAVE := "user://unit_test_ropeway_save.json"
const SPOTS := {
	"storage": Vector3(-60.0, 0.0, 30.0), "sawmill": Vector3(-30.0, 0.0, 30.0),
	"carpentry": Vector3(-30.0, 0.0, -30.0), "house_works": Vector3(30.0, 0.0, -30.0),
}
const PATH: PackedVector2Array = [Vector2(0.0, 40.0), Vector2(18.0, 40.0)]
const STEP := 0.05

var _real_save_path: String
var _hooks: Dictionary = Balance.ROPEWAY["load"]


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


func _add(type: String) -> Dictionary:
	GameState.money += Balance.BUILDINGS[type]["cost"]
	assert_true(GameState.place_building(type, SPOTS[type], 0.0))
	return GameState.buildings[-1]


## Hängt eine Seilbahn von 18 Metern an dieses Gebäude, ohne nach dem Weg zu suchen.
func _rope(from: Dictionary) -> void:
	from["rope"] = RopewaySim.create(PATH)


## Lässt nur die Seilbahnen laufen, die Gebäude stehen still.
func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		GameState.tick_ropeways(STEP)


func _on_the_way(from: Dictionary) -> int:
	var sum := 0
	for load: Dictionary in from["rope"]["loads"]:
		sum += load["count"]
	return sum


# --- Was sie trägt ---

func test_it_brings_logs_from_the_pile_to_the_sawmill() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	pile["input"] = 10
	_rope(pile)
	_run(5.0)
	assert_eq(mill["input"], 0, "Der erste Haken ist noch unterwegs")
	assert_gt(_on_the_way(pile), 0)
	_run(30.0)
	assert_eq(pile["input"], 0)
	assert_eq(mill["input"], 10)
	assert_eq(_on_the_way(pile), 0)


func test_boards_go_to_the_carpentry() -> void:
	var mill := _add("sawmill")
	var shop := _add("carpentry")
	mill["output"] = 40
	_rope(mill)
	_run(40.0)
	assert_eq(mill["output"], 0)
	assert_eq(shop["input"], 40)


func test_furniture_goes_to_the_house_works() -> void:
	_add("sawmill")
	var shop := _add("carpentry")
	var works := _add("house_works")
	Wood.add(shop, "output", "oak", 3)
	_rope(shop)
	_run(40.0)
	assert_eq(shop["output"], 0)
	assert_eq(Wood.tally(works, "furniture"), {"oak": 3})


func test_other_pairs_do_not_exist() -> void:
	var pile := _add("storage")
	_add("carpentry")
	pile["input"] = 10
	assert_eq(RopewaySim.pair(0, 1, GameState.buildings), Vector2i(-1, -1))
	_rope(pile)
	_run(30.0)
	assert_eq(pile["input"], 10)


func test_the_pair_decides_the_direction_not_the_clicks() -> void:
	_add("sawmill")
	_add("storage")
	assert_eq(RopewaySim.pair(0, 1, GameState.buildings), Vector2i(1, 0))
	assert_eq(RopewaySim.pair(1, 0, GameState.buildings), Vector2i(1, 0))
	assert_eq(RopewaySim.pair(0, 0, GameState.buildings), Vector2i(-1, -1))


func test_it_carries_as_much_as_the_numbers_say() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	pile["input"] = 1000
	_rope(pile)
	var brought := 0
	_run(20.0)
	mill["input"] = 0
	for i in roundi(60.0 / STEP):
		GameState.tick_ropeways(STEP)
		brought += mill["input"]
		mill["input"] = 0
	var a_minute: float = 60.0 * Balance.ROPEWAY["speed"] / Balance.ROPEWAY["spacing"] * _hooks["logs"]
	assert_almost_eq(float(brought), a_minute, float(_hooks["logs"]))
	assert_gt(a_minute, 60.0 / Balance.BUILDINGS["sawmill"]["levels"][-1]["seconds"], "Mehr, als die schnellste Säge schafft")


func test_one_big_step_carries_as_much_as_many_small_ones() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	pile["input"] = 30
	_rope(pile)
	GameState.tick_ropeways(60.0)
	GameState.tick_ropeways(STEP)
	assert_eq(mill["input"], 30)


func test_it_takes_only_what_fits_and_counts_what_is_on_the_way() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	pile["input"] = 100
	mill["input"] = Balance.BUILDINGS["sawmill"]["input_storage"] - 4
	_rope(pile)
	_run(60.0)
	assert_eq(mill["input"], Balance.BUILDINGS["sawmill"]["input_storage"] as int)
	assert_eq(pile["input"], 96)
	assert_eq(_on_the_way(pile), 0)


func test_it_unloads_even_if_the_place_filled_up_meanwhile() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	var full: int = Balance.BUILDINGS["sawmill"]["input_storage"]
	pile["input"] = 3
	_rope(pile)
	_run(4.0)
	assert_eq(_on_the_way(pile), 3)
	mill["input"] = full
	_run(20.0)
	assert_eq(_on_the_way(pile), 0)
	assert_eq(mill["input"], full + 3)
	assert_eq(GameState.deliver_logs(1), 0, "Mehr passt danach nicht hinein")


func test_wood_keeps_its_kind_and_the_best_goes_first() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	Wood.add(pile, "input", "fir", 3)
	Wood.add(pile, "input", "oak", 2)
	_rope(pile)
	_run(2.5)
	assert_eq(Wood.tally(pile["rope"]["loads"][0], "count"), {"oak": 2, "fir": 1})
	_run(30.0)
	assert_eq(Wood.tally(mill, "input"), {"oak": 2, "fir": 3})


func test_wood_saved_for_an_upgrade_stays_in_the_pile() -> void:
	var pile := _add("storage")
	_add("sawmill")
	var step: Dictionary = Balance.BUILDINGS["sawmill"]["levels"][0]
	GameState.money = step["cost"]
	Wood.add(pile, "input", step["wood"], step["wood_count"] + 5)
	_rope(pile)
	_run(60.0)
	assert_eq(pile["input"], step["wood_count"] as int)


func test_the_house_gets_furniture_first_then_the_boards_it_lacks() -> void:
	var mill := _add("sawmill")
	var shop := _add("carpentry")
	var works := _add("house_works")
	shop["input"] = 64
	shop["output"] = 1
	works["input"] = 40
	_rope(mill)
	_rope(shop)
	_run(2.5)
	assert_eq(shop["rope"]["loads"][0]["good"], "furniture")
	_run(60.0)
	assert_eq(works["furniture"], 1)
	assert_eq(works["input"], HouseSim.total("boards"))
	assert_eq(shop["input"], 44)


func test_boards_for_the_house_need_a_rope_to_the_carpentry_too() -> void:
	_add("sawmill")
	var shop := _add("carpentry")
	var works := _add("house_works")
	shop["input"] = 64
	_rope(shop)
	_run(30.0)
	assert_eq(works["input"], 0)
	assert_false(RopewaySim.feeds(HouseSim.WORKS, "boards", GameState.buildings))
	assert_true(RopewaySim.feeds(HouseSim.WORKS, "furniture", GameState.buildings))


func test_without_goods_it_stands_still() -> void:
	var pile := _add("storage")
	_add("sawmill")
	_rope(pile)
	assert_false(RopewaySim.is_running(pile, GameState.buildings, {}))
	watch_signals(GameState)
	_run(10.0)
	assert_eq(pile["rope"]["gap"], 0.0)
	assert_signal_not_emitted(GameState, "changed")
	pile["input"] = 1
	assert_true(RopewaySim.is_running(pile, GameState.buildings, {}))


func test_the_whole_chain_builds_houses_without_a_truck() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	var shop := _add("carpentry")
	var works := _add("house_works")
	mill["level"] = 3
	for building: Dictionary in [pile, mill, shop]:
		_rope(building)
	pile["input"] = 120
	GameState.money = 0
	for i in roundi(240.0 / STEP):
		GameState.tick_ropeways(STEP)
		GameState.tick_buildings(STEP)
	assert_gt(GameState.money, 700, "Mindestens ein Haus ist verkauft")
	assert_gt(works["used"] + works["input"], 0, "Und das nächste wächst schon")


# --- Bauen und Abreißen ---

func test_it_costs_fifty_euros_a_metre() -> void:
	assert_eq(RopewaySim.price(PATH), 900)
	assert_eq(RopewaySim.price([Vector2.ZERO, Vector2(3.0, 4.0), Vector2(3.0, 14.4)] as PackedVector2Array), 750)


func test_building_takes_the_money_and_says_so() -> void:
	_add("storage")
	_add("sawmill")
	GameState.money = 900
	watch_signals(GameState)
	assert_true(GameState.build_ropeway(0, PATH))
	assert_eq(GameState.money, 0)
	assert_eq(RopewaySim.points(GameState.buildings[0]["rope"]), PATH)
	assert_signal_emitted(GameState, "ropeways_changed")
	assert_signal_emitted(GameState, "bought")


func test_it_is_not_built_without_money_target_or_way() -> void:
	_add("storage")
	GameState.money = 5000
	assert_false(GameState.build_ropeway(0, PATH), "Kein Sägewerk")
	_add("sawmill")
	assert_false(GameState.build_ropeway(0, PackedVector2Array()), "Kein Weg")
	GameState.money = 899
	assert_false(GameState.build_ropeway(0, PATH), "Zu wenig Geld")
	assert_false(GameState.build_ropeway(7, PATH), "Kein Gebäude")
	assert_eq(GameState.money, 899)
	assert_false(GameState.buildings[0].has("rope"))


func test_there_is_one_ropeway_for_each_link() -> void:
	_add("storage")
	_add("sawmill")
	GameState.money = 5000
	assert_true(GameState.build_ropeway(0, PATH))
	assert_false(GameState.build_ropeway(0, PATH))


func test_tearing_down_gives_back_money_and_goods() -> void:
	var pile := _add("storage")
	_add("sawmill")
	GameState.money = 900
	Wood.add(pile, "input", "birch", 12)
	GameState.build_ropeway(0, PATH)
	_run(5.0)
	assert_lt(pile["input"], 12)
	watch_signals(GameState)
	assert_true(GameState.remove_ropeway(0))
	assert_eq(GameState.money, 900)
	assert_eq(Wood.tally(pile, "input"), {"birch": 12})
	assert_false(pile.has("rope"))
	assert_signal_emitted(GameState, "ropeways_changed")
	assert_false(GameState.remove_ropeway(0), "Da ist keine mehr")


func test_tearing_down_puts_boards_and_furniture_back_where_they_were() -> void:
	var mill := _add("sawmill")
	var shop := _add("carpentry")
	_add("house_works")
	_rope(mill)
	_rope(shop)
	shop["output"] = 1
	shop["input"] = 30
	_run(5.0)
	assert_lt(shop["input"], 30)
	assert_eq(shop["output"], 0)
	GameState.remove_ropeway(1)
	assert_eq(shop["output"], 1)
	assert_eq(shop["input"], 30)


func test_masts_stand_at_both_ends_at_corners_and_in_between() -> void:
	var path: PackedVector2Array = [Vector2.ZERO, Vector2(30.0, 0.0), Vector2(30.0, 10.0)]
	var masts := RopewaySim.masts(path)
	for corner in path:
		assert_has(masts, corner)
	for i in masts.size() - 1:
		assert_lte(masts[i].distance_to(masts[i + 1]), float(Balance.ROPEWAY["mast_distance"]))
	assert_eq(masts.size(), 5)


func test_new_buildings_keep_away_from_it() -> void:
	var pile := _add("storage")
	_rope(pile)
	var near: float = Balance.ROPEWAY["building_distance"]
	assert_false(RopewaySim.is_clear(Vector2(9.0, 40.0 + near - 0.5), GameState.buildings, near))
	assert_true(RopewaySim.is_clear(Vector2(9.0, 40.0 + near + 0.5), GameState.buildings, near))


# --- Laden und Ausbau ---

func test_the_shop_offers_it_once_two_neighbours_stand() -> void:
	var step := func() -> Dictionary: return ShopModel.rows()[ShopModel.ROW_STORAGE]["steps"][-1]
	GameState.money = 1000
	assert_eq(step.call()["state"], ShopModel.State.LOCKED)
	_add("storage")
	assert_eq(step.call()["state"], ShopModel.State.LOCKED)
	_add("sawmill")
	GameState.money = 1000
	assert_eq(step.call()["state"], ShopModel.State.BUY)
	assert_true(step.call()["closes"])
	watch_signals(GameState)
	step.call()["buy"].call()
	assert_signal_emitted_with_parameters(GameState, "build_requested", [RopewaySim.BUILD_TYPE])
	GameState.money = 0
	assert_eq(step.call()["state"], ShopModel.State.POOR)


func test_with_a_ropeway_the_shop_stays_open_for_tearing_down() -> void:
	_add("storage")
	_add("sawmill")
	GameState.money = 900
	GameState.build_ropeway(0, PATH)
	assert_eq(GameState.money, 0)
	assert_eq(ShopModel.rows()[ShopModel.ROW_STORAGE]["steps"][-1]["state"], ShopModel.State.BUY)


func test_it_is_never_the_next_goal() -> void:
	_add("storage")
	_add("sawmill")
	GameState.has_vehicle = true
	GameState.buildings[0]["level"] = Balance.BUILDINGS["storage"]["levels"].size()
	assert_ne(GoalModel.current(100000)["name"], "BUILDING_ROPEWAY")


func test_the_fourth_sawmill_level_is_twice_as_fast() -> void:
	var levels: Array = Balance.BUILDINGS["sawmill"]["levels"]
	assert_eq(levels.size(), 3)
	assert_almost_eq(levels[2]["seconds"] * 2.0, levels[1]["seconds"], 0.001)
	assert_eq(levels[2]["cost"], 6000)
	assert_eq([levels[2]["wood"], levels[2]["wood_count"]], ["birch", 30])


# --- Übersicht ---

func test_a_full_building_with_a_ropeway_only_waits() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	pile["input"] = FactorySim.input_capacity(pile)
	mill["input"] = 5
	mill["output"] = Balance.BUILDINGS["sawmill"]["output_storage"]
	assert_false(FlowStatus.is_emptied(pile, {}))
	assert_false(FlowStatus.is_emptied(mill, {}))
	assert_eq(FlowStatus.problem(GameState.buildings, {})["title"], "HUD_ALERT_SAWMILL")
	_rope(pile)
	_rope(mill)
	assert_true(FlowStatus.is_emptied(pile, {}))
	assert_true(FlowStatus.is_emptied(mill, {}))
	assert_eq(FlowStatus.problem(GameState.buildings, {}), {})


# --- Spielstand ---

func test_the_save_keeps_the_ropeway_and_its_goods() -> void:
	var pile := _add("storage")
	_add("sawmill")
	GameState.money = 900
	Wood.add(pile, "input", "oak", 20)
	GameState.build_ropeway(0, PATH)
	_run(5.0)
	var before := GameState.buildings.duplicate(true)
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	assert_eq(RopewaySim.points(GameState.buildings[0]["rope"]), PATH)
	assert_eq(_on_the_way(GameState.buildings[0]), _on_the_way(before[0]))
	assert_eq(Wood.tally(GameState.buildings[0]["rope"]["loads"][0], "count"), {"oak": 3})
	assert_almost_eq(GameState.buildings[0]["rope"]["gap"], before[0]["rope"]["gap"] as float, 0.001)
	_run(60.0)
	assert_eq(Wood.tally(GameState.buildings[1], "input"), {"oak": 20})


func test_broken_ropeways_in_the_save_are_skipped() -> void:
	for broken: Variant in [
		7, {}, {"path": []}, {"path": [[1, 2]]}, {"path": [[1, 2], "x"]}, {"path": [[1, 2], [3]]},
		{"path": [[1, 2], [1, 2]]},
	]:
		assert_eq(RopewaySim.from_save(broken), {}, str(broken))
	var fine := RopewaySim.from_save({"path": [[0, 0], [10, 0]], "gap": 99, "loads": [
		{"good": "logs", "count": 2, "at": 5}, {"good": "gold", "count": 2, "at": 5}, {"good": "logs", "count": 500, "at": 900}, 3,
	]})
	assert_eq(fine["loads"].size(), 2)
	assert_eq(fine["loads"][1]["count"], _hooks["logs"] as int)
	assert_eq(fine["loads"][1]["at"], 10.0)
	assert_lte(fine["gap"], float(Balance.ROPEWAY["spacing"]))


func test_a_ropeway_without_a_target_is_dropped_on_loading() -> void:
	var pile := _add("storage")
	_rope(pile)
	pile["rope"]["loads"].append({"good": "logs", "count": 2, "at": 3.0})
	GameState.save_game()
	assert_true(GameState.load_game())
	assert_false(GameState.buildings[0].has("rope"))
	assert_eq(GameState.buildings[0]["input"], 2, "Was daran hing, liegt wieder im Polter")
