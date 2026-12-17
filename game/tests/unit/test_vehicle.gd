extends GutTest
## Unit-Tests für die Regeln des Rückewagens: kaufen, von Hand beladen, verkaufen, Spielstand.
## Die Regeln stehen in docs/specs/fahrzeug.md.

const TEST_SAVE := "user://unit_test_vehicle_save.json"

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


func _own_vehicle() -> void:
	GameState.money = Balance.VEHICLE["cost"]
	GameState.buy_vehicle()


func test_new_game_has_no_vehicle() -> void:
	assert_false(GameState.has_vehicle)
	assert_eq(GameState.vehicle_load, 0)


func test_buy_needs_enough_money() -> void:
	GameState.money = Balance.VEHICLE["cost"] - 1
	GameState.buy_vehicle()
	assert_false(GameState.has_vehicle)
	assert_eq(GameState.money, Balance.VEHICLE["cost"] - 1)


func test_buy_takes_money_and_reports() -> void:
	watch_signals(GameState)
	GameState.money = Balance.VEHICLE["cost"] + 10
	GameState.buy_vehicle()
	assert_true(GameState.has_vehicle)
	assert_eq(GameState.money, 10)
	assert_signal_emitted(GameState, "bought")


func test_cannot_buy_twice() -> void:
	_own_vehicle()
	GameState.money = Balance.VEHICLE["cost"]
	GameState.buy_vehicle()
	assert_eq(GameState.money, Balance.VEHICLE["cost"])


func test_loading_moves_carried_logs_onto_vehicle() -> void:
	_own_vehicle()
	GameState.carrying = 3
	assert_eq(GameState.load_vehicle(), 3)
	assert_eq(GameState.carrying, 0)
	assert_eq(GameState.vehicle_load, 3)


func test_loading_without_vehicle_does_nothing() -> void:
	GameState.carrying = 3
	assert_eq(GameState.load_vehicle(), 0)
	assert_eq(GameState.carrying, 3)


func test_full_vehicle_leaves_the_rest_with_the_player() -> void:
	_own_vehicle()
	GameState.vehicle_load = Balance.VEHICLE["capacity"] - 2
	GameState.carrying = 3
	assert_eq(GameState.load_vehicle(), 2)
	assert_eq(GameState.carrying, 1)
	assert_eq(GameState.vehicle_load, Balance.VEHICLE["capacity"])
	assert_eq(GameState.load_vehicle(), 0)


func test_selling_vehicle_load_pays_and_empties() -> void:
	_own_vehicle()
	GameState.money = 0
	GameState.vehicle_load = 40
	GameState.carrying = 2
	watch_signals(GameState)
	GameState.sell_vehicle_load()
	assert_eq(GameState.money, 40 * Balance.LOG_PRICE)
	assert_eq(GameState.vehicle_load, 0)
	assert_eq(GameState.carrying, 2, "Was der Spieler trägt, ist getrennt gezählt")
	assert_signal_emitted(GameState, "sold")


func test_selling_empty_vehicle_does_nothing() -> void:
	_own_vehicle()
	GameState.money = 7
	watch_signals(GameState)
	GameState.sell_vehicle_load()
	assert_eq(GameState.money, 7)
	assert_signal_not_emitted(GameState, "sold")


func test_save_remembers_vehicle() -> void:
	_own_vehicle()
	GameState.vehicle_load = 12
	GameState.vehicle_position = Vector3(20.0, 0.0, -31.5)
	GameState.vehicle_rotation = 1.25
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	assert_true(GameState.has_vehicle)
	assert_eq(GameState.vehicle_load, 12)
	assert_almost_eq(GameState.vehicle_position.z, -31.5, 0.001)
	assert_almost_eq(GameState.vehicle_rotation, 1.25, 0.001)


func test_old_save_without_vehicle_still_loads() -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string('{"version": %d, "money": 99}' % GameState.SAVE_VERSION)
	file.close()
	assert_true(GameState.load_game())
	assert_eq(GameState.money, 99)
	assert_false(GameState.has_vehicle)
	assert_eq(GameState.vehicle_position, Balance.VEHICLE_START)


func test_broken_vehicle_load_is_clamped() -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string('{"version": %d, "has_vehicle": true, "vehicle_load": 9999}' % GameState.SAVE_VERSION)
	file.close()
	assert_true(GameState.load_game())
	assert_eq(GameState.vehicle_load, Balance.VEHICLE["capacity"])


func test_new_game_removes_vehicle() -> void:
	_own_vehicle()
	GameState.vehicle_load = 5
	GameState.driving = true
	GameState.new_game()
	assert_false(GameState.has_vehicle)
	assert_eq(GameState.vehicle_load, 0)
	assert_false(GameState.driving)


func test_vehicle_is_worth_it() -> void:
	assert_gt(Balance.VEHICLE["capacity"], Balance.CARRY[-1]["capacity"], "lädt mehr als der größte Schlitten")
	assert_gt(Balance.VEHICLE["speed"], 9.5, "ist schneller als Rennen")
	assert_gt(Balance.VEHICLE["cost"], Balance.TOOLS[-1]["cost"], "ist das Ziel nach der Kettensäge")

# Kran lädt selbst auf (P3-11), Regeln aus docs/specs/kran.md.

func test_crane_does_nothing_without_vehicle() -> void:
	assert_false(GameState.crane_can_work(0.0))
	assert_false(GameState.crane_load())
	assert_eq(GameState.vehicle_load, 0)


func test_crane_loads_exactly_one_log_and_reports() -> void:
	_own_vehicle()
	watch_signals(GameState)
	assert_true(GameState.crane_can_work(0.0))
	assert_true(GameState.crane_load())
	assert_eq(GameState.vehicle_load, 1)
	assert_signal_emitted(GameState, "changed")


func test_crane_leaves_carried_logs_alone() -> void:
	_own_vehicle()
	GameState.carrying = 2
	GameState.crane_load()
	assert_eq(GameState.carrying, 2)


func test_crane_stops_when_vehicle_is_full() -> void:
	_own_vehicle()
	GameState.vehicle_load = Balance.VEHICLE["capacity"]
	assert_false(GameState.crane_can_work(0.0))
	assert_false(GameState.crane_load())
	assert_eq(GameState.vehicle_load, Balance.VEHICLE["capacity"])


func test_crane_counts_boards_as_used_space() -> void:
	_own_vehicle()
	GameState.vehicle_load = Balance.VEHICLE["capacity"] - 1
	GameState.vehicle_boards = 1
	assert_false(GameState.crane_can_work(0.0))
	assert_false(GameState.crane_load())


func test_crane_rests_while_driving() -> void:
	_own_vehicle()
	var limit: float = Balance.VEHICLE["crane_max_speed"]
	assert_true(GameState.crane_can_work(limit))
	assert_false(GameState.crane_can_work(limit + 0.1), "vorwärts")
	assert_false(GameState.crane_can_work(-limit - 0.1), "rückwärts")


func test_crane_numbers_make_sense() -> void:
	assert_gt(Balance.VEHICLE["crane_reach"], 3.0, "reicht über die eigene Länge hinaus")
	assert_gt(Balance.VEHICLE["crane_seconds"], 0.0)
	assert_lt(Balance.VEHICLE["crane_max_speed"], Balance.VEHICLE["reverse_speed"], "Rangieren zählt als Fahren")
