extends GutTest
## Unit-Tests für die Stufenleiter im Laden (P3-15): Welche Stufe ist gekauft, kaufbar,
## zu teuer oder gesperrt, und was passiert beim Kauf.

const TEST_SAVE := "user://unit_test_shop_model_save.json"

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


func _states(row: int) -> Array:
	return ShopModel.rows()[row]["steps"].map(func(step: Dictionary) -> int: return step["state"])


func _step(row: int, index: int) -> Dictionary:
	return ShopModel.rows()[row]["steps"][index]


func _build_mill() -> void:
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.place_building("sawmill", Vector3(30, 0, 30), 0.0)


## Legt das Holz bereit, das diese Ausbaustufe kostet.
func _bring_wood(step: Dictionary) -> void:
	if step.has("wood"):
		Wood.add(GameState, "vehicle_load", step["wood"], step["wood_count"])


func test_six_rows_with_one_step_per_balance_entry() -> void:
	var rows := ShopModel.rows()
	assert_eq(rows.size(), 6)
	assert_eq(rows[ShopModel.ROW_TOOLS]["steps"].size(), Balance.TOOLS.size() + 1)
	assert_eq(rows[ShopModel.ROW_TRANSPORT]["steps"].size(), Balance.CARRY.size() + 3)
	assert_eq(rows[ShopModel.ROW_PRODUCTION]["steps"].size(), 1 + Balance.BUILDINGS["sawmill"]["levels"].size() + 2)
	assert_eq(rows[ShopModel.ROW_STORAGE]["steps"].size(), 1 + Balance.BUILDINGS["storage"]["levels"].size() + 1)
	assert_eq(rows[ShopModel.ROW_ELVES]["steps"].size(), Balance.BUILDINGS["elf_hut"]["most"])
	assert_eq(rows[ShopModel.ROW_HUT]["steps"].size(), Balance.HUT_LEVELS.size())


func test_every_step_has_an_icon_file_and_a_text() -> void:
	for row: Dictionary in ShopModel.rows():
		assert_ne(tr(row["title"]), row["title"], "%s hat einen Text" % row["title"])
		for step: Dictionary in row["steps"]:
			assert_true(ResourceLoader.exists(ShopModel.icon_path(step["icon"])), "Icon %s gibt es" % step["icon"])
			assert_ne(tr(step["label"]), step["label"], "%s hat einen Text" % step["label"])
			assert_ne(tr(step["name"]), step["name"], "%s hat einen Text" % step["name"])


func test_new_game_owns_first_tool_and_cannot_afford_the_next() -> void:
	assert_eq(_states(ShopModel.ROW_TOOLS), [
		ShopModel.State.OWNED, ShopModel.State.POOR, ShopModel.State.LOCKED, ShopModel.State.LOCKED,
		ShopModel.State.LOCKED,
	])


func test_next_step_is_buyable_with_enough_money() -> void:
	GameState.money = Balance.TOOLS[1]["cost"]
	assert_eq(_step(ShopModel.ROW_TOOLS, 1)["state"], ShopModel.State.BUY)
	assert_eq(_step(ShopModel.ROW_TOOLS, 1)["cost"], Balance.TOOLS[1]["cost"])


func test_buying_a_step_takes_money_and_moves_the_ladder_on() -> void:
	GameState.money = Balance.TOOLS[1]["cost"] + 10
	_step(ShopModel.ROW_TOOLS, 1)["buy"].call()
	assert_eq(GameState.tool_level, 1)
	assert_eq(GameState.money, 10)
	assert_eq(_states(ShopModel.ROW_TOOLS), [
		ShopModel.State.OWNED, ShopModel.State.OWNED, ShopModel.State.POOR, ShopModel.State.LOCKED,
		ShopModel.State.LOCKED,
	])


func test_steps_cannot_be_skipped_even_with_lots_of_money() -> void:
	GameState.money = 1000000
	assert_eq(_step(ShopModel.ROW_TOOLS, 2)["state"], ShopModel.State.LOCKED)
	assert_eq(_step(ShopModel.ROW_TRANSPORT, 2)["state"], ShopModel.State.LOCKED)
	assert_eq(_step(ShopModel.ROW_HUT, 2)["state"], ShopModel.State.LOCKED)


