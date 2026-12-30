extends GutTest
## Unit-Tests für das Fertighaus-Werk (P5-01): wie ein Haus wächst, verkauft oder behalten wird.
## Die Regeln stehen in docs/specs/schreinerei.md.

const TEST_SAVE := "user://unit_test_house_works_save.json"
const SPOT := Vector3(40.0, 0.0, 30.0)
const HOUSE_SPOT := Vector3(-40.0, 0.0, 30.0)
const STEP := 0.25

var _real_save_path: String
var _recipe: Dictionary = Balance.BUILDINGS["house_works"]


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


## Baut ein Werk mit diesem Vorrat aus Tanne. Danach ist kein Geld übrig.
func _works(boards := 0, furniture := 0) -> Dictionary:
	GameState.money = _recipe["cost"]
	assert_true(GameState.place_building("house_works", SPOT, 0.0))
	var works := GameState.buildings[-1]
	Wood.add(works, "input", "fir", boards)
	Wood.add(works, "furniture", "fir", furniture)
	return works


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		GameState.tick_buildings(STEP)


## Ein Werk, auf dessen Hof gerade ein Haus fertig geworden ist.
func _ready_works() -> Dictionary:
	var works := _works(60, 4)
	_run(60.0)
	return works


# --- Bauen ---

func test_a_house_needs_sixty_boards_four_pieces_and_a_minute() -> void:
	assert_eq(HouseSim.total("boards"), 60)
	assert_eq(HouseSim.total("furniture"), 4)
	var works := _works(60, 4)
	_run(59.0)
	assert_false(HouseSim.is_ready(works))
	_run(1.0)
	assert_true(HouseSim.is_ready(works))
	assert_eq(works["input"], 0)
	assert_eq(works["furniture"], 0)


func test_stages_are_the_chosen_ones() -> void:
	var works := _works(60, 4)
	var seen: Array[int] = [HouseSim.stage(works)]
	for seconds: float in [15.0, 20.0, 15.0, 10.0]:
		_run(seconds)
		seen.append(HouseSim.stage(works))
	assert_eq(seen, [
		HouseSim.Stage.FLOOR, HouseSim.Stage.WALLS, HouseSim.Stage.ROOF, HouseSim.Stage.FURNITURE, HouseSim.Stage.READY,
	] as Array[int])


func test_building_stops_where_the_boards_end_and_goes_on_later() -> void:
	var works := _works(15)
	_run(40.0)
	assert_eq(HouseSim.stage(works), HouseSim.Stage.WALLS, "Der Boden liegt, für die Wände fehlt alles")
	assert_eq(works["used"], 15)
	assert_false(FactorySim.can_work(works))
	Wood.add(works, "input", "fir", 21)
	assert_true(FactorySim.can_work(works))
	_run(20.0)
	assert_eq(HouseSim.stage(works), HouseSim.Stage.ROOF)


func test_furniture_waits_until_every_board_is_built_in() -> void:
	var works := _works(30, 4)
	_run(120.0)
	assert_eq(works["used"], 30)
	assert_eq(works["furniture"], 4, "Ohne Dach kommt nichts hinein")
	assert_eq(works["fitted"], 0)


func test_the_board_counts_built_in_and_stored_but_never_too_much() -> void:
	var works := _works(100, 6)
	assert_eq(HouseSim.shown(works, "boards"), 60)
	assert_eq(HouseSim.shown(works, "furniture"), 4)
	works["input"] = 10
	works["used"] = 20
	works["furniture"] = 1
	assert_eq(HouseSim.shown(works, "boards"), 30)
	assert_eq(HouseSim.shown(works, "furniture"), 1)
	assert_eq(HouseSim.missing(works, "boards"), 30)
	assert_eq(HouseSim.missing(works, "furniture"), 3)


func test_missing_means_the_next_house_once_this_one_is_ready() -> void:
	var works := _works(70, 4)
	_run(60.0)
	assert_true(HouseSim.is_ready(works))
	assert_eq(HouseSim.missing(works, "boards"), 50, "Zehn Bretter liegen schon für das nächste da")
	assert_eq(HouseSim.shown(works, "boards"), 60, "Die Tafel zeigt noch das fertige")


# --- Verkaufen ---

func test_a_ready_house_is_sold_for_twice_what_is_in_it() -> void:
	var works := _ready_works()
	assert_eq(HouseSim.price(works), 744)
	watch_signals(GameState)
	_run(9.5)
	assert_eq(GameState.money, 0, "Zehn Sekunden Zeit, es sich anders zu überlegen")
	_run(0.5)
	assert_eq(GameState.money, 744)
	assert_signal_emitted(GameState, "payout")
	assert_signal_emitted(GameState, "house_sold")
	assert_eq(works["used"], 0, "Der Hof ist frei für das nächste")
	assert_eq(works["fitted"], 0)


