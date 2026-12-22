extends GutTest
## Unit-Tests für die Runde des Holz-LKW (P4-03). Die Regeln stehen in docs/specs/holz-lkw.md.

const TEST_SAVE := "user://unit_test_truck_save.json"
const POST := Vector3(40.0, 0.0, 40.0)
const MILL_SPOT := Vector3(-30.0, 0.0, 30.0)
const STEP := 0.05

var _real_save_path: String
var _numbers: Dictionary = Balance.TRUCK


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


func _buy() -> void:
	GameState.money = _numbers["cost"]
	GameState.place_loading_spot(POST, 0.0)


## Kauft den LKW und stellt ihn an einen Halt, ohne dass er erst hinfahren muss.
func _stand_at(stop: TruckSim.Stop, logs := 0, boards := 0) -> void:
	_buy()
	GameState.truck["stop"] = stop
	GameState.truck["driving"] = false
	GameState.truck["logs"] = logs
	GameState.truck["boards"] = boards


func _add_mill(input := 0, output := 0) -> Dictionary:
	GameState.money += Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", MILL_SPOT, 0.0)
	GameState.buildings[-1]["input"] = input
	GameState.buildings[-1]["output"] = output
	return GameState.buildings[-1]


func _add_storage(logs: int, distance := 12.0) -> Dictionary:
	GameState.money += Balance.BUILDINGS["storage"]["cost"]
	GameState.place_building("storage", TruckSim.bay(POST, 0.0) + Vector3(distance, 0.0, 0.0), 0.0)
	GameState.buildings[-1]["input"] = logs
	return GameState.buildings[-1]


## Lässt Zeit vergehen. Fährt der LKW, bekommt er wie in der Welt eine Strecke, hier ohne Hindernisse.
## Hört früher auf, sobald "until" zutrifft, und gibt die vergangenen Sekunden zurück.
func _run(seconds: float, until := Callable(), mill_works := false, lying := 0) -> float:
	var passed := 0.0
	while passed < seconds:
		if until.is_valid() and until.call():
			break
		var truck := GameState.truck
		if truck["driving"] and truck["route"].is_empty():
			var goal := TruckSim.stop_position(truck, GameState.buildings)
			truck["route"] = TruckRoute.plan(TruckSim.flat(truck["position"]), TruckSim.flat(goal), [])
		for event: TruckSim.Event in GameState.tick_truck(STEP, lying, false):
			if event == TruckSim.Event.LOADED_GROUND:
				lying -= 1
		if mill_works:
			GameState.tick_buildings(STEP)
		passed += STEP
	return passed


func _drives_to(stop: TruckSim.Stop) -> Callable:
	return func() -> bool: return GameState.truck["driving"] and GameState.truck["stop"] == stop


# --- Kaufen und Versetzen ---

func test_placing_the_sign_costs_the_price_once() -> void:
	assert_false(GameState.has_truck())
	_buy()
	assert_true(GameState.has_truck())
	assert_eq(GameState.money, 0)


func test_without_money_nothing_happens() -> void:
	GameState.money = _numbers["cost"] - 1
	assert_false(GameState.place_loading_spot(POST, 0.0))
	assert_false(GameState.has_truck())
	assert_eq(GameState.money, _numbers["cost"] - 1)


func test_moving_the_sign_is_free_and_keeps_the_load() -> void:
	_stand_at(TruckSim.Stop.SIGN, 12)
	assert_true(GameState.place_loading_spot(-POST, 1.0))
	assert_eq(GameState.money, 0)
	assert_eq(GameState.truck["sign"], -POST)
	assert_eq(GameState.truck["logs"], 12)
	assert_true(GameState.truck["driving"], "Er fährt zum neuen Platz")


func test_moving_the_sign_does_not_interrupt_the_sawmill() -> void:
	_add_mill()
	_stand_at(TruckSim.Stop.MILL, 12)
	GameState.place_loading_spot(-POST, 1.0)
	assert_false(GameState.truck["driving"])
	assert_eq(GameState.truck["stop"], TruckSim.Stop.MILL)


func test_new_truck_drives_to_the_sign() -> void:
	_buy()
	assert_true(GameState.truck["driving"])
	assert_eq(GameState.truck["stop"], TruckSim.Stop.SIGN)
	_run(60.0, func() -> bool: return not GameState.truck["driving"])
	assert_lt(GameState.truck["position"].distance_to(TruckSim.bay(POST, 0.0)), 0.5)


