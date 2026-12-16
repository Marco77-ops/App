extends GutTest
## Unit-Tests für die goldene Tanne: Bonus und Zähler. Die Chance prüft test_upgrades.gd mit.

const TEST_SAVE := "user://unit_test_gold_save.json"

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()


func after_all() -> void:
	GameState.save_path = _real_save_path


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
