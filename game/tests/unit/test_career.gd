extends GutTest
## Unit-Tests für die Beförderungen (P5-04). Die Regeln stehen in docs/specs/befoerderungen.md.

const TEST_SAVE := "user://unit_test_career_save.json"
const LAST := 6

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	_remove_save()
	GameState.new_game()
	GameState.world_seed = 7


func after_all() -> void:
	_remove_save()
	GameState.save_path = _real_save_path
	GameState.new_game()


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _fell(count: int) -> void:
	GameState.felled.assign(range(count))


func _add(type: String, elves := 0) -> void:
	GameState.money = Balance.BUILDINGS[type].get("cost", 0)
	if type == HouseSim.HOUSE:
		GameState._add_building(type, Vector3(60, 0, 60), 0.0)
	else:
		assert_true(GameState.place_building(type, Vector3(30, 0, 30), 0.0))
	if elves > 0:
		GameState.buildings[-1]["elves"] = elves
	GameState.money = 0


## Erfüllt die Aufgaben der ersten so vielen Stellen, ohne dass das Spiel etwas davon merkt.
func _finish(places: int) -> void:
	GameState.set_block_signals(true)
	if places > 0:
		_fell(1)
		GameState.wood_sold = true
	if places > 1:
		_fell(25)
		GameState.tool_level = 1
		GameState.carry_level = 1
	if places > 2:
		GameState.tool_level = 3
		GameState.has_vehicle = true
	if places > 3:
		_add("sawmill")
		_add("storage")
		_add("elf_hut", 1)
	if places > 4:
		_fell(500)
		GameState.truck = TruckSim.create(Vector3(40, 0, -40), 0.0)
	if places > 5:
		_add("carpentry")
		GameState.houses_sold = 1
	if places > 6:
		_fell(Balance.TREE_COUNT)
	GameState.set_block_signals(false)


func test_the_ladder_is_complete() -> void:
	assert_eq(Balance.CAREER.size(), LAST + 1)
	for place in Balance.CAREER:
		assert_between(place["tasks"].size(), 1, 3, "%s hat höchstens drei Aufgaben" % place["name"])
		for task: Dictionary in place["tasks"]:
			assert_gt(task["count"], 0)
			assert_eq(Career.have(GameState, task), 0, "%s zählt am Anfang nichts" % task["text"])


func test_the_first_two_promotions_bring_no_money() -> void:
	# Sonst wäre die Kettensäge früher da als in docs/specs/balance-anfang.md vereinbart.
	assert_eq(Career.bonus(0, 2), 0)
	assert_gt(Career.bonus(2, 3), 0)
	for i in range(3, LAST):
		assert_gt(Career.bonus(i, i + 1), Career.bonus(i - 1, i), "Jede Prämie ist höher als die davor")


func test_every_place_follows_from_its_tasks() -> void:
	for places in LAST + 1:
		GameState.new_game()
		_finish(places)
		assert_eq(Career.reached(GameState), places)


func test_a_single_missing_task_holds_the_promotion_back() -> void:
	watch_signals(GameState)
	GameState.tree_felled(3)
	assert_eq(GameState.career, 0)
	assert_signal_not_emitted(GameState, "promoted")
	GameState.carrying = 3
	GameState.sell_carried()
	assert_eq(GameState.career, 1)
	assert_signal_emitted_with_parameters(GameState, "promoted", [1, 0])


func test_a_promotion_comes_only_once() -> void:
	_finish(1)
	watch_signals(GameState)
	for i in 3:
		GameState.changed.emit()
	assert_signal_emit_count(GameState, "promoted", 1)


func test_the_bonus_lands_on_the_account() -> void:
	_finish(3)
	GameState.career = 2
	GameState.money = 40
	GameState.changed.emit()
	assert_eq(GameState.career, 3)
	assert_eq(GameState.money, 40 + Balance.CAREER[3]["bonus"])


func test_several_promotions_at_once_are_one_with_the_whole_bonus() -> void:
	_finish(5)
	GameState.career = 2
	GameState.money = 0
	watch_signals(GameState)
	GameState.changed.emit()
	var bonus: int = Balance.CAREER[3]["bonus"] + Balance.CAREER[4]["bonus"] + Balance.CAREER[5]["bonus"]
	assert_eq(GameState.career, 5)
	assert_eq(GameState.money, bonus)
	assert_signal_emit_count(GameState, "promoted", 1)
	assert_signal_emitted_with_parameters(GameState, "promoted", [5, bonus])


