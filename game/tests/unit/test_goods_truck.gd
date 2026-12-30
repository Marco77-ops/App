extends GutTest
## Unit-Tests für die Runde des Holz-LKW mit Schreinerei und Fertighaus-Werk (P5-01).
## Die Regeln stehen in docs/specs/schreinerei.md, die alte Runde in test_truck.gd.

const TEST_SAVE := "user://unit_test_goods_truck_save.json"
const POST := Vector3(40.0, 0.0, 40.0)
const SPOTS := {
	"sawmill": Vector3(-30.0, 0.0, 30.0), "carpentry": Vector3(-30.0, 0.0, -10.0), "house_works": Vector3(30.0, 0.0, -30.0),
}
const STEP := 0.05

var _real_save_path: String
var _stops: Array[int] = []


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	_remove_save()
	GameState.new_game()
	_stops.clear()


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


## Lässt Zeit vergehen und schreibt mit, wo der LKW hält. Ohne "works" stehen die Gebäude still.
func _run(seconds: float, works := false) -> void:
	for i in roundi(seconds / STEP):
		var truck := GameState.truck
		if truck["driving"] and truck["route"].is_empty():
			var goal := TruckSim.stop_position(truck, GameState.buildings)
			truck["route"] = TruckRoute.plan(TruckSim.flat(truck["position"]), TruckSim.flat(goal), [])
		if GameState.tick_truck(STEP, 0, false).has(TruckSim.Event.ARRIVED):
			_stops.append(truck["stop"])
		if works:
			GameState.tick_buildings(STEP)


# --- Wohin er fährt ---

func test_with_everything_to_do_he_visits_all_buildings() -> void:
	var mill := _add("sawmill")
	mill["output"] = 200
	_add("carpentry")["output"] = 2
	_add("house_works")
	_truck(TruckSim.Stop.SIGN)
	_run(200.0)
	assert_eq(_stops.slice(0, 5), [
		TruckSim.Stop.MILL, TruckSim.Stop.CARPENTRY, TruckSim.Stop.HOUSE_WORKS, TruckSim.Stop.HUT, TruckSim.Stop.SIGN,
	] as Array[int])


func test_he_drives_past_buildings_with_nothing_to_do() -> void:
	var mill := _add("sawmill")
	mill["output"] = 40
	_add("carpentry")["input"] = 64
	var works := _add("house_works")
	works["input"] = 120
	_truck(TruckSim.Stop.MILL)
	_run(60.0)
	assert_eq(_stops[0], TruckSim.Stop.HUT as int)


func test_empty_after_the_works_he_skips_the_centre() -> void:
	_add("sawmill")
	_add("house_works")
	_truck(TruckSim.Stop.HOUSE_WORKS, 40, 2)
	_run(60.0)
	assert_eq(_stops[0], TruckSim.Stop.SIGN as int)
	assert_eq(GameState.money, 0)


func test_finished_furniture_is_reason_enough_to_leave() -> void:
	_add("carpentry")["output"] = 3
	var truck := _truck(TruckSim.Stop.SIGN)
	_run(Balance.TRUCK["patience"] - 1.0)
	assert_false(truck["driving"])
	_run(2.0)
	assert_true(truck["driving"])
	assert_eq(truck["stop"], TruckSim.Stop.CARPENTRY as int)


func test_a_missing_building_does_not_stop_him() -> void:
	var truck := _truck(TruckSim.Stop.CARPENTRY, 8)
	_run(1.0)
	assert_eq(truck["stop"], TruckSim.Stop.HUT as int)


# --- Was er ablädt ---

func test_the_carpentry_gets_boards_and_gives_furniture() -> void:
	var building := _add("carpentry")
	Wood.add(building, "output", "oak", 3)
	var truck := _truck(TruckSim.Stop.CARPENTRY, 40)
	_run(5.0)
	assert_eq(building["input"], 40)
	assert_eq(building["output"], 0)
	assert_eq(Wood.tally(truck, "furniture"), {"oak": 3})


func test_the_house_on_the_yard_comes_first() -> void:
	var building := _add("carpentry")
	var works := _add("house_works")
	works["used"] = 15
	works["input"] = 10
	var truck := _truck(TruckSim.Stop.CARPENTRY, 50)
	_run(5.0)
	assert_eq(building["input"], 15, "35 Bretter fehlen dem Haus noch")
	assert_eq(truck["boards"], 35)
	assert_eq(truck["stop"], TruckSim.Stop.HOUSE_WORKS as int)


func test_with_too_few_boards_the_carpentry_gets_none() -> void:
	var building := _add("carpentry")
	building["output"] = 1
	_add("house_works")
	_truck(TruckSim.Stop.CARPENTRY, 50)
	_run(5.0)
	assert_eq(building["input"], 0)


