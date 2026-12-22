extends GutTest
## Unit-Tests für die Aufträge an der Zentrale (P5-07). Die Regeln stehen in docs/specs/auftraege.md.

const TEST_SAVE := "user://unit_test_orders_save.json"
const PLENTY := {"fir": 1000, "birch": 1000, "pine": 1000, "oak": 1000}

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


func _order(kind: String, count: int) -> Dictionary:
	return {"kind": kind, "count": count, "parts": 0}


# --- Aussuchen ---

func test_first_order_comes_with_the_hand_saw() -> void:
	assert_eq(Orders.next(0, "", 0, PLENTY, 7), {})
	assert_true(GameState.order.is_empty(), "Am Anfang gibt es noch keinen Auftrag")
	GameState.money = Balance.TOOLS[1]["cost"]
	GameState.buy_tool()
	assert_eq(GameState.order["count"], Balance.ORDER_SIZES[0])


func test_orders_grow_and_then_stay_big() -> void:
	for done in Balance.ORDER_SIZES.size():
		assert_eq(Orders.next(done, "", 3, PLENTY, 7)["count"], Balance.ORDER_SIZES[done])
	assert_eq(Orders.next(99, "", 3, PLENTY, 7)["count"], Balance.ORDER_SIZES[-1])


func test_next_order_wants_another_kind_and_all_kinds_come_up() -> void:
	var last := ""
	var seen := {}
	for done in 40:
		var order := Orders.next(done, last, 3, PLENTY, 7)
		assert_ne(order["kind"], last)
		last = order["kind"]
		seen[last] = true
	assert_eq(seen.size(), Balance.TREE_KINDS.size())


func test_oak_waits_for_the_axe() -> void:
	for done in 40:
		assert_ne(Orders.next(done, "", 1, PLENTY, 7)["kind"], "oak")


func test_only_asks_for_what_still_stands() -> void:
	var needed: int = Balance.ORDER_SIZES[0] * Balance.ORDER_RESERVE
	assert_eq(Orders.next(0, "", 3, {"fir": needed - 1, "pine": needed}, 7)["kind"], "pine")
	assert_eq(Orders.next(0, "pine", 3, {"pine": needed}, 7)["kind"], "pine", "Lieber dieselbe Art als kein Auftrag")
	assert_eq(Orders.next(0, "", 3, {"fir": needed - 1}, 7), {})


func test_same_state_gives_the_same_order() -> void:
	for done in 10:
		assert_eq(Orders.next(done, "fir", 3, PLENTY, 5), Orders.next(done, "fir", 3, PLENTY, 5))


func test_standing_counts_logs_of_trees_that_are_not_felled() -> void:
	var plan := ForestPlan.trees(7)
	var all := ForestPlan.standing(7, [])
	var kind: String = plan[0]["kind"]
	assert_eq(all[kind] - ForestPlan.standing(7, [0])[kind], Balance.TREE_KINDS[kind]["logs"])


# --- Abgeben ---

func test_only_the_wanted_kind_counts() -> void:
	var order := _order("birch", 6)
	assert_false(Orders.deliver(order, {"fir": 9, "oak": 2, "birch": 4}, {}))
	assert_eq(Orders.delivered(order), 4)
	assert_true(Orders.deliver(order, {"birch": 5}, {}))
	assert_eq(Orders.delivered(order), 6, "Mehr als verlangt zählt nicht")


func test_boards_count_as_the_logs_they_were() -> void:
	var order := _order("oak", 2)
	assert_false(Orders.deliver(order, {}, {"oak": 7}))
	assert_eq(Orders.delivered(order), 1)
	assert_true(Orders.deliver(order, {}, {"oak": 1}))


func test_selling_pays_the_price_and_the_bonus() -> void:
	GameState.order = _order("birch", 6)
	watch_signals(GameState)
	Wood.add(GameState, "carrying", "birch", 3)
	GameState.sell_carried()
	assert_eq(GameState.money, 24, "Die ersten drei bringen nur ihren Preis")
	assert_signal_not_emitted(GameState, "order_done")
	Wood.add(GameState, "carrying", "birch", 3)
	GameState.sell_carried()
	assert_eq(GameState.money, 96, "Sechs Birken zu 8 €, dazu noch einmal so viel")
	assert_signal_emitted_with_parameters(GameState, "order_done", [48])
	assert_signal_emitted_with_parameters(GameState, "payout", [72, 3])
	assert_eq(GameState.orders_done, 1)


