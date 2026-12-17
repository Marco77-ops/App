extends GutTest
## Unit-Tests für das Abstellen des Schlittens: abstellen, nehmen, tragen, Spielstand.
## Die Regeln stehen in docs/specs/schlitten.md.

const TEST_SAVE := "user://unit_test_sled_save.json"
const SPOT := Vector3(12.0, 0.0, -7.5)

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	_remove_save()
	GameState.new_game()


func after_all() -> void:
	_remove_save()
	GameState.new_game()
	GameState.save_path = _real_save_path


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _write_save(json: String) -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(json)
	file.close()


func _hands() -> int:
	return Balance.CARRY[0]["capacity"]


func test_new_game_has_no_parked_sled() -> void:
	assert_false(GameState.sled_parked)
	assert_false(GameState.has_sled())
	assert_eq(GameState.sled_load, 0)


func test_parking_without_a_sled_does_nothing() -> void:
	GameState.carrying = 2
	assert_false(GameState.park_sled(SPOT, 0.0))
	assert_false(GameState.sled_parked)
	assert_eq(GameState.carrying, 2)


func test_parking_leaves_the_load_on_the_sled() -> void:
	GameState.carry_level = 1
	GameState.carrying = 6
	GameState.carrying_boards = 5
	watch_signals(GameState)
	assert_true(GameState.park_sled(SPOT, 1.25))
	assert_true(GameState.sled_parked)
	assert_eq(GameState.sled_load, 6)
	assert_eq(GameState.sled_boards, 5)
	assert_eq(GameState.carrying, 0)
	assert_eq(GameState.carrying_boards, 0)
	assert_eq(GameState.sled_position, SPOT)
	assert_almost_eq(GameState.sled_rotation, 1.25, 0.001)
	assert_signal_emitted(GameState, "changed")


func test_cannot_park_twice() -> void:
	GameState.carry_level = 1
	GameState.park_sled(SPOT, 0.0)
	GameState.carrying = 2
	assert_false(GameState.park_sled(Vector3.ZERO, 0.0))
	assert_eq(GameState.sled_position, SPOT)
	assert_eq(GameState.carrying, 2)


func test_cannot_park_while_driving() -> void:
	GameState.carry_level = 1
	GameState.driving = true
	assert_false(GameState.park_sled(SPOT, 0.0))
	assert_false(GameState.sled_parked)


func test_parked_sled_means_carrying_by_hand() -> void:
	GameState.carry_level = 2
	GameState.park_sled(SPOT, 0.0)
	assert_eq(GameState.capacity(), _hands())
	for i in _hands():
		assert_true(GameState.add_log())
	assert_false(GameState.add_log(), "Mit vollen Händen passt nichts mehr")
	assert_eq(GameState.sled_load, 0, "Aufheben landet in den Händen, nicht auf dem Schlitten")


func test_taking_brings_the_load_back() -> void:
	GameState.carry_level = 1
	GameState.carrying = 7
	GameState.carrying_boards = 4
	GameState.park_sled(SPOT, 0.0)
	assert_true(GameState.take_sled())
	assert_false(GameState.sled_parked)
	assert_eq(GameState.carrying, 7)
	assert_eq(GameState.carrying_boards, 4)
	assert_eq(GameState.sled_load, 0)
	assert_eq(GameState.sled_boards, 0)
	assert_eq(GameState.capacity(), Balance.CARRY[1]["capacity"])


func test_taking_without_parked_sled_does_nothing() -> void:
	GameState.carry_level = 1
	GameState.carrying = 2
	assert_false(GameState.take_sled())
	assert_eq(GameState.carrying, 2)


func test_taking_loads_what_the_hands_carry() -> void:
	GameState.carry_level = 1
	GameState.carrying = 5
	GameState.park_sled(SPOT, 0.0)
	GameState.carrying = 2
	GameState.carrying_boards = 3
	assert_true(GameState.take_sled())
	assert_eq(GameState.carrying, 7)
	assert_eq(GameState.carrying_boards, 3)


func test_full_sled_stays_parked_and_the_rest_stays_in_hand() -> void:
	GameState.carry_level = 1
	var room: int = Balance.CARRY[1]["capacity"]
	GameState.carrying = room - 1
	GameState.park_sled(SPOT, 0.0)
	GameState.carrying = 3
	watch_signals(GameState)
	assert_false(GameState.take_sled())
	assert_true(GameState.sled_parked)
	assert_eq(GameState.sled_load, room)
	assert_eq(GameState.carrying, 2)
	assert_signal_emitted(GameState, "toast")
	GameState.drop_all()
	assert_true(GameState.take_sled(), "Mit leeren Händen lässt sich der volle Schlitten nehmen")
	assert_eq(GameState.carrying, room)