func test_shop_offers_the_truck_after_the_forwarder() -> void:
	GameState.money = 100000
	assert_eq(ShopModel.rows()[ShopModel.ROW_TRANSPORT]["steps"][ShopModel.STEP_TRUCK]["state"], ShopModel.State.LOCKED)
	GameState.has_vehicle = true
	var step: Dictionary = ShopModel.rows()[ShopModel.ROW_TRANSPORT]["steps"][ShopModel.STEP_TRUCK]
	assert_eq(step["state"], ShopModel.State.BUY)
	assert_true(step["closes"])
	watch_signals(GameState)
	step["buy"].call()
	assert_signal_emitted_with_parameters(GameState, "build_requested", [TruckSim.BUILD_TYPE])
	_buy()
	assert_eq(ShopModel.rows()[ShopModel.ROW_TRANSPORT]["steps"][ShopModel.STEP_TRUCK]["state"], ShopModel.State.OWNED)


func test_sign_needs_distance_to_trees_buildings_and_hut() -> void:
	var none: Array[Vector2] = []
	assert_true(TruckSim.spot_is_free(POST, 0.0, none, none))
	assert_false(TruckSim.spot_is_free(Vector3(5.0, 0.0, 5.0), 0.0, none, none), "Zu nah an der Zentrale")
	assert_false(TruckSim.spot_is_free(Vector3(500.0, 0.0, 0.0), 0.0, none, none), "Außerhalb der Welt")
	var bay := TruckSim.flat(TruckSim.bay(POST, 0.0))
	assert_false(TruckSim.spot_is_free(POST, 0.0, [bay + Vector2(4.0, 0.0)] as Array[Vector2], none), "Baum im Ladeplatz")
	assert_false(TruckSim.spot_is_free(POST, 0.0, none, [bay + Vector2(8.0, 0.0)] as Array[Vector2]), "Gebäude zu nah")
	assert_true(TruckSim.spot_is_free(POST, 0.0, none, [bay + Vector2(10.0, 0.0)] as Array[Vector2]))


# --- Laden ---

func test_loads_from_the_storage_until_full_and_leaves() -> void:
	_add_mill()
	var storage := _add_storage(100)
	_stand_at(TruckSim.Stop.SIGN)
	var seconds := _run(120.0, _drives_to(TruckSim.Stop.MILL))
	assert_eq(GameState.truck["logs"], _numbers["logs"])
	assert_eq(storage["input"], 100 - _numbers["logs"])
	assert_almost_eq(seconds, _numbers["logs"] * _numbers["load_seconds"], 0.5)


func test_ground_comes_before_the_storage() -> void:
	var storage := _add_storage(100)
	_stand_at(TruckSim.Stop.SIGN)
	_run(_numbers["load_seconds"] * 3.0 + STEP, Callable(), false, 2)
	assert_eq(GameState.truck["logs"], 3)
	assert_eq(storage["input"], 99, "Zwei vom Boden, einer aus dem Polter")


func test_storage_out_of_reach_does_not_count() -> void:
	var storage := _add_storage(100, _numbers["storage_reach"] + 2.0)
	_stand_at(TruckSim.Stop.SIGN)
	_run(20.0)
	assert_eq(storage["input"], 100)
	assert_eq(GameState.truck["logs"], 0)
	assert_false(GameState.truck["driving"])


func test_waits_forever_when_there_is_nothing_at_all() -> void:
	_add_mill()
	_stand_at(TruckSim.Stop.SIGN)
	_run(60.0)
	assert_false(GameState.truck["driving"])
	assert_gt(GameState.truck["idle"], 50.0, "Die Wartezeit zählt für die Übersicht")


func test_leaves_half_empty_when_nothing_follows() -> void:
	_add_mill()
	_add_storage(5)
	_stand_at(TruckSim.Stop.SIGN)
	var seconds := _run(60.0, _drives_to(TruckSim.Stop.MILL))
	assert_eq(GameState.truck["logs"], 5)
	assert_almost_eq(seconds, 5 * _numbers["load_seconds"] + _numbers["patience"], 0.5)