func test_only_buyable_steps_have_a_buy_action() -> void:
	GameState.money = Balance.TOOLS[1]["cost"]
	for row: Dictionary in ShopModel.rows():
		for step: Dictionary in row["steps"]:
			assert_eq(step["buy"].is_valid(), step["state"] == ShopModel.State.BUY)


func test_carry_ladder() -> void:
	GameState.money = Balance.CARRY[1]["cost"]
	_step(ShopModel.ROW_TRANSPORT, 1)["buy"].call()
	assert_eq(GameState.carry_level, 1)
	assert_eq(_states(ShopModel.ROW_TRANSPORT).slice(0, 3),
			[ShopModel.State.OWNED, ShopModel.State.OWNED, ShopModel.State.POOR])


func test_vehicle_goes_from_too_expensive_to_owned() -> void:
	var forwarder := ShopModel.STEP_FORWARDER
	assert_eq(_states(ShopModel.ROW_TRANSPORT).slice(forwarder, ShopModel.STEP_SKIDDER), [ShopModel.State.POOR, ShopModel.State.LOCKED])
	GameState.money = Balance.VEHICLE["cost"]
	assert_eq(_states(ShopModel.ROW_TRANSPORT).slice(forwarder, ShopModel.STEP_SKIDDER), [ShopModel.State.BUY, ShopModel.State.LOCKED],
			"Der Rückewagen braucht keinen Schlitten")
	_step(ShopModel.ROW_TRANSPORT, forwarder)["buy"].call()
	assert_true(GameState.has_vehicle)
	assert_eq(_states(ShopModel.ROW_TRANSPORT).slice(forwarder, ShopModel.STEP_SKIDDER), [ShopModel.State.OWNED, ShopModel.State.POOR])


func test_some_steps_start_a_new_chain() -> void:
	var expected := {
		ShopModel.ROW_TRANSPORT: [ShopModel.STEP_FORWARDER, ShopModel.STEP_SKIDDER],
		ShopModel.ROW_PRODUCTION: [ShopModel.STEP_CARPENTRY],
		ShopModel.ROW_STORAGE: [1 + Balance.BUILDINGS["storage"]["levels"].size()],
	}
	var rows := ShopModel.rows()
	for r in rows.size():
		var steps: Array = rows[r]["steps"]
		for i in steps.size():
			assert_eq(steps[i].get("new_chain", false), i in expected.get(r, []), "Reihe %d, Stufe %d" % [r, i])


func test_carpentry_needs_a_sawmill_and_the_works_need_a_carpentry() -> void:
	var carpentry := Vector2i(ShopModel.ROW_PRODUCTION, ShopModel.STEP_CARPENTRY)
	var works := Vector2i(ShopModel.ROW_PRODUCTION, ShopModel.STEP_HOUSE_WORKS)
	GameState.money = 100000
	assert_eq(_step(carpentry.x, carpentry.y)["state"], ShopModel.State.LOCKED)
	_build_mill()
	assert_eq(_step(carpentry.x, carpentry.y)["state"], ShopModel.State.POOR, "Ein Ausbau des Sägewerks ist nicht nötig")
	GameState.money = Balance.BUILDINGS["carpentry"]["cost"]
	assert_eq(_step(carpentry.x, carpentry.y)["state"], ShopModel.State.BUY)
	assert_true(_step(carpentry.x, carpentry.y)["closes"], "Gebaut wird draußen")
	assert_eq(_step(works.x, works.y)["state"], ShopModel.State.LOCKED)
	GameState.place_building("carpentry", Vector3(-30, 0, 30), 0.0)
	assert_eq(_step(carpentry.x, carpentry.y)["state"], ShopModel.State.OWNED)
	assert_eq(_step(works.x, works.y)["state"], ShopModel.State.POOR)
	GameState.money = Balance.BUILDINGS["house_works"]["cost"]
	watch_signals(GameState)
	_step(works.x, works.y)["buy"].call()
	assert_signal_emitted_with_parameters(GameState, "build_requested", ["house_works"])
	GameState.place_building("house_works", Vector3(-30, 0, -30), 0.0)
	assert_eq(_step(works.x, works.y)["state"], ShopModel.State.OWNED)


