extends GutTest
## Unit-Tests dafür, was ein Elf als Nächstes tut und wie er arbeitet (P4-01). Die Regeln stehen in docs/specs/elfen.md.

const FLAG := Vector3(30.0, 0.0, 0.0)
const HOME := Vector3(12.0, 0.0, 0.0)
const DROP := Vector3(0.0, 0.0, 20.0)
const TREE := 100
const LOG := 200

var _work: Dictionary = Balance.ELF_WORK
var _carry: int = Balance.ELF_WORK["carry"]
var _radius: float = Balance.ELF_WORK["radius"]


func _things(first_id: int, spots: Array) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in spots.size():
		found.append({"id": first_id + i, "at": spots[i]})
	return found


func _world(trees := [], logs := [], changes := {}) -> Dictionary:
	var world := {
		"flag": FLAG, "trees": _things(TREE, trees), "logs": _things(LOG, logs), "taken": [] as Array[int],
		"home": HOME, "drop": DROP, "drop_look": DROP, "drop_full": false, "paused": false,
	}
	world.merge(changes, true)
	return world


func _elf(at := HOME, logs := 0) -> Dictionary:
	var elf := ElfSim.create(at, 0.0)
	elf["logs"] = logs
	return elf


## Setzt die gerade Linie als Strecke ein, wie es sonst die Wegsuche tut.
func _send(elf: Dictionary) -> void:
	elf["route"] = PackedVector2Array([TruckSim.flat(elf["position"]), TruckSim.flat(elf["goal"])])


## Rechnet weiter, bis das Ereignis kommt. Gibt die Sekunden zurück oder INF.
func _until(elf: Dictionary, event: ElfSim.Event, target_there := true, limit := 200.0) -> float:
	var time := 0.0
	while time < limit:
		time += 0.05
		if ElfSim.step(elf, 0.05, target_there, false) == event:
			return time
	return INF


func _until_task(elf: Dictionary, task: ElfSim.Task, target_there := true, paused := false, limit := 200.0) -> float:
	var time := 0.0
	while time < limit:
		if elf["task"] == task:
			return time
		time += 0.05
		ElfSim.step(elf, 0.05, target_there, paused)
	return INF


# --- Was als Nächstes dran ist ---

func test_goes_to_the_nearest_tree() -> void:
	var elf := _elf()
	assert_true(ElfSim.choose(elf, _world([FLAG + Vector3(5, 0, 0), FLAG + Vector3(-10, 0, 0)])))
	assert_eq(elf["task"], ElfSim.Task.TO_TREE)
	assert_eq(elf["target"], TREE + 1)


func test_stands_beside_the_tree_on_its_own_side() -> void:
	var elf := _elf()
	ElfSim.choose(elf, _world([FLAG]))
	assert_almost_eq(elf["goal"].distance_to(FLAG), ElfSim.REACH_TREE, 0.01)
	assert_lt(elf["goal"].distance_to(HOME), FLAG.distance_to(HOME))


func test_logs_on_the_ground_come_before_trees() -> void:
	var elf := _elf()
	ElfSim.choose(elf, _world([HOME + Vector3(3, 0, 0)], [FLAG]))
	assert_eq(elf["task"], ElfSim.Task.TO_LOG)
	assert_eq(elf["target"], LOG)


func test_full_hands_go_to_the_drop() -> void:
	var elf := _elf(FLAG, _carry)
	ElfSim.choose(elf, _world([FLAG], [FLAG]))
	assert_eq(elf["task"], ElfSim.Task.TO_DROP)
	assert_eq(elf["goal"], DROP)


func test_half_full_takes_only_logs_close_by() -> void:
	var near := _elf(FLAG, 1)
	ElfSim.choose(near, _world([], [FLAG + Vector3(_work["log_reach"] - 1.0, 0, 0)]))
	assert_eq(near["task"], ElfSim.Task.TO_LOG)
	var far := _elf(FLAG, 1)
	ElfSim.choose(far, _world([], [FLAG + Vector3(_work["log_reach"] + 1.0, 0, 0)]))
	assert_eq(far["task"], ElfSim.Task.TO_DROP)


