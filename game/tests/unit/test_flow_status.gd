extends GutTest
## Unit-Tests dafür, was läuft, wartet oder steht (P4-05). Die Regeln stehen in docs/specs/uebersicht.md.

const POST := Vector3(40.0, 0.0, 40.0)

var _mill_recipe: Dictionary = Balance.BUILDINGS["sawmill"]
var _patience: float = Balance.TRUCK["patience"]


func _building(type: String, input := 0, output := 0, at := Vector3.ZERO, level := 0) -> Dictionary:
	return {
		"type": type, "position": [at.x, at.y, at.z], "rotation": 0.0,
		"input": input, "output": output, "progress": 0.0, "level": level,
	}


## LKW, der an einem Halt steht und dort seit "idle" Sekunden nichts tun konnte.
func _truck_at(stop: TruckSim.Stop, idle := 0.0, logs := 0) -> Dictionary:
	var truck := TruckSim.create(POST, 0.0)
	truck["stop"] = stop
	truck["driving"] = false
	truck["idle"] = idle
	truck["logs"] = logs
	return truck


## Polter in dieser Entfernung zum Ladeplatz.
func _storage(logs: int, distance: float) -> Dictionary:
	return _building("storage", logs, 0, TruckSim.bay(POST, 0.0) + Vector3(distance, 0.0, 0.0))


