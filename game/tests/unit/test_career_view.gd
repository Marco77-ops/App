extends GutTest
## Unit-Tests für die Aufgaben oben links und die Tafel der Beförderung (P5-04), soweit sie ohne Fenster prüfbar sind.

const TEST_SAVE := "user://unit_test_career_view_save.json"

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()
	GameState.menu_open = false
	GameState.in_main_menu = false


func after_all() -> void:
	GameState.menu_open = false
	GameState.save_path = _real_save_path
	GameState.new_game()


func _view() -> CareerView:
	var view := CareerView.new()
	add_child_autofree(view)
	view.refresh()
	return view


func _banner() -> PromotionView:
	var banner := PromotionView.new()
	add_child_autofree(banner)
	return banner


func _promote(place: int, bonus: int) -> void:
	GameState.career = place
	GameState.promoted.emit(place, bonus)


func test_shows_the_place_and_all_of_its_tasks() -> void:
	GameState.career = 1
	GameState.tool_level = 1
	GameState.felled.assign(range(18))
	var view := _view()
	assert_eq(view.title(), "Stelle 2 von 7: Aushilfe")
	assert_eq(view.lines(), ["Handsäge kaufen", "Rodelschlitten kaufen", "25 Bäume fällen (18)"])
	assert_eq(view.done(), [true, false, false])


func test_big_numbers_have_a_dot_and_never_exceed_the_goal() -> void:
	GameState.career = 6
	GameState.felled.assign(range(1680))
	assert_eq(_view().lines(), ["Alle 2.000 Bäume fällen (1.680)"])
	GameState.career = 1
	assert_eq(_view().lines()[2], "25 Bäume fällen (25)")


func test_only_a_task_that_just_got_done_lights_up() -> void:
	GameState.career = 1
	GameState.tool_level = 1
	var view := _view()
	assert_eq(view.lit, 0, "Beim ersten Anzeigen leuchtet nichts")
	view.refresh()
	assert_eq(view.lit, 0)
	GameState.carry_level = 1
	view.refresh()
	assert_eq(view.lit, 1)
	GameState.career = 3
	GameState.has_vehicle = true
	view.refresh()
	assert_eq(view.lit, 1, "Eine neue Stelle leuchtet nicht")


func test_the_banner_names_place_and_bonus() -> void:
	var banner := _banner()
	assert_false(banner.is_showing())
	_promote(3, 250)
	banner._process(0.0)
	assert_true(banner.is_showing())
	assert_eq(banner.texts(), ["Beförderung!", "Vorarbeit", "Stelle 4 von 7", "Prämie: +250 €"])


func test_the_banner_says_nothing_about_money_without_a_bonus() -> void:
	var banner := _banner()
	_promote(1, 0)
	banner._process(0.0)
	assert_eq(banner.texts(), ["Beförderung!", "Aushilfe", "Stelle 2 von 7"])


func test_the_banner_waits_for_menus_and_for_the_payout() -> void:
	var banner := _banner()
	GameState.menu_open = true
	_promote(2, 0)
	banner._process(0.0)
	assert_false(banner.is_showing(), "Der Laden ist offen")
	GameState.menu_open = false
	banner.busy = true
	banner._process(0.0)
	assert_false(banner.is_showing(), "Der Zahltag läuft noch")
	banner.busy = false
	banner._process(0.0)
	assert_true(banner.is_showing())


func test_two_waiting_promotions_become_one_banner() -> void:
	var banner := _banner()
	GameState.menu_open = true
	_promote(3, 250)
	_promote(4, 500)
	GameState.menu_open = false
	banner._process(0.0)
	assert_eq(banner.texts(), ["Beförderung!", "Teamleitung", "Stelle 5 von 7", "Prämie: +750 €"])


func test_a_new_game_drops_the_waiting_banner() -> void:
	var banner := _banner()
	GameState.menu_open = true
	_promote(3, 250)
	GameState.new_game()
	GameState.menu_open = false
	banner._process(0.0)
	assert_false(banner.is_showing())
