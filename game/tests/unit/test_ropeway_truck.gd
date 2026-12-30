extends GutTest
## Unit-Tests dafür, was der Holz-LKW neben einer Seilbahn macht (P5-03): das, was übrig ist.
## Die Regeln stehen in docs/specs/foerderstrecken.md, seine Runde ohne Seilbahn in test_truck.gd und test_goods_truck.gd.

const TEST_SAVE := "user://unit_test_ropeway_truck_save.json"
const POST := Vector3(40.0, 0.0, 40.0)
const SPOTS := {
	"storage": Vector3(52.0, 0.0, 44.0), "sawmill": Vector3(-30.0, 0.0, 30.0),
	"carpentry": Vector3(-30.0, 0.0, -10.0), "house_works": Vector3(30.0, 0.0, -30.0),
}
const PATH: PackedVector2Array = [Vector2(0.0, 40.0), Vector2(18.0, 40.0)]
const STEP := 0.05

var _real_save_path: String
var _stops: Array[int] = []
var _lying := 0


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	_remove_save()
	GameState.new_game()
	_stops.clear()
	_lying = 0


func after_all() -> void:
	_remove_save()
	GameState.save_path = _real_save_path


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _add(type: String, rope := false) -> Dictionary:
	GameState.money += Balance.BUILDINGS[type]["cost"]
	assert_true(GameState.place_building(type, SPOTS[type], 0.0))
	if rope:
		GameState.buildings[-1]["rope"] = RopewaySim.create(PATH)
	return GameState.buildings[-1]


func _truck(stop: TruckSim.Stop, boards := 0, furniture := 0) -> Dictionary:
	GameState.money += Balance.TRUCK["cost"]
	GameState.place_loading_spot(POST, 0.0)
	var truck := GameState.truck
	truck["stop"] = stop
	truck["driving"] = false
	truck["boards"] = boards
	truck["furniture"] = furniture
	truck["position"] = TruckSim.stop_position(truck, GameState.buildings)
	return truck


## Lässt nur den LKW fahren. Gebäude und Seilbahnen stehen still, damit man sieht, was er allein tut.
func _run(seconds: float, works := false) -> void:
	for i in roundi(seconds / STEP):
		var truck := GameState.truck
		if truck["driving"] and truck["route"].is_empty():
			var goal := TruckSim.stop_position(truck, GameState.buildings)
			truck["route"] = TruckRoute.plan(TruckSim.flat(truck["position"]), TruckSim.flat(goal), [])
		if GameState.tick_truck(STEP, _lying, false).has(TruckSim.Event.ARRIVED):
			_stops.append(truck["stop"])
		if works:
			GameState.tick_ropeways(STEP)
			GameState.tick_buildings(STEP)


func test_he_leaves_a_pile_with_a_ropeway_alone() -> void:
	var pile := _add("storage", true)
	_add("sawmill")
	pile["input"] = 100
	var truck := _truck(TruckSim.Stop.SIGN)
	_run(5.0)
	assert_eq(pile["input"], 100)
	assert_eq(truck["logs"], 0)


func test_after_the_centre_he_goes_back_to_the_sawmill() -> void:
	_add("storage", true)
	_add("sawmill")
	_truck(TruckSim.Stop.HUT, 40)
	_run(40.0)
	assert_eq(_stops, [TruckSim.Stop.MILL] as Array[int])


func test_logs_on_the_ground_still_bring_him_to_the_loading_spot() -> void:
	_add("storage", true)
	_add("sawmill")
	_truck(TruckSim.Stop.HUT, 40)
	_lying = 5
	_run(40.0)
	assert_eq(_stops[0], TruckSim.Stop.SIGN as int)
	assert_gt(GameState.truck["logs"], 0)


func test_from_the_sawmill_he_fetches_logs_that_turn_up_later() -> void:
	_add("storage", true)
	_add("sawmill")
	var truck := _truck(TruckSim.Stop.MILL)
	_run(30.0)
	assert_false(truck["driving"], "Leer fährt er nicht los")
	_lying = 3
	_run(1.0)
	assert_true(truck["driving"])
	assert_eq(truck["stop"], TruckSim.Stop.SIGN as int)


func test_at_the_sawmill_he_waits_for_a_full_load() -> void:
	_add("storage", true)
	var mill := _add("sawmill")
	mill["output"] = 100
	var truck := _truck(TruckSim.Stop.MILL)
	_run(10.0)
	assert_eq(truck["boards"], 100)
	assert_false(truck["driving"], "Vielleicht kommt gleich mehr")
	mill["output"] = 140
	_run(10.0)
	assert_eq(truck["boards"], Balance.TRUCK["boards"] as int)
	assert_eq(truck["stop"], TruckSim.Stop.HUT as int, "Voll fährt er sofort")


func test_after_a_while_without_new_boards_he_sells_what_he_has() -> void:
	_add("storage", true)
	var mill := _add("sawmill")
	mill["output"] = 8
	var truck := _truck(TruckSim.Stop.MILL)
	_run(Balance.TRUCK["patience"] - 1.0)
	assert_false(truck["driving"])
	_run(3.0)
	assert_eq(truck["stop"], TruckSim.Stop.HUT as int)
	assert_eq(truck["boards"], 8)


