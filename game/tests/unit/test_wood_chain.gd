extends GutTest
## Unit-Tests dafür, dass Holz seine Art durch die ganze Kette behält (P5-05): Hände, Schlitten, Rückewagen, Elfen,
## Polter, LKW, Sägewerk, Verkauf und Spielstand. Die Regeln stehen in docs/specs/baumarten.md.

const TEST_SAVE := "user://unit_test_wood_save.json"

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
	GameState.new_game()


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _build(type: String, at: Vector3) -> Dictionary:
	GameState.money += Balance.BUILDINGS[type]["cost"]
	GameState.place_building(type, at, 0.0)
	return GameState.buildings[-1]


func _fill(holder: Variant, key: String, oak: int, birch: int, fir: int) -> void:
	Wood.add(holder, key, "oak", oak)
	Wood.add(holder, key, "birch", birch)
	Wood.add(holder, key, "fir", fir)


func test_hand_carried_logs_sell_at_their_own_price() -> void:
	assert_true(GameState.add_log("oak"))
	assert_true(GameState.add_log("birch"))
	assert_true(GameState.add_log())
	watch_signals(GameState)
	GameState.sell_carried()
	assert_eq(GameState.money, 25 + 8 + 5)
	assert_signal_emitted_with_parameters(GameState, "payout", [38, 3])
	GameState.add_log()
	GameState.sell_carried()
	assert_eq(GameState.money, 38 + 5, "Vom letzten Verkauf bleibt keine Eiche übrig")


func test_dropping_empties_the_kinds_too() -> void:
	GameState.add_log("oak")
	GameState.drop_all()
	GameState.add_log()
	assert_eq(Wood.tally(GameState, "carrying"), {"fir": 1})


func test_sled_keeps_the_kinds() -> void:
	GameState.carry_level = 1
	_fill(GameState, "carrying", 1, 2, 1)
	Wood.add(GameState, "carrying_boards", "oak", 4)
	GameState.park_sled(Vector3.ZERO, 0.0)
	assert_eq(Wood.tally(GameState, "sled_load"), {"oak": 1, "birch": 2, "fir": 1})
	assert_eq(Wood.tally(GameState, "carrying"), {})
	GameState.add_log("pine")
	assert_true(GameState.take_sled())
	assert_eq(Wood.tally(GameState, "carrying"), {"oak": 1, "birch": 2, "pine": 1, "fir": 1})
	assert_eq(Wood.tally(GameState, "carrying_boards"), {"oak": 4})


func test_vehicle_and_crane_keep_the_kinds() -> void:
	GameState.has_vehicle = true
	GameState.add_log("birch")
	GameState.load_vehicle()
	GameState.crane_load("oak")
	assert_eq(Wood.tally(GameState, "vehicle_load"), {"oak": 1, "birch": 1})
	GameState.sell_vehicle_load()
	assert_eq(GameState.money, 25 + 8)


func test_storage_takes_and_gives_the_most_valuable_first() -> void:
	var storage := _build("storage", Vector3(30.0, 0.0, 0.0))
	storage["input"] = Balance.BUILDINGS["storage"]["input_storage"] - 2
	_fill(GameState, "carrying", 1, 0, 2)
	assert_eq(GameState.deliver_logs(0), 2)
	assert_eq(Wood.tally(GameState, "carrying"), {"fir": 1})
	assert_eq(Wood.tally(storage, "input")["oak"], 1)
	GameState.drop_all()
	assert_eq(GameState.take_logs(0), 3)
	assert_eq(Wood.tally(GameState, "carrying"), {"oak": 1, "fir": 2})


func test_sawmill_turns_each_log_into_boards_of_its_kind() -> void:
	var mill := _build("sawmill", Vector3(30.0, 0.0, 0.0))
	_fill(mill, "input", 1, 0, 1)
	GameState.tick_buildings(Balance.BUILDINGS["sawmill"]["seconds"])
	assert_eq(Wood.tally(mill, "output"), {"oak": 4}, "Das wertvollste Holz zuerst")
	assert_eq(Wood.tally(mill, "input"), {"fir": 1})
	GameState.tick_buildings(Balance.BUILDINGS["sawmill"]["seconds"])
	GameState.take_boards(0)
	GameState.sell_carried()
	assert_eq(GameState.money, 4 * 15 + 4 * 3)


func test_elf_carries_and_delivers_what_it_picked_up() -> void:
	var storage := _build("storage", Vector3(30.0, 0.0, 0.0))
	var elf := ElfSim.create(Vector3.ZERO, 0.0)
	for kind: String in ["oak", "fir"]:
		ElfSim.choose(elf, {
			"flag": Vector3.ZERO, "trees": [], "logs": [{"id": 5, "at": Vector3(1.0, 0.0, 0.0), "kind": kind}],
			"taken": [] as Array[int], "home": Vector3.ZERO, "drop": Vector3.ZERO, "drop_look": Vector3.ZERO,
			"drop_full": false, "paused": false,
		})
		for i in 200:
			if ElfSim.step(elf, 0.05, true, false) == ElfSim.Event.PICKED:
				break
	assert_eq(Wood.tally(elf, "logs"), {"oak": 1, "fir": 1})
	storage["input"] = Balance.BUILDINGS["storage"]["input_storage"] - 1
	var count := GameState.deliver_from_elf(elf["logs"], Wood.tally(elf, "logs"))
	ElfSim.delivered(elf, count, false)
	assert_eq(count, 1)
	assert_eq(Wood.tally(elf, "logs"), {"fir": 1})
	assert_eq(Wood.tally(storage, "input")["oak"], 1)