func test_never_fells_with_logs_in_hand() -> void:
	var elf := _elf(FLAG, 1)
	ElfSim.choose(elf, _world([FLAG + Vector3(2, 0, 0)]))
	assert_eq(elf["task"], ElfSim.Task.TO_DROP)


func test_trees_outside_the_territory_do_not_count() -> void:
	var elf := _elf()
	ElfSim.choose(elf, _world([FLAG + Vector3(_radius + 0.5, 0, 0)]))
	assert_eq(elf["task"], ElfSim.Task.REST)


func test_logs_count_a_bit_beyond_the_edge() -> void:
	var elf := _elf()
	ElfSim.choose(elf, _world([], [FLAG + Vector3(_radius + _work["log_reach"] - 0.5, 0, 0)]))
	assert_eq(elf["task"], ElfSim.Task.TO_LOG)
	elf = _elf()
	ElfSim.choose(elf, _world([], [FLAG + Vector3(_radius + _work["log_reach"] + 0.5, 0, 0)]))
	assert_eq(elf["task"], ElfSim.Task.REST)


func test_what_another_elf_is_after_is_taken() -> void:
	var elf := _elf()
	var world := _world([FLAG, FLAG + Vector3(9, 0, 0)], [FLAG])
	world["taken"] = [TREE, LOG] as Array[int]
	ElfSim.choose(elf, world)
	assert_eq(elf["target"], TREE + 1)


func test_without_work_goes_home_and_rests() -> void:
	var elf := _elf(FLAG)
	ElfSim.choose(elf, _world())
	assert_eq(elf["task"], ElfSim.Task.TO_HOME)
	_send(elf)
	assert_lt(_until_task(elf, ElfSim.Task.REST), 20.0)
	assert_lt(elf["position"].distance_to(HOME), 0.1)


func test_resting_elf_looks_for_work_every_second_and_stays_if_there_is_none() -> void:
	var elf := _elf()
	ElfSim.choose(elf, _world())
	assert_false(ElfSim.wants_job(elf))
	for i in 25:
		ElfSim.step(elf, 0.05, true, false)
	assert_true(ElfSim.wants_job(elf))
	assert_false(ElfSim.choose(elf, _world()), "Ohne Arbeit braucht er keinen neuen Weg")
	assert_false(ElfSim.wants_job(elf))
	assert_true(ElfSim.choose(elf, _world([FLAG])))
	assert_eq(elf["task"], ElfSim.Task.TO_TREE)


# --- Fällen, aufheben, wegbringen ---

func test_walks_at_the_speed_from_the_balance() -> void:
	var elf := _elf(Vector3.ZERO)
	elf["task"] = ElfSim.Task.TO_DROP
	elf["goal"] = Vector3(30.0, 0.0, 0.0)
	_send(elf)
	assert_almost_eq(_until_task(elf, ElfSim.Task.WAIT), 30.0 / float(_work["speed"]), 0.2)


func test_hits_add_up_to_exactly_one_tree() -> void:
	var elf := _elf()
	elf["task"] = ElfSim.Task.FELL
	var damage := 0.0
	var seconds := 0.0
	while damage < Balance.TREE_HP - 0.001 and seconds < 100.0:
		seconds += 0.05
		if ElfSim.step(elf, 0.05, true, false) == ElfSim.Event.HIT:
			damage += ElfSim.hit_damage()
	assert_almost_eq(seconds, float(_work["fell_seconds"]), 0.5)


func test_waits_until_the_tree_has_fallen() -> void:
	var elf := _elf()
	elf["task"] = ElfSim.Task.FELL
	ElfSim.step(elf, 0.05, false, false)
	assert_eq(elf["task"], ElfSim.Task.WATCH)
	ElfSim.step(elf, 1.0, true, false)
	assert_eq(elf["task"], ElfSim.Task.WATCH, "Er kippt noch")
	ElfSim.step(elf, 0.05, false, false)
	assert_eq(elf["task"], ElfSim.Task.SEEK)


func test_does_not_watch_forever() -> void:
	var elf := _elf()
	elf["task"] = ElfSim.Task.WATCH
	assert_lt(_until_task(elf, ElfSim.Task.SEEK, true), 15.0)