func test_expensive_wood_makes_an_expensive_house() -> void:
	var works := _works()
	Wood.add(works, "input", "oak", 60)
	Wood.add(works, "furniture", "birch", 3)
	Wood.add(works, "furniture", "oak", 1)
	_run(60.0)
	assert_eq(HouseSim.price(works), 2 * (60 * 15 + 3 * 80 + 240))


func test_the_centre_level_counts_for_houses_too() -> void:
	var works := _ready_works()
	GameState.hut_level = Balance.HUT_LEVELS.size() - 1
	_run(10.0)
	assert_eq(GameState.money, 1488)
	assert_false(HouseSim.is_ready(works))


func test_nothing_is_built_while_a_ready_house_stands_there() -> void:
	var works := _works(100, 8)
	_run(65.0)
	assert_true(HouseSim.is_ready(works))
	assert_eq(works["input"], 40)
	assert_false(FactorySim.can_work(works))
	_run(5.0 + 4.0)
	assert_eq(works["used"], 4, "Nach dem Verkauf geht es von vorn los")


func test_the_lowloader_waits_for_the_truck() -> void:
	var works := _ready_works()
	GameState.truck = TruckSim.create(Vector3(60.0, 0.0, 60.0), 0.0)
	GameState.truck["stop"] = TruckSim.Stop.HOUSE_WORKS
	_run(30.0)
	assert_true(HouseSim.is_ready(works))
	assert_eq(GameState.money, 0)
	GameState.truck["stop"] = TruckSim.Stop.HUT
	_run(10.0)
	assert_eq(GameState.money, 744)


func test_a_lowloader_on_the_yard_finishes_its_job() -> void:
	# Sonst bliebe er mitten in der Fahrt stehen, bis der Holz-LKW wieder weg ist.
	_ready_works()
	_run(_recipe["sell_seconds"] - _recipe["pickup_seconds"] + 0.5)
	GameState.truck = TruckSim.create(Vector3(60.0, 0.0, 60.0), 0.0)
	GameState.truck["stop"] = TruckSim.Stop.HOUSE_WORKS
	_run(_recipe["pickup_seconds"])
	assert_eq(GameState.money, 744)


func test_a_sold_house_counts_for_the_order_board_by_board() -> void:
	_ready_works()
	GameState.order = {"kind": "fir", "count": 30, "parts": 0}
	_run(10.0)
	assert_eq(GameState.order["parts"], 60 + 4 * 8)


# --- Behalten ---

func test_a_kept_house_is_not_sold() -> void:
	var works := _works(60, 4)
	assert_true(GameState.keep_house(0, true), "Geht schon, während es noch wächst")
	_run(120.0)
	assert_true(HouseSim.is_ready(works))
	assert_eq(GameState.money, 0)


func test_keeping_can_be_taken_back_while_it_grows() -> void:
	_works(60, 4)
	GameState.keep_house(0, true)
	_run(30.0)
	assert_true(GameState.keep_house(0, false))
	_run(40.0)
	assert_eq(GameState.money, 744)


func test_a_ready_kept_house_stays_kept() -> void:
	var works := _works(60, 4)
	GameState.keep_house(0, true)
	_run(60.0)
	assert_false(GameState.keep_house(0, false))
	assert_true(works["kept"])


func test_placing_the_house_is_free_and_clears_the_yard() -> void:
	var works := _ready_works()
	GameState.keep_house(0, true)
	assert_true(GameState.place_house(HOUSE_SPOT, 0.0))
	assert_eq(GameState.money, 0)
	assert_eq(GameState.buildings[-1]["type"], "elf_house")
	assert_eq(works["used"], 0)
	assert_eq(works["fitted"], 0)
	assert_false(works["kept"], "Das nächste wird wieder verkauft")


func test_no_house_to_place_before_one_is_ready() -> void:
	_works(60, 4)
	GameState.keep_house(0, true)
	assert_false(GameState.place_house(HOUSE_SPOT, 0.0))
	assert_eq(GameState.buildings.size(), 1)


func test_a_house_can_not_be_bought() -> void:
	GameState.money = 100000
	assert_false(GameState.place_building("elf_house", HOUSE_SPOT, 0.0))


func test_the_own_house_has_four_empty_places() -> void:
	_ready_works()
	GameState.keep_house(0, true)
	GameState.place_house(HOUSE_SPOT, 0.0)
	assert_eq(Crew.free_places(GameState.buildings[1]), 4)
	assert_eq(Crew.count(GameState.buildings), 0, "Einstellen muss man sie wie immer")
	GameState.money = Balance.ELF["cost"]
	assert_true(GameState.hire_elf(1))
	assert_eq(Crew.count(GameState.buildings), 1)
	assert_eq(Crew.places(GameState.buildings), 4)
	assert_eq(Machines.hut_with_elf(Vector3.ZERO, GameState.buildings), 1, "Er kann auch den Harvester fahren")


func test_three_own_houses_are_the_limit() -> void:
	var works := _works()
	for i in 3:
		works["used"] = 60
		works["fitted"] = 4
		assert_true(GameState.keep_house(0, true))
		assert_true(GameState.place_house(HOUSE_SPOT + Vector3(0.0, 0.0, i * 14.0), 0.0))
	assert_false(HouseSim.may_keep(GameState.buildings))
	assert_false(GameState.keep_house(0, true))
	assert_false(works["kept"])