func test_with_boards_on_a_rope_he_keeps_a_reserve_for_it() -> void:
	var mill := _add("sawmill", true)
	_add("carpentry")
	mill["output"] = 100
	var truck := _truck(TruckSim.Stop.MILL)
	_run(5.0)
	assert_eq(mill["output"], Balance.ROPEWAY["reserve"] as int)
	assert_eq(truck["boards"], 100 - Balance.ROPEWAY["reserve"])


func test_he_brings_no_boards_where_the_rope_does() -> void:
	_add("sawmill", true)
	var shop := _add("carpentry")
	_truck(TruckSim.Stop.MILL, 80)
	_run(60.0)
	assert_eq(_stops[0], TruckSim.Stop.HUT as int)
	assert_eq(shop["input"], 0)


func test_he_still_brings_boards_to_the_house_if_only_furniture_rides() -> void:
	_add("sawmill")
	var shop := _add("carpentry", true)
	var works := _add("house_works")
	shop["output"] = 4
	_truck(TruckSim.Stop.MILL, 80)
	_run(90.0)
	assert_eq(works["input"], 60)
	assert_eq(shop["output"], 4, "Die Möbel gehören der Seilbahn")


func test_he_takes_furniture_the_house_works_cannot_hold() -> void:
	_add("sawmill")
	var shop := _add("carpentry", true)
	var works := _add("house_works")
	shop["output"] = 5
	works["input"] = 120
	works["furniture"] = Balance.BUILDINGS["house_works"]["furniture_storage"]
	_truck(TruckSim.Stop.MILL)
	_run(20.0)
	assert_eq(_stops[0], TruckSim.Stop.CARPENTRY as int)
	assert_eq(shop["output"], 0)
	assert_eq(works["furniture"], Balance.BUILDINGS["house_works"]["furniture_storage"] as int)


func test_he_leaves_as_much_furniture_as_the_house_works_can_still_take() -> void:
	_add("sawmill")
	var shop := _add("carpentry", true)
	var works := _add("house_works")
	shop["output"] = 5
	works["input"] = 120
	works["furniture"] = Balance.BUILDINGS["house_works"]["furniture_storage"] - 2
	_truck(TruckSim.Stop.MILL)
	_run(20.0)
	assert_eq(_stops[0], TruckSim.Stop.CARPENTRY as int, "Sonst liefe die Schreinerei voll und stünde")
	assert_eq(shop["output"], 2)


func test_boards_for_one_house_are_enough_to_leave_if_the_house_needs_them() -> void:
	_add("storage", true)
	var mill := _add("sawmill")
	_add("house_works")
	mill["output"] = 60
	var truck := _truck(TruckSim.Stop.MILL)
	_run(6.0)
	assert_true(truck["driving"], "Das Haus wartet, eine volle Ladung dauerte zu lange")
	assert_eq(truck["stop"], TruckSim.Stop.HOUSE_WORKS as int)


func test_with_only_a_few_boards_he_waits_a_moment_even_for_the_house() -> void:
	_add("storage", true)
	var mill := _add("sawmill")
	_add("house_works")
	mill["output"] = 8
	var truck := _truck(TruckSim.Stop.MILL)
	_run(6.0)
	assert_false(truck["driving"])


func test_without_a_ropeway_nothing_changes() -> void:
	var pile := _add("storage")
	var mill := _add("sawmill")
	pile["input"] = 60
	mill["output"] = 40
	_truck(TruckSim.Stop.SIGN)
	_run(120.0)
	assert_eq(_stops.slice(0, 2), [TruckSim.Stop.MILL, TruckSim.Stop.HUT] as Array[int])
	assert_eq(pile["input"], 0)


func test_a_pile_with_a_ropeway_is_never_out_of_reach() -> void:
	var pile := _add("storage", true)
	pile["position"] = [-60.0, 0.0, -60.0]
	pile["input"] = 50
	var truck := _truck(TruckSim.Stop.SIGN)
	truck["idle"] = Balance.TRUCK["patience"] + 1.0
	assert_eq(FlowStatus.truck_state(truck, GameState.buildings), FlowStatus.State.WAITS)
	pile.erase("rope")
	assert_eq(FlowStatus.truck_state(truck, GameState.buildings), FlowStatus.State.STUCK)


func test_waiting_at_the_sawmill_his_lamp_is_yellow() -> void:
	_add("storage", true)
	_add("sawmill")
	var truck := _truck(TruckSim.Stop.MILL)
	_run(3.0)
	assert_eq(FlowStatus.truck_state(truck, GameState.buildings), FlowStatus.State.WAITS)


## Der Grund für das Ganze: Mit vielen Elfen verdient die Kette mit einer Seilbahn deutlich mehr.
func test_with_many_elves_one_ropeway_already_earns_more() -> void:
	var earned: Array[int] = []
	for rope: bool in [false, true]:
		GameState.new_game()
		var pile := _add("storage", rope)
		_add("sawmill")["level"] = 3
		_add("carpentry")
		_add("house_works")
		pile["level"] = 2
		_truck(TruckSim.Stop.SIGN)
		for minute in 12:
			if minute == 4:
				GameState.money = 0
			for second in 60:
				pile["input"] = mini(pile["input"] + 1, 480)
				if second % 3 == 0:
					pile["input"] = mini(pile["input"] + 1, 480)
				_run(1.0, true)
		earned.append(GameState.money)
	assert_gt(earned[1], roundi(earned[0] * 1.2), "Mit 80 Stämmen je Minute: %d € ohne, %d € mit" % earned)