func test_seeks_again_when_the_target_is_gone_on_the_way() -> void:
	for spots: Array in [[[FLAG], []], [[], [FLAG]]]:
		var elf := _elf()
		ElfSim.choose(elf, _world(spots[0], spots[1]))
		_send(elf)
		ElfSim.step(elf, 0.05, false, false)
		assert_eq(elf["task"], ElfSim.Task.SEEK)


func test_picks_up_one_log_and_looks_for_the_next() -> void:
	var elf := _elf(FLAG)
	ElfSim.choose(elf, _world([], [FLAG + Vector3(2, 0, 0)]))
	_send(elf)
	assert_lt(_until(elf, ElfSim.Event.PICKED), 5.0)
	assert_eq(elf["logs"], 1)
	assert_eq(elf["task"], ElfSim.Task.SEEK)


func test_log_taken_by_the_player_is_not_counted() -> void:
	var elf := _elf(FLAG)
	ElfSim.choose(elf, _world([], [FLAG]))
	_send(elf)
	_until_task(elf, ElfSim.Task.PICK)
	assert_eq(_until(elf, ElfSim.Event.PICKED, false, 3.0), INF)
	assert_eq(elf["logs"], 0)


func test_waits_with_the_rest_until_there_is_room() -> void:
	var elf := _elf(DROP, _carry)
	ElfSim.choose(elf, _world())
	_send(elf)
	assert_lt(_until(elf, ElfSim.Event.DELIVER), 2.0)
	ElfSim.delivered(elf, 1, false)
	assert_eq(elf["logs"], _carry - 1)
	assert_eq(elf["task"], ElfSim.Task.WAIT)
	assert_lt(_until(elf, ElfSim.Event.DELIVER), 2.0, "Er versucht es wieder")
	ElfSim.delivered(elf, _carry - 1, false)
	assert_eq(elf["logs"], 0)
	assert_eq(elf["task"], ElfSim.Task.SEEK)


# --- Pause ---

func test_break_stops_felling_and_fetching() -> void:
	for task: ElfSim.Task in [ElfSim.Task.TO_TREE, ElfSim.Task.FELL, ElfSim.Task.TO_LOG, ElfSim.Task.PICK]:
		var elf := _elf(FLAG)
		elf["task"] = task
		elf["goal"] = FLAG + Vector3(9, 0, 0)
		_send(elf)
		assert_eq(ElfSim.step(elf, 0.05, true, true), ElfSim.Event.NONE)
		assert_eq(elf["task"], ElfSim.Task.SEEK)


func test_on_a_break_empty_hands_go_home() -> void:
	var elf := _elf(FLAG)
	ElfSim.choose(elf, _world([FLAG], [FLAG], {"paused": true}))
	assert_eq(elf["task"], ElfSim.Task.TO_HOME)


func test_on_a_break_logs_in_hand_are_still_delivered() -> void:
	var elf := _elf(FLAG, 1)
	ElfSim.choose(elf, _world([], [FLAG], {"paused": true}))
	assert_eq(elf["task"], ElfSim.Task.TO_DROP)


func test_on_a_break_nobody_waits_at_a_full_storage() -> void:
	var elf := _elf(DROP, 2)
	elf["task"] = ElfSim.Task.WAIT
	ElfSim.delivered(elf, 0, true)
	assert_eq(elf["task"], ElfSim.Task.SEEK)
	ElfSim.choose(elf, _world([], [], {"paused": true, "drop_full": true}))
	assert_eq(elf["task"], ElfSim.Task.TO_HOME)
	assert_eq(elf["logs"], 2)


# --- Wohin mit dem Holz ---

func test_drop_without_storage_is_at_the_edge_of_the_centre() -> void:
	var at := ElfSim.drop_place(Vector3(40.0, 0.0, 0.0), 0, {})
	assert_almost_eq(at.length(), ElfSim.CENTRE_RADIUS, 0.01)
	assert_gt(at.x, 0.0, "Auf der Seite, von der er kommt")