# --- Spielstand ---

func test_a_half_built_house_survives_saving() -> void:
	var works := _works(40, 3)
	Wood.add(works, "input", "oak", 5)
	Wood.add(works, "furniture", "birch", 2)
	GameState.keep_house(0, true)
	_run(20.5)
	var before := works.duplicate(true)
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	var after := GameState.buildings[0]
	for key: String in ["input", "furniture", "used", "fitted"]:
		assert_eq(Wood.tally(after, key), Wood.tally(before, key), key)
	assert_almost_eq(float(after["progress"]), float(before["progress"]), 0.001)
	assert_true(after["kept"])


func test_the_time_until_the_sale_survives_saving() -> void:
	_ready_works()
	_run(4.0)
	GameState.save_game()
	assert_true(GameState.load_game())
	assert_almost_eq(float(GameState.buildings[0]["waited"]), 4.0, 0.001)


func test_broken_values_are_cut_to_the_limits() -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "buildings": [{
		"type": "house_works", "position": [40.0, 0.0, 30.0], "input": 9999, "furniture": 99, "used": 400, "fitted": -3,
		"waited": -8.0, "kept": 1,
	}, {"type": "house_works", "position": [60.0, 0.0, 30.0], "furniture": "kaputt", "used": 10, "fitted": 4}]}))
	file.close()
	assert_true(GameState.load_game())
	var works := GameState.buildings[0]
	assert_eq(works["input"], _recipe["input_storage"])
	assert_eq(works["furniture"], _recipe["furniture_storage"])
	assert_eq(works["used"], 60)
	assert_eq(works["fitted"], 0)
	assert_eq(works["waited"], 0.0)
	var other := GameState.buildings[1]
	assert_eq(other["furniture"], 0)
	assert_eq(other["fitted"], 0, "Möbel stehen nur in einem Haus mit Dach")


func test_nothing_is_sold_in_the_main_menu() -> void:
	_ready_works()
	GameState.in_main_menu = true
	_run(30.0)
	GameState.in_main_menu = false
	assert_eq(GameState.money, 0)


# --- Bauplatz ---

func test_most_buildings_need_one_free_spot() -> void:
	assert_eq(FactorySim.spots("sawmill", Vector3(30.0, 0.0, 20.0), 1.0), [Vector2(30.0, 20.0)] as Array[Vector2])


func test_the_works_need_room_for_hall_yard_and_exit() -> void:
	var none: Array[Vector2] = []
	var at := Vector3(40.0, 0.0, 40.0)
	assert_true(FactorySim.fits("house_works", at, 0.0, none, none))
	for tree: Vector2 in [Vector2(40.0, 32.5), Vector2(40.0, 44.0), Vector2(40.0, 54.0), Vector2(33.0, 36.0), Vector2(47.0, 44.0)]:
		assert_false(FactorySim.fits("house_works", at, 0.0, [tree] as Array[Vector2], none), "Baum bei %s" % tree)
	assert_true(FactorySim.fits("house_works", at, 0.0, [Vector2(40.0, 28.0)] as Array[Vector2], none), "Hinter der Halle")


func test_the_works_turn_with_their_yard() -> void:
	var none: Array[Vector2] = []
	var at := Vector3(40.0, 0.0, 40.0)
	var tree: Array[Vector2] = [Vector2(54.0, 40.0)]
	assert_true(FactorySim.fits("house_works", at, 0.0, tree, none))
	assert_false(FactorySim.fits("house_works", at, PI / 2.0, tree, none), "Jetzt zeigt die Ausfahrt nach rechts")


func test_other_buildings_keep_their_distance_to_the_whole_works() -> void:
	GameState.money = _recipe["cost"]
	GameState.place_building("house_works", Vector3(40.0, 0.0, 40.0), 0.0)
	var taken := FactorySim.occupied(GameState.buildings)
	var none: Array[Vector2] = []
	assert_false(FactorySim.fits("sawmill", Vector3(40.0, 0.0, 60.0), 0.0, none, taken), "Zehn Meter vor der Ausfahrt")
	assert_true(FactorySim.fits("sawmill", Vector3(40.0, 0.0, 62.5), 0.0, none, taken))


func test_everyone_learns_which_building_worked() -> void:
	# Sonst flögen am Sägewerk Späne, wenn in der Schreinerei ein Stuhl fertig wird.
	for type: String in ["sawmill", "carpentry"]:
		GameState.money = Balance.BUILDINGS[type]["cost"]
		GameState.place_building(type, Vector3(30.0, 0.0, 30.0), 0.0)
	GameState.buildings[1]["input"] = 8
	watch_signals(GameState)
	GameState.tick_buildings(10.0)
	assert_signal_emit_count(GameState, "building_worked", 1)
	assert_signal_emitted_with_parameters(GameState, "building_worked", [1])
