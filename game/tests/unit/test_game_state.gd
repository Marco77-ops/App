extends GutTest
## Unit-Tests für die Spiellogik in GameState: Tragen, Verkaufen, Kaufen, Spielstand.
## Jeder Test beginnt mit einem frischen Spiel und einer eigenen Speicherdatei.

const TEST_SAVE := "user://unit_test_save.json"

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


func _write_save(text: String) -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(text)
	file.close()


# --- Daten ---

func test_first_tool_and_carry_are_free() -> void:
	assert_eq(GameState.TOOLS[0]["cost"], 0)
	assert_eq(GameState.CARRY[0]["cost"], 0)


func test_tools_get_more_expensive_and_stronger() -> void:
	for i in range(1, GameState.TOOLS.size()):
		var previous: Dictionary = GameState.TOOLS[i - 1]
		var tool: Dictionary = GameState.TOOLS[i]
		assert_gt(tool["cost"], previous["cost"], "%s kostet mehr" % tool["name"])
		assert_gt(tool["damage"] * tool["rate"], previous["damage"] * previous["rate"],
				"%s macht mehr Schaden pro Sekunde" % tool["name"])


func test_carry_gets_more_expensive_and_bigger() -> void:
	for i in range(1, GameState.CARRY.size()):
		assert_gt(GameState.CARRY[i]["cost"], GameState.CARRY[i - 1]["cost"])
		assert_gt(GameState.CARRY[i]["capacity"], GameState.CARRY[i - 1]["capacity"])


# --- Tragen ---

func test_new_game_starts_empty() -> void:
	assert_eq(GameState.money, 0)
	assert_eq(GameState.tool_level, 0)
	assert_eq(GameState.carry_level, 0)
	assert_eq(GameState.carrying, 0)
	assert_eq(GameState.felled.size(), 0)


func test_add_log_until_full() -> void:
	for i in GameState.capacity():
		assert_true(GameState.add_log())
	assert_false(GameState.add_log(), "Voll beladen nimmt nichts mehr auf")
	assert_eq(GameState.carrying, GameState.capacity())


func test_drop_all_returns_count_and_empties() -> void:
	GameState.add_log()
	GameState.add_log()
	assert_eq(GameState.drop_all(), 2)
	assert_eq(GameState.carrying, 0)
	assert_eq(GameState.drop_all(), 0)


# --- Verkaufen ---

func test_sell_pays_per_log() -> void:
	GameState.add_log()
	GameState.add_log()
	watch_signals(GameState)
	GameState.sell_carried()
	assert_eq(GameState.money, 2 * GameState.LOG_PRICE)
	assert_eq(GameState.carrying, 0)
	assert_signal_emitted_with_parameters(GameState, "sold", [2 * GameState.LOG_PRICE])


func test_sell_nothing_does_nothing() -> void:
	watch_signals(GameState)
	GameState.sell_carried()
	assert_eq(GameState.money, 0)
	assert_signal_not_emitted(GameState, "sold")


# --- Kaufen ---

func test_buy_tool_takes_money_and_levels_up() -> void:
	var cost: int = GameState.TOOLS[1]["cost"]
	GameState.money = cost + 7
	GameState.buy_tool()
	assert_eq(GameState.tool_level, 1)
	assert_eq(GameState.money, 7)


func test_buy_tool_without_money_fails() -> void:
	GameState.money = GameState.TOOLS[1]["cost"] - 1
	watch_signals(GameState)
	GameState.buy_tool()
	assert_eq(GameState.tool_level, 0)
	assert_signal_not_emitted(GameState, "bought")


func test_buy_tool_at_max_level_does_nothing() -> void:
	GameState.tool_level = GameState.TOOLS.size() - 1
	GameState.money = 999999
	GameState.buy_tool()
	assert_eq(GameState.tool_level, GameState.TOOLS.size() - 1)
	assert_eq(GameState.money, 999999)


func test_buy_carry_raises_capacity() -> void:
	GameState.money = GameState.CARRY[1]["cost"]
	GameState.buy_carry()
	assert_eq(GameState.carry_level, 1)
	assert_eq(GameState.money, 0)
	assert_eq(GameState.capacity(), GameState.CARRY[1]["capacity"])


func test_buy_carry_without_money_fails() -> void:
	GameState.buy_carry()
	assert_eq(GameState.carry_level, 0)


# --- Bäume ---

func test_tree_felled_counts_down_and_remembers_index() -> void:
	GameState.register_trees(10, 10)
	GameState.tree_felled(4)
	assert_eq(GameState.trees_left, 9)
	assert_eq(GameState.felled, [4] as Array[int])


func test_last_tree_shows_message() -> void:
	GameState.register_trees(1, 1)
	watch_signals(GameState)
	GameState.tree_felled(0)
	assert_signal_emitted(GameState, "toast")


# --- Spielstand ---

func test_save_and_load_round_trip() -> void:
	GameState.money = 123
	GameState.tool_level = 2
	GameState.carry_level = 1
	GameState.carrying = 4
	GameState.felled.assign([1, 5, 9])
	GameState.player_position = Vector3(3.0, 0.1, -7.5)
	var world_seed := GameState.world_seed
	GameState.save_game()
	GameState.new_game()

	assert_true(GameState.load_game())
	assert_eq(GameState.money, 123)
	assert_eq(GameState.tool_level, 2)
	assert_eq(GameState.carry_level, 1)
	assert_eq(GameState.carrying, 4)
	assert_eq(GameState.felled, [1, 5, 9] as Array[int])
	assert_eq(GameState.player_position, Vector3(3.0, 0.1, -7.5))
	assert_eq(GameState.world_seed, world_seed)


func test_load_without_file_returns_false() -> void:
	assert_false(GameState.load_game())


func test_load_broken_file_returns_false_and_keeps_state() -> void:
	GameState.money = 55
	_write_save("das ist kein JSON {")
	assert_false(GameState.load_game())
	assert_eq(GameState.money, 55)


func test_load_other_version_is_ignored() -> void:
	_write_save('{"version": 999, "money": 5000}')
	assert_false(GameState.load_game())
	assert_eq(GameState.money, 0)


func test_load_clamps_impossible_values() -> void:
	_write_save('{"version": %d, "tool_level": 99, "carry_level": -3, "carrying": 500}' % GameState.SAVE_VERSION)
	assert_true(GameState.load_game())
	assert_eq(GameState.tool_level, GameState.TOOLS.size() - 1)
	assert_eq(GameState.carry_level, 0)
	assert_eq(GameState.carrying, GameState.capacity())
	assert_eq(GameState.player_position, GameState.START_POSITION)


func test_has_save_only_after_saving() -> void:
	assert_false(GameState.has_save())
	GameState.save_game()
	assert_true(GameState.has_save())
