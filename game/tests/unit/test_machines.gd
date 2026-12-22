extends GutTest
## Unit-Tests für Harvester und Skidder: kaufen, Ladung, Elf am Steuer, Spielstand (docs/specs/maschinen.md).

const TEST_SAVE := "user://unit_test_machines_save.json"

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


func _own(type: String) -> Dictionary:
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.has_vehicle = true
	GameState.money = Balance.MACHINES[type]["cost"]
	GameState.buy_machine(type)
	return GameState.machines.get(type, {})


func _build(type: String, at: Vector3) -> int:
	GameState.money = Balance.BUILDINGS[type]["cost"]
	GameState.place_building(type, at, 0.0)
	return GameState.buildings.size() - 1


func _build_hut(at: Vector3, elves: int) -> int:
	var hut := _build("elf_hut", at)
	GameState.buildings[hut]["elves"] = elves
	return hut


# --- Kaufen ---

func test_new_game_has_no_machines() -> void:
	_own("harvester")
	GameState.new_game()
	assert_true(GameState.machines.is_empty())


func test_buying_takes_money_once() -> void:
	watch_signals(GameState)
	for type: String in Balance.MACHINES:
		_own(type)
		assert_true(GameState.has_machine(type))
		assert_eq(GameState.money, 0)
		GameState.money = Balance.MACHINES[type]["cost"]
		assert_false(GameState.buy_machine(type), "Zweimal kaufen geht nicht")
		assert_eq(GameState.money, Balance.MACHINES[type]["cost"])
	assert_signal_emit_count(GameState, "bought", 2)


func test_buying_needs_enough_money() -> void:
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.money = Balance.HARVESTER["cost"] - 1
	assert_false(GameState.buy_machine("harvester"))
	assert_false(GameState.has_machine("harvester"))


func test_machines_unlock_after_chainsaw_and_forwarder() -> void:
	GameState.money = 1_000_000
	assert_false(GameState.buy_machine("harvester"), "erst die Kettensäge")
	assert_false(GameState.buy_machine("skidder"), "erst der Rückewagen")
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.has_vehicle = true
	assert_true(GameState.buy_machine("harvester"))
	assert_true(GameState.buy_machine("skidder"))


# --- Skidder ---

func test_skidder_takes_the_nearest_logs_first_and_not_too_many() -> void:
	var spots: Array[Vector2] = [Vector2(3.0, 0.0), Vector2(1.0, 0.0), Vector2(9.0, 0.0), Vector2(2.0, 0.0)]
	assert_eq(Machines.nearest(Vector2.ZERO, spots, 5.0, 20), [1, 3, 0])
	assert_eq(Machines.nearest(Vector2.ZERO, spots, 5.0, 2), [1, 3])
	assert_eq(Machines.nearest(Vector2.ZERO, spots, 5.0, 0), [])


func test_grabbed_wood_keeps_its_kind_and_stops_when_full() -> void:
	var skidder := _own("skidder")
	assert_eq(GameState.skidder_grab(["oak", "fir", "oak"]), 3)
	assert_eq(Wood.tally(skidder, "logs"), {"oak": 2, "fir": 1})
	var many: Array[String] = []
	many.resize(30)
	many.fill("birch")
	assert_eq(GameState.skidder_grab(many), Balance.SKIDDER["capacity"] - 3)
	assert_eq(Machines.room(skidder), 0)


func test_without_a_skidder_nothing_happens() -> void:
	assert_eq(GameState.skidder_grab(["fir"]), 0)
	assert_eq(GameState.skidder_drop(), [] as Array[String])
	assert_eq(GameState.skidder_store(0), 0)


