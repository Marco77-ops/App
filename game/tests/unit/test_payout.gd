extends GutTest
## Unit-Tests für den Zahltag (P3-10, docs/specs/belohnung.md): Der Erlös einer Fuhre wird in
## Schritte geteilt, die nacheinander aufs Konto ticken.

const TEST_SAVE := "user://unit_test_payout_save.json"

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()


func after_all() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = _real_save_path


func _sum(steps: Array[int]) -> int:
	var total := 0
	for step in steps:
		total += step
	return total


func test_one_step_per_log() -> void:
	assert_eq(Payout.steps(15, 3), [5, 5, 5] as Array[int])


func test_steps_are_capped() -> void:
	var steps := Payout.steps(150, 30)
	assert_eq(steps.size(), Balance.PAYOUT_MAX_STEPS)
	assert_eq(_sum(steps), 150)


func test_steps_always_add_up_to_the_amount() -> void:
	for amount: int in [1, 7, 18, 99, 150, 361, 1440]:
		for items: int in [1, 3, 11, 12, 13, 60, 240]:
			assert_eq(_sum(Payout.steps(amount, items)), amount, "%d € in %d Teilen" % [amount, items])


func test_no_step_is_zero() -> void:
	var steps := Payout.steps(4, 10)
	assert_eq(steps, [1, 1, 1, 1] as Array[int])


func test_uneven_amounts_differ_by_one_at_most() -> void:
	var steps := Payout.steps(150, 30)
	assert_eq(steps.max() - steps.min(), 1)


func test_nothing_sold_gives_no_steps() -> void:
	assert_eq(Payout.steps(0, 3).size(), 0)
	assert_eq(Payout.steps(15, 0).size(), 0)
	assert_eq(Payout.steps(-5, 3).size(), 0)


func test_pitch_rises_and_is_capped() -> void:
	assert_eq(Payout.pitch(0), 1.0)
	assert_gt(Payout.pitch(3), Payout.pitch(2))
	assert_eq(Payout.pitch(10000), Balance.PAYOUT_PITCH_MAX)


func test_longest_payout_stays_short() -> void:
	assert_lte(Balance.PAYOUT_MAX_STEPS * Balance.PAYOUT_STEP_SECONDS, 1.5)


func test_selling_by_hand_announces_amount_and_items() -> void:
	GameState.add_log()
	GameState.add_log()
	GameState.carrying_boards = 3
	watch_signals(GameState)
	GameState.sell_carried()
	var earned := 2 * Balance.LOG_PRICE + 3 * Balance.BOARD_PRICE
	assert_signal_emitted_with_parameters(GameState, "payout", [earned, 5])


func test_selling_the_vehicle_load_announces_amount_and_items() -> void:
	GameState.has_vehicle = true
	GameState.vehicle_load = 20
	watch_signals(GameState)
	GameState.sell_vehicle_load()
	assert_signal_emitted_with_parameters(GameState, "payout", [20 * Balance.LOG_PRICE, 20])


func test_money_is_there_at_once() -> void:
	GameState.add_log()
	GameState.sell_carried()
	assert_eq(GameState.money, Balance.LOG_PRICE)


func test_selling_nothing_announces_nothing() -> void:
	watch_signals(GameState)
	GameState.sell_carried()
	GameState.sell_vehicle_load()
	assert_signal_not_emitted(GameState, "payout")
