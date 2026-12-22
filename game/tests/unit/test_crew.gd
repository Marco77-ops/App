extends GutTest
## Unit-Tests für Elfen einstellen, Lohn und Pause (P4-02). Die Regeln stehen in docs/specs/elfenhuette.md.

const TEST_SAVE := "user://unit_test_crew_save.json"
const HUT := "elf_hut"

var _real_save_path: String
var _cost: int = Balance.ELF["cost"]
var _wage: int = Balance.ELF["wage"]
var _payday: float = Balance.ELF["payday"]
var _places: int = Balance.BUILDINGS[HUT]["places"]


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.in_main_menu = false
	GameState.new_game()


func after_all() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = _real_save_path


## Baut eine Hütte mit so vielen Elfen und lässt danach genau "money" auf dem Konto. Die Elfen haben
## schon Holz für ihren ersten Lohn gebracht, sonst liefe die Lohnuhr noch nicht.
func _hut(elves := 0, money := 0) -> int:
	GameState.money = Balance.BUILDINGS[HUT]["cost"]
	assert_true(GameState.place_building(HUT, Vector3(30.0 + GameState.buildings.size() * 15.0, 0.0, 30.0), 0.0))
	var index := GameState.buildings.size() - 1
	for i in elves:
		GameState.money = _cost
		assert_true(GameState.hire_elf(index))
	if elves > 0:
		GameState.deliver_from_elf(_logs_for_wages(elves))
	GameState.money = money
	return index


## So viele Tannenstämme decken einen Zahltag für so viele Elfen.
func _logs_for_wages(elves: int) -> int:
	return ceili(float(Crew.wages(elves)) / Balance.LOG_PRICE)


## Eine Hütte mit Elfen, die noch kein Holz abgeliefert haben.
func _fresh_hut(elves: int, money: int) -> void:
	var index := _hut()
	for i in elves:
		GameState.money = _cost
		assert_true(GameState.hire_elf(index))
	GameState.money = money


# --- Einstellen ---

func test_new_hut_is_empty() -> void:
	var index := _hut()
	assert_eq(GameState.buildings[index]["elves"], 0)
	assert_eq(Crew.count(GameState.buildings), 0)
	assert_eq(Crew.free_places(GameState.buildings[index]), _places)


func test_hiring_costs_money_and_takes_a_place() -> void:
	var index := _hut(0, _cost + 7)
	watch_signals(GameState)
	assert_true(GameState.hire_elf(index))
	assert_eq(GameState.money, 7)
	assert_eq(GameState.buildings[index]["elves"], 1)
	assert_signal_emitted(GameState, "bought")


func test_no_hiring_without_money() -> void:
	var index := _hut(0, _cost - 1)
	assert_false(GameState.hire_elf(index))
	assert_eq(GameState.money, _cost - 1)
	assert_eq(Crew.count(GameState.buildings), 0)


func test_no_hiring_into_a_full_hut() -> void:
	var index := _hut(_places, 5000)
	assert_false(GameState.hire_elf(index))
	assert_eq(GameState.money, 5000)
	assert_eq(GameState.buildings[index]["elves"], _places)


func test_no_hiring_at_other_buildings_or_unknown_numbers() -> void:
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", Vector3(30.0, 0.0, 30.0), 0.0)
	GameState.money = 5000
	assert_false(GameState.hire_elf(0))
	assert_false(GameState.hire_elf(-1))
	assert_false(GameState.hire_elf(7))
	assert_eq(GameState.money, 5000)


func test_no_more_huts_than_allowed() -> void:
	for i in Balance.BUILDINGS[HUT]["most"]:
		_hut()
	GameState.money = 100000
	assert_false(GameState.place_building(HUT, Vector3(0.0, 0.0, 60.0), 0.0))
	assert_eq(GameState.money, 100000)


# --- Lohn ---

func test_no_wages_without_elves() -> void:
	_hut(0, 100)
	GameState.tick_wages(_payday * 3.0)
	assert_eq(GameState.money, 100)
	assert_false(GameState.elves_paused)


func test_no_wages_before_the_first_wood() -> void:
	_fresh_hut(4, 0)
	GameState.tick_wages(_payday * 5.0)
	assert_false(GameState.elves_paused, "Sonst säßen sie da, bevor sie etwas verdienen konnten")
	assert_eq(GameState.money, 0)


func test_an_empty_delivery_does_not_start_the_clock() -> void:
	_fresh_hut(1, 100)
	GameState.deliver_from_elf(0)
	GameState.tick_wages(_payday * 2.0)
	assert_eq(GameState.money, 100)