func test_skidder_empties_into_the_storage_and_keeps_the_rest() -> void:
	var skidder := _own("skidder")
	var index := _build("storage", Vector3(30.0, 0.0, 0.0))
	var storage := GameState.buildings[index]
	storage["input"] = FactorySim.input_capacity(storage) - 5
	Wood.add(skidder, "logs", "pine", 12)
	assert_eq(GameState.skidder_store(index), 5)
	assert_true(FactorySim.is_full(storage))
	assert_eq(Wood.tally(skidder, "logs"), {"pine": 7})
	assert_eq(GameState.skidder_store(index), 0)


func test_dropping_returns_every_log() -> void:
	var skidder := _own("skidder")
	Wood.add(skidder, "logs", "oak", 2)
	Wood.add(skidder, "logs", "fir", 1)
	var kinds := GameState.skidder_drop()
	assert_eq(kinds.count("oak"), 2)
	assert_eq(kinds.count("fir"), 1)
	assert_eq(skidder["logs"], 0)


func test_storing_comes_before_grabbing() -> void:
	var skidder := Machines.create("skidder")
	assert_eq(Machines.skidder_action(skidder, 0, 50), Machines.SkidderAction.NONE)
	assert_eq(Machines.skidder_action(skidder, 4, 50), Machines.SkidderAction.GRAB)
	skidder["logs"] = 5
	assert_eq(Machines.skidder_action(skidder, 4, 50), Machines.SkidderAction.STORE)
	assert_eq(Machines.skidder_action(skidder, 4, 0), Machines.SkidderAction.GRAB, "Polter voll oder keins da")
	skidder["logs"] = Balance.SKIDDER["capacity"]
	assert_eq(Machines.skidder_action(skidder, 4, 0), Machines.SkidderAction.NONE)


func test_storage_must_be_close() -> void:
	_build("sawmill", Vector3(3.0, 0.0, 0.0))
	var index := _build("storage", Vector3(20.0, 0.0, 0.0))
	assert_eq(Machines.storage_near(Vector3(12.0, 0.0, 0.0), GameState.buildings), index)
	assert_eq(Machines.storage_near(Vector3.ZERO, GameState.buildings), -1, "Ein Sägewerk ist kein Polter")


func test_wood_on_the_skidder_pays_for_upgrades() -> void:
	var skidder := _own("skidder")
	Wood.add(skidder, "logs", "birch", 20)
	assert_eq(GameState.logs_in_stock("birch"), 20)
	GameState.hut_level = 1
	GameState.money = Balance.HUT_LEVELS[2]["cost"]
	GameState.upgrade_hut()
	assert_eq(GameState.hut_level, 2)
	assert_eq(skidder["logs"], 0)


func test_skidder_beats_the_forwarder_only_on_short_ways() -> void:
	# Eine volle Fuhre des Skidders, einmal hin und zurück, gegen dieselbe Menge auf dem Rückewagen.
	var skidder := func(way: float) -> float:
		return way / Balance.SKIDDER["speed"] + way / Balance.SKIDDER["loaded_speed"] \
				+ Balance.SKIDDER["grab_seconds"] + Balance.SKIDDER["drop_seconds"]
	var forwarder := func(way: float) -> float:
		var load_share: float = float(Balance.SKIDDER["capacity"]) / Balance.VEHICLE["capacity"]
		return Balance.SKIDDER["capacity"] * Balance.VEHICLE["crane_seconds"] \
				+ (2.0 * way / Balance.VEHICLE["speed"] + 2.0) * load_share
	assert_lt(skidder.call(20.0), forwarder.call(20.0), "nah")
	assert_gt(skidder.call(100.0), forwarder.call(100.0), "weit")


# --- Elf am Steuer ---

func test_driver_comes_from_the_hut_with_the_nearest_flag() -> void:
	var machine := _own("harvester")
	_build_hut(Vector3(60.0, 0.0, 0.0), 2)
	var near := _build_hut(Vector3(-20.0, 0.0, 0.0), 1)
	assert_true(GameState.toggle_driver())
	assert_eq(machine["hut"], near)
	assert_eq(Machines.walkers(near, GameState.buildings, GameState.machines), 0)
	assert_eq(Machines.walkers(0, GameState.buildings, GameState.machines), 2)
	assert_eq(Crew.count(GameState.buildings), 3, "Lohn und Plätze bleiben, wie sie sind")
	assert_true(GameState.toggle_driver())
	assert_eq(machine["hut"], Machines.NOBODY)
	assert_eq(Machines.walkers(near, GameState.buildings, GameState.machines), 1)