func test_bonus_grows_with_the_hut() -> void:
	GameState.hut_level = 3
	assert_eq(Orders.bonus(_order("birch", 30), GameState.price_factor()), 480)


func test_vehicle_truck_and_elves_count_too() -> void:
	GameState.order = _order("pine", 30)
	Wood.add(GameState, "vehicle_load", "pine", 5)
	GameState.sell_vehicle_load()
	assert_eq(Orders.delivered(GameState.order), 5, "Rückewagen")
	GameState.truck = TruckSim.create(Vector3.ZERO, 0.0)
	Wood.add(GameState.truck, "boards", "pine", 8)
	GameState._sell_truck_load()
	assert_eq(Orders.delivered(GameState.order), 7, "LKW mit Brettern")
	GameState.deliver_from_elf(3, {"pine": 2})
	assert_eq(Orders.delivered(GameState.order), 9, "Elf ohne Polter")


func test_elf_finishing_an_order_gets_the_bonus() -> void:
	GameState.order = _order("pine", 2)
	GameState.deliver_from_elf(2, {"pine": 2})
	assert_eq(GameState.money, 24)
	assert_eq(GameState.orders_done, 1)


func test_wood_put_into_the_storage_does_not_count_yet() -> void:
	GameState.order = _order("pine", 2)
	GameState.money = Balance.BUILDINGS["storage"]["cost"]
	GameState.place_building("storage", Vector3(30.0, 0.0, 0.0), 0.0)
	GameState.deliver_from_elf(2, {"pine": 2})
	assert_eq(Orders.delivered(GameState.order), 0)


# --- Spielstand ---

func test_order_survives_saving() -> void:
	GameState.tool_level = 2
	GameState.order = {"kind": "oak", "count": 12, "parts": 9}
	GameState.orders_done = 4
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.order.is_empty())
	assert_eq(GameState.orders_done, 0)
	assert_true(GameState.load_game())
	assert_eq(GameState.order, {"kind": "oak", "count": 12, "parts": 9})
	assert_eq(GameState.orders_done, 4)


func test_old_save_gets_an_order() -> void:
	GameState.tool_level = 2
	GameState.save_game()
	var data := SaveFile.read(TEST_SAVE)
	data.erase("order")
	data.erase("orders_done")
	SaveFile.write(TEST_SAVE, data)
	assert_true(GameState.load_game())
	assert_eq(GameState.order["count"], Balance.ORDER_SIZES[0])


func test_ready_made_test_saves_have_an_order() -> void:
	DevTools.reset()
	DevTools.test_save_path = TEST_SAVE
	DevTools.toggle(true)
	assert_true(DevTools.load_preset(1))
	assert_false(GameState.order.is_empty())
	DevTools.reset()


func test_broken_orders_are_ignored() -> void:
	for broken: Variant in [null, 5, [], {}, {"kind": "palm", "count": 3, "parts": 0}, {"kind": "fir", "count": "x", "parts": 0},
			{"kind": "fir", "count": 0, "parts": 0}, {"kind": "fir", "count": 3}]:
		assert_eq(Orders.from_save(broken), {})
	assert_eq(Orders.from_save({"kind": "fir", "count": 3.0, "parts": 99.0})["parts"], 11, "Voll wird er erst durch einen Verkauf")


func test_loading_replaces_an_order_nobody_can_fill() -> void:
	var plan := ForestPlan.trees(7)
	for i in plan.size():
		if plan[i]["kind"] == "oak":
			GameState.felled.append(i)
	GameState.tool_level = 3
	GameState.order = _order("oak", 12)
	GameState.save_game()
	assert_true(GameState.load_game())
	assert_ne(GameState.order["kind"], "oak")