func test_the_works_get_boards_and_furniture_and_he_sells_the_rest() -> void:
	_add("sawmill")
	var works := _add("house_works")
	works["furniture"] = 6
	works["input"] = 100
	GameState.money = 0
	var truck := _truck(TruckSim.Stop.HOUSE_WORKS, 30, 5)
	_run(6.0)
	assert_eq(works["input"], 120)
	assert_eq(works["furniture"], 8)
	assert_eq(truck["stop"], TruckSim.Stop.HUT as int)
	_run(60.0)
	assert_eq(GameState.money, 10 * 3 + 3 * 48)
	assert_eq(truck["furniture"], 0)


func test_he_never_takes_more_furniture_than_fits() -> void:
	var building := _add("carpentry")
	building["output"] = 12
	var truck := _truck(TruckSim.Stop.CARPENTRY, 0, 5)
	_run(10.0)
	assert_eq(truck["furniture"], Balance.TRUCK["furniture"])
	assert_eq(building["output"], 5)


# --- Zusammen ---

func test_little_wood_still_becomes_houses() -> void:
	# Vier Elfen: rund 43 Bretter in der Minute. Bekäme die Schreinerei zuerst, bliebe nie genug für ein Haus.
	var mill := _add("sawmill")
	_add("carpentry")
	_add("house_works")
	_truck(TruckSim.Stop.SIGN)
	watch_signals(GameState)
	for minute in 12:
		mill["output"] = mini(mill["output"] + 43, 240)
		_run(60.0, true)
	assert_gt(get_signal_emit_count(GameState, "house_sold"), 2, "In zwölf Minuten mehrere Häuser")


func test_one_truck_is_enough_for_twelve_elves() -> void:
	# Zwölf Elfen bringen rund 32 Stämme in der Minute. Gemessen ohne Bäume im Weg, in der Welt fährt er etwas weiter.
	_add("sawmill")["level"] = 2
	_add("carpentry")
	_add("house_works")
	_truck(TruckSim.Stop.SIGN)
	GameState.money += Balance.BUILDINGS["storage"]["cost"]
	GameState.place_building("storage", TruckSim.bay(POST, 0.0) + Vector3(12.0, 0.0, 0.0), 0.0)
	var storage := GameState.buildings[-1]
	for i in 12 * 60:
		if i % 60 < 32:
			storage["input"] += 1
		_run(1.0, true)
	assert_lt(storage["input"], Balance.TRUCK["logs"], "Es staut sich nichts an, sonst wären es 384")


# --- Halten und Spielstand ---

func test_he_stops_in_front_of_the_yard() -> void:
	_add("house_works")
	var truck := _truck(TruckSim.Stop.HOUSE_WORKS)
	var at := TruckSim.stop_position(truck, GameState.buildings)
	assert_eq(at, SPOTS["house_works"] + Vector3(0.0, 0.0, TruckSim.YARD_OFFSET))


func test_he_waits_until_the_lowloader_has_left_the_yard() -> void:
	# Beide halten vor dem Werk. Führe er gleich los, führen sie durcheinander hindurch.
	var recipe: Dictionary = Balance.BUILDINGS[HouseSim.WORKS]
	_add("carpentry")
	var works := _add("house_works")
	works["used"] = HouseSim.total("boards")
	works["fitted"] = HouseSim.total("furniture")
	works["waited"] = recipe["sell_seconds"] - recipe["pickup_seconds"] + 1.0
	var truck := _truck(TruckSim.Stop.CARPENTRY, 40, 2)
	_run(recipe["pickup_seconds"] - 2.0, true)
	assert_eq(truck["stop"], TruckSim.Stop.CARPENTRY as int, "Der Tieflader ist noch da")
	assert_false(truck["driving"])
	_run(3.0, true)
	assert_eq(works["used"], 0, "Das Haus ist weg")
	assert_eq(truck["stop"], TruckSim.Stop.HOUSE_WORKS as int)


func test_furniture_and_new_stops_survive_saving() -> void:
	_add("carpentry")
	var truck := _truck(TruckSim.Stop.CARPENTRY, 12)
	Wood.add(truck, "furniture", "birch", 4)
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	assert_eq(Wood.tally(GameState.truck, "furniture"), {"birch": 4})
	assert_eq(GameState.truck["stop"], TruckSim.Stop.CARPENTRY as int)


func test_old_saves_have_a_truck_without_furniture() -> void:
	var saved := TruckSim.to_save(_truck(TruckSim.Stop.HUT, 8))
	saved.erase("furniture")
	saved.erase("furniture_kinds")
	assert_eq(TruckSim.from_save(saved)["furniture"], 0)