func test_machines_unlock_and_can_be_bought() -> void:
	var skidder := Vector2i(ShopModel.ROW_TRANSPORT, ShopModel.STEP_SKIDDER)
	var harvester := Vector2i(ShopModel.ROW_TOOLS, ShopModel.STEP_HARVESTER)
	GameState.money = 100000
	for at: Vector2i in [skidder, harvester]:
		assert_eq(_step(at.x, at.y)["state"], ShopModel.State.LOCKED)
	GameState.has_vehicle = true
	GameState.tool_level = Balance.TOOLS.size() - 1
	for at: Vector2i in [skidder, harvester]:
		assert_eq(_step(at.x, at.y)["state"], ShopModel.State.BUY)
		_step(at.x, at.y)["buy"].call()
		assert_eq(_step(at.x, at.y)["state"], ShopModel.State.OWNED)
	assert_eq(GameState.money, 100000 - Balance.HARVESTER["cost"] - Balance.SKIDDER["cost"])


func test_sawmill_is_built_outside_so_the_first_step_closes_the_shop() -> void:
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	var step := _step(ShopModel.ROW_PRODUCTION, 0)
	assert_eq(step["state"], ShopModel.State.BUY)
	assert_true(step["closes"])
	watch_signals(GameState)
	step["buy"].call()
	assert_signal_emitted_with_parameters(GameState, "build_requested", ["sawmill"])
	assert_eq(GameState.money, Balance.BUILDINGS["sawmill"]["cost"], "Bezahlt wird erst beim Bauen")
	assert_eq(_states(ShopModel.ROW_PRODUCTION).slice(0, ShopModel.STEP_CARPENTRY), [
		ShopModel.State.BUY, ShopModel.State.LOCKED, ShopModel.State.LOCKED, ShopModel.State.LOCKED,
	])


func test_sawmill_levels_unlock_after_building() -> void:
	_build_mill()
	var levels: Array = Balance.BUILDINGS["sawmill"]["levels"]
	assert_eq(_states(ShopModel.ROW_PRODUCTION).slice(0, ShopModel.STEP_CARPENTRY), [
		ShopModel.State.OWNED, ShopModel.State.POOR, ShopModel.State.LOCKED, ShopModel.State.LOCKED,
	])
	GameState.money = levels[0]["cost"]
	_bring_wood(levels[0])
	var step := _step(ShopModel.ROW_PRODUCTION, 1)
	assert_eq(step["cost"], levels[0]["cost"])
	assert_false(step["closes"])
	step["buy"].call()
	assert_eq(GameState.buildings[0]["level"], 1)
	GameState.money = levels[1]["cost"]
	_bring_wood(levels[1])
	_step(ShopModel.ROW_PRODUCTION, 2)["buy"].call()
	GameState.money = levels[2]["cost"]
	_bring_wood(levels[2])
	_step(ShopModel.ROW_PRODUCTION, 3)["buy"].call()
	assert_eq(_states(ShopModel.ROW_PRODUCTION).slice(0, ShopModel.STEP_CARPENTRY), [
		ShopModel.State.OWNED, ShopModel.State.OWNED, ShopModel.State.OWNED, ShopModel.State.OWNED,
	])


func test_hut_ladder_shows_levels_one_to_four() -> void:
	var steps: Array = ShopModel.rows()[ShopModel.ROW_HUT]["steps"]
	assert_eq(steps.map(func(step: Dictionary) -> int: return step["level"]), [1, 2, 3, 4])
	assert_eq(steps[0]["state"], ShopModel.State.OWNED)
	GameState.money = Balance.HUT_LEVELS[1]["cost"]
	_step(ShopModel.ROW_HUT, 1)["buy"].call()
	assert_eq(GameState.hut_level, 1)
	assert_eq(GameState.money, 0)
	assert_eq(_step(ShopModel.ROW_HUT, 1)["state"], ShopModel.State.OWNED)


func test_signature_changes_only_when_the_shop_would_look_different() -> void:
	var before := ShopModel.signature()
	GameState.carrying = 2
	assert_eq(ShopModel.signature(), before, "Getragene Stämme ändern den Laden nicht")
	GameState.money = 5
	assert_ne(ShopModel.signature(), before, "Anderer Kontostand, andere Anzeige")


func test_money_is_written_with_thousands_dots() -> void:
	assert_eq(ShopModel.thousands(0), "0")
	assert_eq(ShopModel.thousands(350), "350")
	assert_eq(ShopModel.thousands(1500), "1.500")
	assert_eq(ShopModel.thousands(20000), "20.000")
	assert_eq(ShopModel.thousands(1234567), "1.234.567")
