extends GutTest
## Unit-Tests für die goldene Tanne: selten, eher weit hinten, mit Bonus und Zähler.

const TEST_SAVE := "user://unit_test_gold_save.json"

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()


func after_all() -> void:
	GameState.save_path = _real_save_path


func test_no_gold_near_the_hut_and_most_at_the_edge() -> void:
	assert_eq(Balance.gold_chance(Balance.CLEARING_RADIUS), 0.0)
	assert_eq(Balance.gold_chance(Balance.GOLD_TREE_START_DISTANCE), 0.0)
	assert_almost_eq(Balance.gold_chance(Balance.WORLD_SIZE / 2.0), Balance.GOLD_TREE_MAX_CHANCE, 0.0001)
	assert_gt(Balance.gold_chance(60.0), Balance.gold_chance(40.0), "weiter hinten gibt es mehr")


func test_gold_stays_rare() -> void:
	assert_lt(Balance.GOLD_TREE_MAX_CHANCE, 0.15)


func test_felling_gold_pays_bonus_and_counts() -> void:
	GameState.register_trees(100, 100)
	GameState.register_gold(5, 0)
	watch_signals(GameState)
	GameState.tree_felled(3, true)
	assert_eq(GameState.money, Balance.GOLD_TREE_BONUS)
	assert_eq(GameState.gold_found, 1)
	assert_eq(GameState.gold_total, 5)
	assert_signal_emitted(GameState, "gold_found_changed")


func test_normal_tree_pays_nothing() -> void:
	GameState.register_trees(100, 100)
	GameState.register_gold(5, 0)
	GameState.tree_felled(3)
	assert_eq(GameState.money, 0)
	assert_eq(GameState.gold_found, 0)


func test_same_tree_does_not_pay_twice() -> void:
	GameState.register_trees(100, 100)
	GameState.register_gold(5, 0)
	GameState.tree_felled(3, true)
	GameState.tree_felled(3, true)
	assert_eq(GameState.money, Balance.GOLD_TREE_BONUS)
	assert_eq(GameState.gold_found, 1)