func test_without_an_elf_nobody_drives() -> void:
	var machine := _own("harvester")
	_build_hut(Vector3(20.0, 0.0, 0.0), 0)
	watch_signals(GameState)
	assert_false(GameState.toggle_driver())
	assert_eq(machine["hut"], Machines.NOBODY)
	assert_signal_emitted(GameState, "toast")


func test_getting_in_replaces_the_elf() -> void:
	var machine := _own("harvester")
	_build_hut(Vector3(20.0, 0.0, 0.0), 1)
	GameState.toggle_driver()
	GameState.release_driver()
	assert_eq(machine["hut"], Machines.NOBODY)


# --- Spielstand ---

func test_save_remembers_machines_load_and_driver() -> void:
	var hut := _build_hut(Vector3(20.0, 0.0, 0.0), 2)
	var harvester := _own("harvester")
	var skidder := _own("skidder")
	harvester["position"] = Vector3(12.0, 0.0, -31.5)
	harvester["rotation"] = 1.25
	GameState.toggle_driver()
	Wood.add(skidder, "logs", "oak", 7)
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	var loaded: Dictionary = GameState.machines["harvester"]
	assert_almost_eq(loaded["position"].z, -31.5, 0.001)
	assert_almost_eq(loaded["rotation"], 1.25, 0.001)
	assert_eq(loaded["hut"], hut)
	assert_eq(Wood.tally(GameState.machines["skidder"], "logs"), {"oak": 7})


func test_old_save_has_no_machines() -> void:
	_write('{"version": %d, "money": 99}' % GameState.SAVE_VERSION)
	assert_true(GameState.load_game())
	assert_true(GameState.machines.is_empty())
	assert_true(GameState.lying.is_empty())


func test_broken_values_are_limited() -> void:
	_write('{"version": %d, "machines": {"skidder": {"logs": 999, "position": "weg"}, "harvester": {"hut": 5}, "bagger": {}}}'
			% GameState.SAVE_VERSION)
	assert_true(GameState.load_game())
	assert_eq(GameState.machines.size(), 2)
	assert_eq(GameState.machines["skidder"]["logs"], Balance.SKIDDER["capacity"])
	assert_eq(GameState.machines["skidder"]["position"], Balance.SKIDDER["start"])
	assert_eq(GameState.machines["harvester"]["hut"], Machines.NOBODY, "Diese Hütte gibt es nicht")


func test_logs_on_the_ground_are_saved() -> void:
	GameState.lying = [{"position": Vector3(3.0, 0.4, -7.0), "turn": 0.5, "kind": "oak"}]
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.lying.is_empty())
	assert_true(GameState.load_game())
	assert_eq(GameState.lying.size(), 1)
	assert_eq(GameState.lying[0]["kind"], "oak")
	assert_almost_eq(GameState.lying[0]["position"].z, -7.0, 0.001)
	assert_almost_eq(GameState.lying[0]["turn"], 0.5, 0.001)


func test_broken_logs_on_the_ground_are_skipped() -> void:
	_write('{"version": %d, "lying": [[1, 0.3, 2, 0, "palme"], [1, 2], "x", [5, 0.3, 6, 0.1, "birch"]]}' % GameState.SAVE_VERSION)
	assert_true(GameState.load_game())
	assert_eq(GameState.lying.size(), 2)
	assert_eq(GameState.lying[0]["kind"], Wood.PLAIN, "Unbekannte Arten zählen als Tanne")
	assert_eq(GameState.lying[1]["kind"], "birch")


func _write(text: String) -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(text)
	file.close()