func test_fetches_finished_boards_even_without_logs() -> void:
	_add_mill(0, 40)
	_stand_at(TruckSim.Stop.SIGN)
	_run(60.0, _drives_to(TruckSim.Stop.MILL))
	assert_true(GameState.truck["driving"])


# --- Sägewerk ---

func test_trades_logs_for_boards_and_drives_to_the_hut() -> void:
	var mill := _add_mill(0, 100)
	_stand_at(TruckSim.Stop.MILL, 60)
	_run(60.0, _drives_to(TruckSim.Stop.HUT))
	assert_eq(mill["input"], 60)
	assert_eq(mill["output"], 0)
	assert_eq(GameState.truck["logs"], 0)
	assert_eq(GameState.truck["boards"], 100)


func test_waits_at_a_full_sawmill_and_loses_nothing() -> void:
	var mill := _add_mill(60, 0)
	_stand_at(TruckSim.Stop.MILL, 10)
	_run(5.0)
	assert_eq(GameState.truck["logs"], 10)
	assert_eq(mill["input"], 60)
	assert_false(GameState.truck["driving"])
	assert_gt(GameState.truck["idle"], 4.0)
	_run(120.0, _drives_to(TruckSim.Stop.HUT), true)
	assert_eq(GameState.truck["logs"], 0)
	assert_eq(GameState.truck["boards"] + mill["output"], (70 - mill["input"]) * 4, "Jeder Stamm ist da oder zersägt")


func test_frees_a_sawmill_that_is_stuck_with_boards() -> void:
	var mill := _add_mill(60, 240)
	_stand_at(TruckSim.Stop.MILL, 60)
	_run(400.0, _drives_to(TruckSim.Stop.HUT), true)
	assert_eq(GameState.truck["boards"], _numbers["boards"])
	assert_eq(GameState.truck["logs"], 0)
	assert_eq(mill["input"], 60)


func test_never_gets_stuck_and_keeps_the_logs() -> void:
	var mill := _add_mill(60, 240)
	_stand_at(TruckSim.Stop.MILL, 20, _numbers["boards"])
	_run(10.0, _drives_to(TruckSim.Stop.HUT), true)
	assert_true(GameState.truck["driving"])
	assert_eq(GameState.truck["logs"], 20)
	assert_eq(mill["input"], 60)


# --- Zentrale ---

func test_sells_boards_with_the_price_of_the_hut() -> void:
	_add_mill()
	GameState.hut_level = 1
	_stand_at(TruckSim.Stop.HUT, 7, 240)
	watch_signals(GameState)
	_run(10.0, _drives_to(TruckSim.Stop.SIGN))
	var earned := roundi(240 * Balance.BOARD_PRICE * Balance.HUT_LEVELS[1]["price_factor"])
	assert_eq(GameState.money, earned)
	assert_signal_emitted_with_parameters(GameState, "payout", [earned, 240])
	assert_eq(GameState.truck["boards"], 0)
	assert_eq(GameState.truck["logs"], 7, "Stämme gehören ins Sägewerk")


func test_without_a_sawmill_he_sells_the_logs() -> void:
	_add_storage(60)
	_stand_at(TruckSim.Stop.SIGN)
	_run(60.0, _drives_to(TruckSim.Stop.HUT))
	assert_true(GameState.truck["driving"], "Ohne Sägewerk direkt zur Zentrale")
	_run(60.0, _drives_to(TruckSim.Stop.SIGN))
	assert_eq(GameState.money, 60 * Balance.LOG_PRICE)


func test_empty_truck_sells_nothing() -> void:
	_stand_at(TruckSim.Stop.HUT)
	watch_signals(GameState)
	_run(10.0, _drives_to(TruckSim.Stop.SIGN))
	assert_signal_not_emitted(GameState, "payout")
	assert_eq(GameState.money, 0)


# --- Fahren ---

func test_blocked_truck_stands_still() -> void:
	_buy()
	_run(4.0)
	var truck := GameState.truck
	for i in 40:
		GameState.tick_truck(STEP, 0, true)
	var at: Vector3 = truck["position"]
	for i in 40:
		GameState.tick_truck(STEP, 0, true)
	assert_eq(truck["position"], at)
	_run(60.0, func() -> bool: return not GameState.truck["driving"])
	assert_false(truck["driving"], "Danach fährt er weiter und kommt an")