func test_drop_at_the_storage_is_on_the_near_side_and_each_has_a_place() -> void:
	var storage := {"type": "storage", "position": [20.0, 0.0, 20.0], "rotation": PI / 2.0, "input": 0, "level": 0}
	var center := Vector3(20.0, 0.0, 20.0)
	var from := center + Vector3(30.0, 0.0, 0.0)
	var first := ElfSim.drop_place(from, 0, storage)
	var second := ElfSim.drop_place(from, 1, storage)
	assert_almost_eq(first.x - center.x, ElfSim.STORAGE_OFFSET, 0.01, "Vorn, dem Elf zugewandt")
	assert_gt(first.distance_to(second), 0.7)
	assert_lt(ElfSim.drop_place(center - Vector3(30.0, 0.0, 0.0), 0, storage).x, center.x, "Von der anderen Seite: hinten")


# --- Zustand der Mannschaft und Balance ---

func test_crew_is_out_of_work_only_when_all_are_home() -> void:
	var resting := _elf()
	resting["task"] = ElfSim.Task.REST
	var walking := _elf()
	walking["task"] = ElfSim.Task.TO_HOME
	var busy := _elf()
	busy["task"] = ElfSim.Task.FELL
	assert_true(ElfSim.out_of_work([resting, walking]))
	assert_false(ElfSim.out_of_work([resting, busy]))
	assert_false(ElfSim.out_of_work([]))


func test_only_elves_at_the_drop_count_as_waiting() -> void:
	var waiting := _elf()
	waiting["task"] = ElfSim.Task.WAIT
	assert_eq(ElfSim.waiting([waiting, _elf(), waiting]), 2)


func test_an_elf_earns_more_than_the_wage_even_on_long_ways() -> void:
	var near := ElfSim.income_per_minute(15.0)
	var far := ElfSim.income_per_minute(45.0)
	assert_between(near, 22.0, 28.0, "Fahne nah")
	assert_between(far, 12.0, 16.0, "Fahne weit weg")
	assert_gt(far, float(Balance.ELF["wage"]) * 60.0 / float(Balance.ELF["payday"]))


func test_felling_by_hand_stays_faster_than_an_elf() -> void:
	assert_gt(float(_work["fell_seconds"]), Balance.seconds_per_tree(0))


# --- Abgeben ---

func _storage_in_game(logs: int) -> void:
	GameState.buildings.append({
		"type": "storage", "position": [30.0, 0.0, 30.0], "rotation": 0.0, "input": logs, "output": 0,
		"progress": 0.0, "level": 0,
	})


func after_each() -> void:
	GameState.new_game()


func test_storage_takes_only_what_fits() -> void:
	GameState.new_game()
	var places: int = Balance.BUILDINGS["storage"]["input_storage"]
	_storage_in_game(places - 2)
	assert_eq(GameState.deliver_from_elf(3), 2)
	assert_eq(GameState.buildings[0]["input"], places)
	assert_eq(GameState.deliver_from_elf(1), 0)
	assert_eq(GameState.money, 0)


func test_without_a_storage_the_centre_buys_at_its_price() -> void:
	GameState.new_game()
	GameState.hut_level = 1
	watch_signals(GameState)
	assert_eq(GameState.deliver_from_elf(3), 3)
	assert_eq(GameState.money, roundi(3 * Balance.LOG_PRICE * GameState.price_factor()))
	assert_signal_not_emitted(GameState, "payout")


func test_moving_the_flag_stops_only_work_in_the_old_territory() -> void:
	for task: ElfSim.Task in [ElfSim.Task.TO_TREE, ElfSim.Task.FELL, ElfSim.Task.TO_LOG]:
		var elf := _elf()
		elf["task"] = task
		elf["target"] = TREE
		ElfSim.think_again(elf)
		assert_true(ElfSim.wants_job(elf))
		assert_eq(elf["target"], 0)
	for task: ElfSim.Task in [ElfSim.Task.TO_DROP, ElfSim.Task.WAIT, ElfSim.Task.WATCH]:
		var elf := _elf(HOME, 3)
		elf["task"] = task
		ElfSim.think_again(elf)
		assert_eq(elf["task"], task, "Holz in der Hand kommt noch weg")