func test_boards_that_do_not_fit_stay_in_hand() -> void:
	GameState.carry_level = 1
	var room: int = Balance.CARRY[1]["capacity"]
	GameState.carrying = room - 1
	GameState.park_sled(SPOT, 0.0)
	GameState.carrying_boards = Balance.BOARDS_PER_SLOT + 2
	assert_false(GameState.take_sled())
	assert_eq(GameState.sled_boards, Balance.BOARDS_PER_SLOT)
	assert_eq(GameState.carrying_boards, 2)
	assert_eq(GameState.sled_used(), room)


func test_selling_leaves_the_parked_sled_alone() -> void:
	GameState.carry_level = 1
	GameState.carrying = 6
	GameState.park_sled(SPOT, 0.0)
	GameState.carrying = 2
	GameState.sell_carried()
	assert_eq(GameState.money, 2 * Balance.LOG_PRICE)
	assert_eq(GameState.sled_load, 6)


func test_bigger_sled_bought_while_parked_has_more_room() -> void:
	GameState.carry_level = 1
	GameState.park_sled(SPOT, 0.0)
	GameState.money = Balance.CARRY[2]["cost"]
	GameState.buy_carry()
	assert_true(GameState.sled_parked)
	assert_eq(GameState.sled_capacity(), Balance.CARRY[2]["capacity"])
	assert_eq(GameState.capacity(), _hands())


func test_save_remembers_parked_sled() -> void:
	GameState.carry_level = 2
	GameState.carrying = 11
	GameState.carrying_boards = 6
	GameState.park_sled(SPOT, 0.75)
	GameState.carrying = 2
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	assert_true(GameState.sled_parked)
	assert_eq(GameState.sled_load, 11)
	assert_eq(GameState.sled_boards, 6)
	assert_eq(GameState.carrying, 2)
	assert_almost_eq(GameState.sled_position.x, SPOT.x, 0.001)
	assert_almost_eq(GameState.sled_position.z, SPOT.z, 0.001)
	assert_almost_eq(GameState.sled_rotation, 0.75, 0.001)


func test_old_save_without_sled_data_still_loads() -> void:
	_write_save('{"version": %d, "carry_level": 1, "carrying": 8}' % GameState.SAVE_VERSION)
	assert_true(GameState.load_game())
	assert_false(GameState.sled_parked)
	assert_eq(GameState.carrying, 8)
	assert_eq(GameState.sled_load, 0)


func test_broken_sled_values_are_clamped() -> void:
	_write_save('{"version": %d, "carry_level": 1, "sled_parked": true, "sled_load": 9999, "sled_boards": 9999, "carrying": 9999, "sled": [1, 0, 2, 0.5]}'
			% GameState.SAVE_VERSION)
	assert_true(GameState.load_game())
	assert_true(GameState.sled_parked)
	assert_eq(GameState.sled_load, Balance.CARRY[1]["capacity"])
	assert_eq(GameState.sled_boards, 0, "Auf einem vollen Schlitten ist kein Platz für Bretter")
	assert_eq(GameState.carrying, _hands(), "In die Hände passt nur, was Hände tragen")


func test_parked_sled_without_owning_one_is_ignored() -> void:
	_write_save('{"version": %d, "carry_level": 0, "sled_parked": true, "sled_load": 5, "sled": [1, 0, 2, 0.5]}'
			% GameState.SAVE_VERSION)
	assert_true(GameState.load_game())
	assert_false(GameState.sled_parked)
	assert_eq(GameState.sled_load, 0)


func test_parked_sled_without_a_place_stands_at_the_player() -> void:
	_write_save('{"version": %d, "carry_level": 1, "sled_parked": true, "player": [4, 0.1, 9]}' % GameState.SAVE_VERSION)
	assert_true(GameState.load_game())
	assert_true(GameState.sled_parked)
	assert_almost_eq(GameState.sled_position.x, 4.0, 0.001)
	assert_almost_eq(GameState.sled_position.z, 9.0, 0.001)


func test_new_game_puts_the_sled_back() -> void:
	GameState.carry_level = 1
	GameState.carrying = 4
	GameState.park_sled(SPOT, 0.0)
	GameState.near_sled = true
	GameState.new_game()
	assert_false(GameState.sled_parked)
	assert_eq(GameState.sled_load, 0)
	assert_eq(GameState.sled_boards, 0)
	assert_false(GameState.near_sled)