func test_wood_into_the_storage_starts_the_clock_too() -> void:
	_fresh_hut(1, 0)
	GameState.money = Balance.BUILDINGS["storage"]["cost"]
	assert_true(GameState.place_building("storage", Vector3(-30.0, 0.0, 30.0), 0.0))
	GameState.money = 100
	assert_eq(GameState.deliver_from_elf(3), 3)
	GameState.tick_wages(_payday)
	assert_eq(GameState.money, 100 - _wage)


func test_later_elves_do_not_stop_the_clock() -> void:
	var index := _hut(1, _cost + 100)
	GameState.tick_wages(_payday * 0.5)
	GameState.hire_elf(index)
	GameState.tick_wages(_payday * 0.5)
	assert_eq(GameState.money, 100 - 2 * _wage)


## Eine einzelne Tanne bringt vier Elfen nicht über den Zahltag. Säßen sie danach alle, käme nie wieder Geld.
func test_wood_worth_less_than_the_wages_does_not_start_the_clock() -> void:
	_fresh_hut(4, 0)
	GameState.deliver_from_elf(_logs_for_wages(4) - 1)
	GameState.money = 0
	GameState.tick_wages(_payday * 2.0)
	assert_false(GameState.elves_paused)
	GameState.deliver_from_elf(1)
	GameState.money = 100
	GameState.tick_wages(_payday)
	assert_eq(GameState.money, 100 - 4 * _wage, "Die Lieferungen zählen zusammen")


func test_precious_wood_starts_the_clock_sooner() -> void:
	_fresh_hut(2, 0)
	GameState.deliver_from_elf(1, {"oak": 1})
	GameState.money = 100
	GameState.tick_wages(_payday)
	assert_eq(GameState.money, 100 - 2 * _wage)


func test_only_wood_that_fits_into_the_storage_counts() -> void:
	_fresh_hut(1, 0)
	GameState.money = Balance.BUILDINGS["storage"]["cost"]
	assert_true(GameState.place_building("storage", Vector3(-30.0, 0.0, 30.0), 0.0))
	var storage := GameState.elf_storage()
	storage["input"] = FactorySim.input_capacity(storage) - 1
	assert_eq(GameState.deliver_from_elf(6), 1)
	GameState.money = 100
	GameState.tick_wages(_payday)
	assert_eq(GameState.money, 100)


func test_first_wood_starts_a_full_minute() -> void:
	_fresh_hut(1, 0)
	GameState.tick_wages(_payday * 0.9)
	GameState.deliver_from_elf(_logs_for_wages(1))
	GameState.money = 100
	GameState.tick_wages(_payday * 0.9)
	assert_eq(GameState.money, 100)
	GameState.tick_wages(_payday * 0.2)
	assert_eq(GameState.money, 100 - _wage)


func test_payday_covers_all_elves_in_all_huts() -> void:
	_hut(3)
	_hut(2, 1000)
	watch_signals(GameState)
	GameState.tick_wages(_payday)
	assert_eq(GameState.money, 1000 - 5 * _wage)
	assert_signal_emitted_with_parameters(GameState, "wages_paid", [5 * _wage])


func test_wages_come_again_every_payday() -> void:
	_hut(1, 1000)
	for i in 12:
		GameState.tick_wages(_payday / 4.0)
	assert_eq(GameState.money, 1000 - 3 * _wage)


func test_exact_money_is_enough() -> void:
	_hut(2, 2 * _wage)
	GameState.tick_wages(_payday)
	assert_eq(GameState.money, 0)
	assert_false(GameState.elves_paused)


func test_missing_money_means_break_and_nobody_leaves() -> void:
	_hut(2, 2 * _wage - 1)
	GameState.tick_wages(_payday)
	assert_true(GameState.elves_paused)
	assert_eq(GameState.money, 2 * _wage - 1)
	assert_eq(Crew.count(GameState.buildings), 2)


func test_no_debt_grows_during_the_break() -> void:
	_hut(2, 0)
	GameState.tick_wages(_payday)
	for i in 10:
		GameState.tick_wages(_payday)
	GameState.money = 2 * _wage + 5
	GameState.tick_wages(0.25)
	assert_false(GameState.elves_paused)
	assert_eq(GameState.money, 5)
	GameState.tick_wages(_payday * 0.9)
	assert_eq(GameState.money, 5, "Danach beginnt eine volle Minute")
	assert_false(GameState.elves_paused)