func test_counts_how_long_someone_is_in_the_way() -> void:
	_buy()
	GameState.truck["route"] = PackedVector2Array([Vector2(40.0, 40.0)])
	for i in 40:
		GameState.tick_truck(STEP, 0, true)
	assert_almost_eq(GameState.truck["blocked"], 2.0, 0.01, "Zwei Sekunden im Weg")
	GameState.tick_truck(STEP, 0, false)
	assert_eq(GameState.truck["blocked"], 0.0, "Ist der Weg frei, fängt die Zeit von vorn an")


func test_knows_whether_the_route_leads_past_someone() -> void:
	_buy()
	var truck := GameState.truck
	truck["position"] = Vector3.ZERO
	truck["route"] = PackedVector2Array([Vector2(5.0, 0.0), Vector2(5.0, 50.0)])
	assert_true(TruckSim.route_hits(truck, Vector2(3.0, 0.5), 1.0, 10.0), "Steht auf der Strecke")
	assert_true(TruckSim.route_hits(truck, Vector2(5.5, 4.0), 1.0, 10.0), "Steht hinter der Ecke auf der Strecke")
	assert_false(TruckSim.route_hits(truck, Vector2(3.0, 3.0), 1.0, 10.0), "Steht weit genug daneben")
	assert_false(TruckSim.route_hits(truck, Vector2(5.0, 30.0), 1.0, 10.0), "Ist noch zu weit weg")


func test_one_round_takes_about_as_long_as_in_the_draft() -> void:
	_add_mill()
	_add_storage(200)
	_stand_at(TruckSim.Stop.SIGN)
	var seconds := _run(300.0, _drives_to(TruckSim.Stop.MILL))
	seconds += _run(300.0, _drives_to(TruckSim.Stop.SIGN))
	seconds += _run(300.0, func() -> bool: return not GameState.truck["driving"])
	gut.p("Eine Runde: %.0f s" % seconds)
	assert_between(seconds, 60.0, 90.0, "Der Entwurf nennt 70 bis 85 Sekunden")


func test_two_full_loads_turn_into_money() -> void:
	_add_mill()
	var storage := _add_storage(120)
	_stand_at(TruckSim.Stop.SIGN)
	GameState.money = 0
	_run(1200.0, func() -> bool: return GameState.money == 120 * 4 * Balance.BOARD_PRICE, true)
	assert_eq(GameState.money, 120 * 4 * Balance.BOARD_PRICE, "Kein Stamm und kein Brett bleibt liegen")
	assert_eq(storage["input"], 0)


# --- Spielstand ---

func test_save_and_load_keep_everything() -> void:
	_add_mill()
	_stand_at(TruckSim.Stop.SIGN, 33, 44)
	GameState.truck["stop"] = TruckSim.Stop.MILL
	GameState.truck["driving"] = true
	GameState.truck["position"] = Vector3(12.0, 0.0, 34.0)
	GameState.save_game()
	GameState.new_game()
	assert_false(GameState.has_truck(), "Neues Spiel, kein LKW")
	assert_true(GameState.load_game())
	var truck := GameState.truck
	assert_eq([truck["logs"], truck["boards"], truck["stop"], truck["driving"]], [33, 44, TruckSim.Stop.MILL, true])
	assert_eq(truck["position"], Vector3(12.0, 0.0, 34.0))
	assert_eq(truck["sign"], POST)
	assert_true(truck["route"].is_empty(), "Die Strecke wird neu gesucht")


func test_too_much_load_is_cut_to_the_limit() -> void:
	var truck := TruckSim.from_save({"sign": [1, 0, 2, 0], "position": [0, 0, 0, 0], "logs": 999, "boards": -5, "stop": 77})
	assert_eq([truck["logs"], truck["boards"], truck["stop"]], [_numbers["logs"], 0, TruckSim.Stop.HUT])


func test_broken_or_missing_entry_means_no_truck() -> void:
	assert_true(TruckSim.from_save({}).is_empty())
	assert_true(TruckSim.from_save({"logs": 5}).is_empty())
	assert_true(TruckSim.from_save("kaputt").is_empty())
	assert_true(TruckSim.from_save({"sign": ["a", 0, {}, 0]}).is_empty())