func test_the_board_is_the_end_of_the_ladder() -> void:
	_finish(6)
	GameState.career = LAST
	watch_signals(GameState)
	var all_trees: Dictionary = Balance.CAREER[LAST]["tasks"][0]
	assert_false(Career.is_done(GameState, all_trees))
	_fell(Balance.TREE_COUNT)
	GameState.changed.emit()
	assert_true(Career.is_done(GameState, all_trees))
	assert_eq(GameState.career, LAST)
	assert_signal_not_emitted(GameState, "promoted")


func test_the_order_of_tasks_is_free() -> void:
	# Wer schon ein Sägewerk hat, bekommt es später sofort abgehakt.
	_add("sawmill")
	_finish(3)
	GameState.changed.emit()
	assert_eq(GameState.career, 3)
	var done: Array = Balance.CAREER[3]["tasks"].map(func(task: Dictionary) -> bool: return Career.is_done(GameState, task))
	assert_eq(done, [true, false, false])


func test_golden_tree_money_is_no_sale() -> void:
	GameState.tree_felled(3, true)
	assert_gt(GameState.money, 0)
	assert_false(GameState.wood_sold)


func test_sales_from_vehicle_and_truck_count() -> void:
	GameState.has_vehicle = true
	GameState.vehicle_load = 4
	GameState.sell_vehicle_load()
	assert_true(GameState.wood_sold, "Rückewagen")
	GameState.wood_sold = false
	GameState.truck = TruckSim.create(Vector3(40, 0, -40), 0.0)
	GameState.truck["logs"] = 4
	GameState._sell_truck_load()
	assert_true(GameState.wood_sold, "LKW")


func test_the_first_house_counts_sold_or_kept() -> void:
	var house: Dictionary = Balance.CAREER[5]["tasks"][1]
	_add(HouseSim.WORKS)
	assert_false(Career.is_done(GameState, house), "Das Werk allein ist noch kein Haus")
	GameState._sell_house(0)
	assert_eq(GameState.houses_sold, 1)
	assert_true(Career.is_done(GameState, house), "Verkauft")
	GameState.houses_sold = 0
	_add(HouseSim.HOUSE)
	assert_true(Career.is_done(GameState, house), "Als Unterkunft aufgestellt")


func test_place_and_counters_are_saved() -> void:
	_finish(1)
	GameState.career = 1
	GameState.houses_sold = 2
	GameState.save_game()
	GameState.new_game()
	assert_eq([GameState.career, GameState.wood_sold, GameState.houses_sold], [0, false, 0], "Neues Spiel fängt von vorn an")
	assert_true(GameState.load_game())
	assert_eq([GameState.career, GameState.wood_sold, GameState.houses_sold], [1, true, 2])


func test_old_saves_get_their_place_without_bonus() -> void:
	_finish(4)
	GameState.money = 77
	GameState.save_game()
	var data := SaveFile.read(TEST_SAVE)
	for key: String in ["career", "wood_sold", "houses_sold"]:
		data.erase(key)
	SaveFile.write(TEST_SAVE, data)
	GameState.new_game()
	watch_signals(GameState)
	assert_true(GameState.load_game())
	assert_eq(GameState.career, 4)
	assert_eq(GameState.money, 77)
	assert_signal_not_emitted(GameState, "promoted")


func test_an_old_save_from_the_first_minute_starts_at_the_bottom() -> void:
	_fell(1)
	GameState.save_game()
	var data := SaveFile.read(TEST_SAVE)
	for key: String in ["career", "wood_sold", "houses_sold"]:
		data.erase(key)
	SaveFile.write(TEST_SAVE, data)
	assert_true(GameState.load_game())
	assert_eq(GameState.career, 0, "Ein Baum ist gefällt, verkauft ist noch nichts")


func test_broken_places_are_replaced_and_good_ones_never_sink() -> void:
	_finish(2)
	for broken: Variant in [null, "Chef", -3, 99, [], {}]:
		assert_eq(Career.from_save(broken, GameState), 2, str(broken))
	assert_eq(Career.from_save(1.0, GameState), 2, "Rückt ohne Feier nach")
	assert_eq(Career.from_save(4.0, GameState), 4, "Sinkt nicht")