func test_no_wages_in_the_main_menu() -> void:
	_hut(1, 100)
	GameState.in_main_menu = true
	GameState.tick_wages(_payday * 2.0)
	GameState.in_main_menu = false
	assert_eq(GameState.money, 100)


# --- Spielstand ---

func test_crew_survives_saving_and_loading() -> void:
	var index := _hut(3, 0)
	GameState.tick_wages(_payday)
	GameState.save_game()
	GameState.new_game()
	assert_false(GameState.elves_paused)
	assert_true(GameState.load_game())
	assert_eq(GameState.buildings[index]["elves"], 3)
	assert_true(GameState.elves_paused)


func test_wage_clock_survives_saving_and_loading() -> void:
	_hut(1, 100)
	GameState.tick_wages(_payday * 0.75)
	GameState.save_game()
	GameState.new_game()
	GameState.load_game()
	GameState.tick_wages(_payday * 0.3)
	assert_eq(GameState.money, 100 - _wage)


func test_waiting_for_the_first_wood_survives_saving_and_loading() -> void:
	_fresh_hut(1, 100)
	GameState.deliver_from_elf(1)
	GameState.money = 100
	GameState.save_game()
	_hut(1)
	assert_true(GameState.load_game())
	GameState.tick_wages(_payday * 2.0)
	assert_eq(GameState.money, 100)
	GameState.deliver_from_elf(1)
	GameState.money = 100
	GameState.save_game()
	GameState.new_game()
	assert_true(GameState.load_game())
	GameState.tick_wages(_payday)
	assert_eq(GameState.money, 100 - _wage)


func test_new_game_waits_for_the_first_wood_again() -> void:
	_hut(1)
	GameState.new_game()
	_fresh_hut(1, 100)
	GameState.tick_wages(_payday * 2.0)
	assert_eq(GameState.money, 100)


## Spielstände von vor dieser Regel: Dort lief die Uhr ab dem Einstellen, also läuft sie weiter.
func test_old_save_with_elves_keeps_paying() -> void:
	_hut(1, 100)
	GameState.save_game()
	var data := SaveFile.read(TEST_SAVE)
	data.erase("wages_started")
	SaveFile.write(TEST_SAVE, data)
	assert_true(GameState.load_game())
	GameState.tick_wages(_payday)
	assert_eq(GameState.money, 100 - _wage)


func test_old_save_without_elves_waits_for_the_first_wood() -> void:
	GameState.save_game()
	var data := SaveFile.read(TEST_SAVE)
	data.erase("wages_started")
	SaveFile.write(TEST_SAVE, data)
	assert_true(GameState.load_game())
	_fresh_hut(1, 100)
	GameState.tick_wages(_payday * 2.0)
	assert_eq(GameState.money, 100)


func test_too_many_elves_in_a_save_are_cut_to_the_places() -> void:
	var index := _hut(1)
	GameState.buildings[index]["elves"] = 99
	GameState.save_game()
	GameState.load_game()
	assert_eq(GameState.buildings[index]["elves"], _places)


func test_save_without_elves_loads_as_before() -> void:
	GameState.money = 42
	GameState.save_game()
	var data := SaveFile.read(TEST_SAVE)
	data.erase("wage_left")
	data.erase("elves_paused")
	SaveFile.write(TEST_SAVE, data)
	assert_true(GameState.load_game())
	assert_eq(GameState.money, 42)
	assert_false(GameState.elves_paused)
	assert_eq(GameState.wage_left, _payday)


# --- Laden ---

func _states() -> Array:
	return ShopModel.rows()[ShopModel.ROW_ELVES]["steps"].map(
			func(step: Dictionary) -> int: return step["state"])


func test_shop_offers_one_hut_after_the_other() -> void:
	assert_eq(_states(), [ShopModel.State.POOR, ShopModel.State.LOCKED, ShopModel.State.LOCKED])
	GameState.money = Balance.BUILDINGS[HUT]["cost"]
	var step: Dictionary = ShopModel.rows()[ShopModel.ROW_ELVES]["steps"][0]
	assert_true(step["closes"])
	watch_signals(GameState)
	step["buy"].call()
	assert_signal_emitted_with_parameters(GameState, "build_requested", [HUT])
	_hut(0, Balance.BUILDINGS[HUT]["cost"])
	assert_eq(_states(), [ShopModel.State.OWNED, ShopModel.State.BUY, ShopModel.State.LOCKED])


func test_hut_can_be_the_next_goal_now_that_elves_work() -> void:
	assert_true(ShopModel.rows()[ShopModel.ROW_ELVES].get("goal", true))