func test_elf_sells_at_the_centre_at_the_right_price() -> void:
	assert_eq(GameState.deliver_from_elf(3, {"oak": 1, "birch": 1}), 3)
	assert_eq(GameState.money, 25 + 8 + 5)


func test_elf_needs_longer_for_harder_trees() -> void:
	var fir: float = Balance.TREE_KINDS["fir"]["hp"] / ElfSim.hit_damage()
	var oak: float = Balance.TREE_KINDS["oak"]["hp"] / ElfSim.hit_damage()
	assert_almost_eq(oak / fir, 8.0, 0.01)


func test_truck_brings_every_kind_from_the_wood_to_the_till() -> void:
	GameState.money = Balance.TRUCK["cost"]
	GameState.place_loading_spot(Vector3(40.0, 0.0, 40.0), 0.0)
	var truck := GameState.truck
	var storage := _build("storage", TruckSim.bay(truck["sign"], 0.0) + Vector3(12.0, 0.0, 0.0))
	var mill := _build("sawmill", Vector3(-30.0, 0.0, 30.0))
	GameState.money = 0
	# Fertig ausgebaut, sonst ließe der LKW Holz für den nächsten Ausbau liegen (test_upgrade_wood.gd).
	storage["level"] = 2
	mill["level"] = 2
	_fill(storage, "input", 1, 1, 0)
	truck["driving"] = false
	GameState.tick_truck(Balance.TRUCK["load_seconds"], 1, false, "pine")
	for i in 2:
		GameState.tick_truck(Balance.TRUCK["load_seconds"], 0, false)
	assert_eq(Wood.tally(truck, "logs"), {"oak": 1, "birch": 1, "pine": 1})
	truck["stop"] = TruckSim.Stop.MILL
	for i in 3:
		GameState.tick_truck(Balance.TRUCK["trade_seconds"], 0, false)
	assert_eq(Wood.tally(mill, "input"), {"oak": 1, "birch": 1, "pine": 1})
	GameState.tick_buildings(100.0)
	truck["stop"] = TruckSim.Stop.MILL
	truck["driving"] = false
	for i in 3:
		GameState.tick_truck(Balance.TRUCK["trade_seconds"], 0, false)
	assert_eq(Wood.tally(truck, "boards"), {"oak": 4, "birch": 4, "pine": 4})
	truck["stop"] = TruckSim.Stop.HUT
	truck["driving"] = false
	GameState.tick_truck(Balance.TRUCK["sell_seconds"], 0, false)
	assert_eq(GameState.money, 4 * (15 + 5 + 4))
	assert_eq(Wood.tally(truck, "boards"), {})


func test_kinds_survive_saving_and_loading() -> void:
	GameState.carry_level = 1
	GameState.has_vehicle = true
	_fill(GameState, "carrying", 1, 1, 0)
	GameState.park_sled(Vector3.ZERO, 0.0)
	_fill(GameState, "carrying", 0, 1, 1)
	_fill(GameState, "vehicle_load", 2, 0, 3)
	Wood.add(GameState, "vehicle_boards", "oak", 8)
	var mill := _build("sawmill", Vector3(30.0, 0.0, 0.0))
	_fill(mill, "input", 3, 2, 1)
	_fill(mill, "output", 4, 0, 4)
	GameState.money = Balance.TRUCK["cost"]
	GameState.place_loading_spot(Vector3(40.0, 0.0, 40.0), 0.0)
	_fill(GameState.truck, "logs", 5, 0, 5)
	_fill(GameState.truck, "boards", 0, 4, 4)
	GameState.save_game()
	GameState.new_game()
	assert_eq(Wood.tally(GameState, "vehicle_load"), {}, "Ein neues Spiel fängt leer an")
	assert_true(GameState.load_game())
	assert_eq(Wood.tally(GameState, "sled_load"), {"oak": 1, "birch": 1})
	assert_eq(Wood.tally(GameState, "carrying"), {"birch": 1, "fir": 1})
	assert_eq(Wood.tally(GameState, "vehicle_load"), {"oak": 2, "fir": 3})
	assert_eq(Wood.tally(GameState, "vehicle_boards"), {"oak": 8})
	assert_eq(Wood.tally(GameState.buildings[0], "input"), {"oak": 3, "birch": 2, "fir": 1})
	assert_eq(Wood.tally(GameState.buildings[0], "output"), {"oak": 4, "fir": 4})
	assert_eq(Wood.tally(GameState.truck, "logs"), {"oak": 5, "fir": 5})
	assert_eq(Wood.tally(GameState.truck, "boards"), {"birch": 4, "fir": 4})


func test_save_from_before_the_kinds_loads_as_fir() -> void:
	SaveFile.write(TEST_SAVE, {
		"version": GameState.SAVE_VERSION, "carrying": 2, "has_vehicle": true, "vehicle_load": 7, "felled": [3, 700],
		"buildings": [{"type": "storage", "position": [30.0, 0.0, 0.0], "input": 50}],
	})
	assert_true(GameState.load_game())
	assert_eq(Wood.tally(GameState, "carrying"), {"fir": 2})
	assert_eq(Wood.tally(GameState, "vehicle_load"), {"fir": 7})
	assert_eq(Wood.tally(GameState.buildings[0], "input"), {"fir": 50})
	assert_eq(GameState.felled, [3, 700] as Array[int])