func _list(items: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(items)
	return typed


func test_sawmill_runs_while_it_can_saw() -> void:
	assert_eq(FlowStatus.building_state(_building("sawmill", 5), false), FlowStatus.State.RUNS)


func test_sawmill_without_logs_waits() -> void:
	assert_eq(FlowStatus.building_state(_building("sawmill"), false), FlowStatus.State.WAITS)


func test_sawmill_full_of_boards_without_logs_only_waits() -> void:
	var mill := _building("sawmill", 0, _mill_recipe["output_storage"])
	assert_eq(FlowStatus.building_state(mill, false), FlowStatus.State.WAITS)


func test_sawmill_full_of_boards_is_stuck_without_a_truck() -> void:
	var mill := _building("sawmill", 5, _mill_recipe["output_storage"])
	assert_eq(FlowStatus.building_state(mill, false), FlowStatus.State.STUCK)


func test_sawmill_full_of_boards_waits_for_the_truck() -> void:
	var mill := _building("sawmill", 5, _mill_recipe["output_storage"])
	assert_eq(FlowStatus.building_state(mill, true), FlowStatus.State.WAITS)


func test_storage_waits_empty_runs_filled_and_is_stuck_full() -> void:
	var places: int = Balance.BUILDINGS["storage"]["input_storage"]
	assert_eq(FlowStatus.building_state(_building("storage"), false), FlowStatus.State.WAITS)
	assert_eq(FlowStatus.building_state(_building("storage", 1), false), FlowStatus.State.RUNS)
	assert_eq(FlowStatus.building_state(_building("storage", places), false), FlowStatus.State.STUCK)


func test_storage_has_room_again_after_an_upgrade() -> void:
	var places: int = Balance.BUILDINGS["storage"]["input_storage"]
	var storage := _building("storage", places, 0, Vector3.ZERO, 1)
	assert_eq(FlowStatus.building_state(storage, false), FlowStatus.State.RUNS)


func test_truck_runs_while_driving_loading_and_selling() -> void:
	var driving := TruckSim.create(POST, 0.0)
	assert_eq(FlowStatus.truck_state(driving, _list([])), FlowStatus.State.RUNS)
	assert_eq(FlowStatus.truck_state(_truck_at(TruckSim.Stop.SIGN), _list([])), FlowStatus.State.RUNS)
	assert_eq(FlowStatus.truck_state(_truck_at(TruckSim.Stop.HUT), _list([])), FlowStatus.State.RUNS)


func test_truck_waits_when_there_is_no_wood() -> void:
	var truck := _truck_at(TruckSim.Stop.SIGN, _patience * 5.0)
	assert_eq(FlowStatus.truck_state(truck, _list([])), FlowStatus.State.WAITS)
	assert_eq(FlowStatus.truck_state(truck, _list([_storage(0, 10.0)])), FlowStatus.State.WAITS)


func test_truck_waits_when_the_far_storage_is_empty_too() -> void:
	var truck := _truck_at(TruckSim.Stop.SIGN, _patience * 5.0)
	assert_eq(FlowStatus.truck_state(truck, _list([_storage(0, 60.0)])), FlowStatus.State.WAITS)


func test_truck_is_stuck_when_the_wood_is_out_of_reach() -> void:
	var truck := _truck_at(TruckSim.Stop.SIGN, _patience)
	assert_eq(FlowStatus.truck_state(truck, _list([_storage(20, 60.0)])), FlowStatus.State.STUCK)


func test_truck_is_not_stuck_before_its_patience_ends() -> void:
	var truck := _truck_at(TruckSim.Stop.SIGN, _patience - 1.0)
	assert_eq(FlowStatus.truck_state(truck, _list([_storage(20, 60.0)])), FlowStatus.State.WAITS)


func test_truck_waits_at_a_full_sawmill_and_runs_when_there_is_room() -> void:
	var truck := _truck_at(TruckSim.Stop.MILL, 0.0, 30)
	var places: int = _mill_recipe["input_storage"]
	assert_eq(FlowStatus.truck_state(truck, _list([_building("sawmill", places)])), FlowStatus.State.WAITS)
	assert_eq(FlowStatus.truck_state(truck, _list([_building("sawmill", 10)])), FlowStatus.State.RUNS)


## Ist ein Platz frei, legt der LKW sofort nach. Ohne diese Regel flackerte seine Lampe im Takt der Säge.
func test_truck_lamp_does_not_flicker_while_the_sawmill_works() -> void:
	var truck := _truck_at(TruckSim.Stop.MILL, 0.0, 30)
	var places: int = _mill_recipe["input_storage"]
	assert_eq(FlowStatus.truck_state(truck, _list([_building("sawmill", places - 1)])), FlowStatus.State.WAITS)


func _blocked_truck(seconds: float) -> Dictionary:
	var truck := TruckSim.create(POST, 0.0)
	truck["blocked"] = seconds
	return truck


func test_truck_waits_while_someone_is_in_the_way() -> void:
	assert_eq(FlowStatus.truck_state(_blocked_truck(1.0), _list([])), FlowStatus.State.WAITS)


func test_truck_is_stuck_when_there_is_no_way_around() -> void:
	var truck := _blocked_truck(_patience)
	assert_eq(FlowStatus.truck_state(truck, _list([])), FlowStatus.State.STUCK)
	var problem := FlowStatus.problem(_list([]), truck)
	assert_eq(problem.get("title"), "HUD_ALERT_TRUCK")
	assert_eq(problem.get("why"), "HUD_ALERT_TRUCK_BLOCKED_WHY", "Nennt den Spieler als Grund, nicht das Polter")


func test_no_problem_without_buildings_and_truck() -> void:
	assert_true(FlowStatus.problem(_list([]), {}).is_empty())


func test_problem_names_the_stuck_sawmill_and_its_place() -> void:
	var at := Vector3(-30.0, 0.0, 12.0)
	var mill := _building("sawmill", 5, _mill_recipe["output_storage"], at)
	var problem := FlowStatus.problem(_list([_building("storage", 3), mill]), {})
	assert_eq(problem.get("title"), "HUD_ALERT_SAWMILL")
	assert_eq(problem.get("why"), "HUD_ALERT_SAWMILL_WHY")
	assert_eq(problem.get("at"), at)


func test_problem_names_the_stuck_truck_and_its_place() -> void:
	var truck := _truck_at(TruckSim.Stop.SIGN, _patience)
	var problem := FlowStatus.problem(_list([_storage(20, 60.0)]), truck)
	assert_eq(problem.get("title"), "HUD_ALERT_TRUCK")
	assert_eq(problem.get("why"), "HUD_ALERT_TRUCK_WHY")
	assert_eq(problem.get("at"), truck["position"])


func test_waiting_and_a_full_storage_are_no_problem_to_report() -> void:
	var full := _building("storage", Balance.BUILDINGS["storage"]["input_storage"])
	assert_true(FlowStatus.problem(_list([_building("sawmill"), full]), {}).is_empty())


func test_elf_hut_waits_empty_runs_with_elves_and_is_stuck_on_a_break() -> void:
	var hut := _building("elf_hut")
	hut["elves"] = 0
	assert_eq(FlowStatus.hut_state(hut, false), FlowStatus.State.WAITS)
	assert_eq(FlowStatus.hut_state(hut, true), FlowStatus.State.WAITS, "Ohne Elfen macht keiner Pause")
	hut["elves"] = 2
	assert_eq(FlowStatus.hut_state(hut, false), FlowStatus.State.RUNS)
	assert_eq(FlowStatus.hut_state(hut, true), FlowStatus.State.STUCK)


func test_break_is_reported_without_a_place() -> void:
	var problem := FlowStatus.problem(_list([]), {}, true)
	assert_eq(problem["title"], "HUD_ALERT_ELVES")
	assert_false(problem.has("at"), "Geld holt man nicht an der Hütte")


func test_a_stuck_sawmill_comes_before_the_break() -> void:
	var mill := _building("sawmill", 5, _mill_recipe["output_storage"])
	assert_eq(FlowStatus.problem(_list([mill]), {}, true)["title"], "HUD_ALERT_SAWMILL")


# --- Elfen bei der Arbeit (P4-01, docs/specs/elfen.md) ---

func _full_storage(at := Vector3(20.0, 0.0, 20.0)) -> Dictionary:
	return _building("storage", Balance.BUILDINGS["storage"]["input_storage"], 0, at)


func _hut(elves := 2) -> Dictionary:
	var hut := _building("elf_hut", 0, 0, Vector3(50.0, 0.0, 0.0))
	hut["elves"] = elves
	hut["flag"] = [10.0, 0.0, -40.0]
	return hut


func test_full_storage_only_waits_when_the_truck_empties_it() -> void:
	assert_eq(FlowStatus.building_state(_full_storage(), true), FlowStatus.State.WAITS)


func test_truck_empties_only_a_storage_in_reach() -> void:
	var truck := _truck_at(TruckSim.Stop.SIGN)
	assert_true(FlowStatus.truck_empties(_storage(5, 10.0), truck))
	assert_false(FlowStatus.truck_empties(_storage(5, 60.0), truck))
	assert_false(FlowStatus.truck_empties(_storage(5, 10.0), {}))


func test_full_storage_is_reported_when_elves_wait_there() -> void:
	var buildings := _list([_hut(), _full_storage()])
	var problem := FlowStatus.problem(buildings, {}, false, {0: {"idle": false, "waiting": 1}})
	assert_eq(problem.get("title"), "HUD_ALERT_STORAGE")
	assert_eq(problem.get("at"), Vector3(20.0, 0.0, 20.0))


func test_full_storage_is_not_reported_when_the_truck_empties_it() -> void:
	var full := _storage(Balance.BUILDINGS["storage"]["input_storage"], 10.0)
	var problem := FlowStatus.problem(_list([_hut(), full]), _truck_at(TruckSim.Stop.SIGN), false,
			{0: {"idle": false, "waiting": 2}})
	assert_true(problem.is_empty())


func test_empty_territory_is_reported_at_its_flag() -> void:
	var problem := FlowStatus.problem(_list([_hut()]), {}, false, {0: {"idle": true, "waiting": 0}})
	assert_eq(problem.get("title"), "HUD_ALERT_TERRITORY")
	assert_eq(problem.get("at"), Vector3(10.0, 0.0, -40.0))


func test_missing_wood_alone_is_still_no_problem() -> void:
	var problem := FlowStatus.problem(_list([_hut(), _building("sawmill"), _storage(0, 10.0)]),
			_truck_at(TruckSim.Stop.SIGN, _patience * 5.0), false, {0: {"idle": false, "waiting": 0}})
	assert_true(problem.is_empty())


func test_break_comes_before_an_empty_territory() -> void:
	var problem := FlowStatus.problem(_list([_hut()]), {}, true, {0: {"idle": true, "waiting": 0}})
	assert_eq(problem.get("title"), "HUD_ALERT_ELVES")


func test_hut_lamp_shows_an_empty_territory_and_waiting_elves() -> void:
	assert_eq(FlowStatus.hut_state(_hut(), false, {"idle": true, "waiting": 0}), FlowStatus.State.STUCK)
	assert_eq(FlowStatus.hut_state(_hut(), false, {"idle": false, "waiting": 2}), FlowStatus.State.WAITS)
	assert_eq(FlowStatus.hut_state(_hut(), false, {"idle": false, "waiting": 1}), FlowStatus.State.RUNS)


# --- Schreinerei und Fertighaus-Werk (P5-01) ---

func _works(fields := {}) -> Dictionary:
	var works := _building("house_works", 0, 0, Vector3(5.0, 0.0, 6.0))
	works.merge(HouseSim.fields())
	works.merge(fields, true)
	return works


func test_carpentry_runs_waits_and_is_stuck_full_of_furniture() -> void:
	assert_eq(FlowStatus.building_state(_building("carpentry", 8), false), FlowStatus.State.RUNS)
	assert_eq(FlowStatus.building_state(_building("carpentry", 7), false), FlowStatus.State.WAITS)
	var full: int = Balance.BUILDINGS["carpentry"]["output_storage"]
	assert_eq(FlowStatus.building_state(_building("carpentry", 8, full), false), FlowStatus.State.STUCK)
	assert_eq(FlowStatus.building_state(_building("carpentry", 8, full), true), FlowStatus.State.WAITS, "Der LKW holt sie")


func test_works_run_with_boards_and_wait_without() -> void:
	assert_eq(FlowStatus.building_state(_works({"input": 1}), false), FlowStatus.State.RUNS)
	assert_eq(FlowStatus.building_state(_works(), false), FlowStatus.State.WAITS)
	assert_eq(FlowStatus.building_state(_works({"used": 60}), false), FlowStatus.State.WAITS, "Möbel fehlen")


func test_a_ready_house_needs_the_player_only_when_kept() -> void:
	assert_eq(FlowStatus.building_state(_works({"used": 60, "fitted": 4}), true), FlowStatus.State.RUNS)
	assert_eq(FlowStatus.building_state(_works({"used": 60, "fitted": 4, "kept": true}), true), FlowStatus.State.STUCK)


func test_full_carpentry_and_kept_house_are_reported() -> void:
	var full: int = Balance.BUILDINGS["carpentry"]["output_storage"]
	var carpentry := _building("carpentry", 8, full, Vector3(1.0, 0.0, 2.0))
	var works := _works({"used": 60, "fitted": 4, "kept": true})
	var found := FlowStatus.problem(_list([works, carpentry]), {})
	assert_eq(found["title"], "HUD_ALERT_CARPENTRY", "Was Geld bringt, kommt zuerst")
	assert_eq(found["at"], Vector3(1.0, 0.0, 2.0))
	found = FlowStatus.problem(_list([works]), {})
	assert_eq(found["title"], "HUD_ALERT_HOUSE")
	assert_eq(found["at"], Vector3(5.0, 0.0, 6.0))
	assert_eq(FlowStatus.problem(_list([_works({"used": 60, "fitted": 4})]), {}), {})


func test_truck_at_the_new_stops_is_at_work() -> void:
	for stop: TruckSim.Stop in [TruckSim.Stop.CARPENTRY, TruckSim.Stop.HOUSE_WORKS]:
		assert_eq(FlowStatus.truck_state(_truck_at(stop), _list([_building("sawmill"), _building("carpentry"), _works()])), FlowStatus.State.RUNS)
