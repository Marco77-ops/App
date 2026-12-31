extends Node
## Rauchtest für die Kernschleife: fällen, einsammeln, verkaufen, kaufen.
## Start: godot --headless --path game res://tests/smoke_test.tscn
## Endet mit Exit-Code 0 bei Erfolg und 1 bei einem Fehler.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const LOG_SCENE := preload("res://scenes/log.tscn")
## Eigene Datei, damit der Test den echten Spielstand nicht anfasst.
const TEST_SAVE := "user://smoke_test_save.json"
## Eigene Datei für den Testmodus, damit auch dessen Spielstand unberührt bleibt.
const TEST_DEV_SAVE := "user://smoke_test_dev_save.json"
const TEST_SEED := 20261216

var _failed := false


func _ready() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()
	# Fester Startwert, damit der Test immer denselben Wald und denselben Baum bekommt.
	GameState.world_seed = TEST_SEED

	var menu_scene := MAIN_SCENE.instantiate()
	add_child(menu_scene)
	await _frames(3)
	var start_menu: GameMenu = menu_scene.get_node("Menue")
	_check(start_menu.page == GameMenu.Page.MAIN and GameState.in_main_menu and not get_tree().paused,
			"Spiel startet im Hauptmenü, die Welt läuft weiter")
	menu_scene.queue_free()
	await _frames(2)

	GameMenu.skip_main_menu = true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await _frames(3)
	var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
	var total := GameState.trees_total
	_check(total == Balance.TREE_COUNT and get_tree().get_nodes_in_group("tree").size() == total,
			"Wald gepflanzt (%d Bäume)" % total)

	var tree: Node3D = get_tree().get_first_node_in_group("tree")
	var tree_pos: Vector3 = tree.global_position
	tree.take_damage(tree.max_hp, tree.global_position + Vector3(0, 0, 2))
	_check(GameState.trees_left == total - 1, "Baum gefällt")
	_check(not tree.freeze, "Baum kippt mit Physik")
	# Der Baum kippt, schlägt auf und zerlegt sich. Das dauert höchstens ein paar Sekunden.
	for i in 70:
		if not get_tree().get_nodes_in_group("log").is_empty():
			break
		await get_tree().create_timer(0.1).timeout
	await _frames(30)
	var logs := get_tree().get_nodes_in_group("log")
	for log_body: Node3D in logs:
		_check(log_body.global_position.y < 1.5 and log_body.global_position.distance_to(tree_pos) < 9.0,
				"Stamm liegt beim Baum am Boden")
	_check(logs.size() == 3, "Drei Stämme liegen am Boden")

	# Stämme können noch rollen, deshalb jedes Mal die aktuelle Position nehmen.
	for attempt in 20:
		var remaining := get_tree().get_nodes_in_group("log")
		if remaining.is_empty():
			break
		var spot: Vector3 = remaining[0].global_position
		player.global_position = Vector3(spot.x, 0.1, spot.z)
		await _frames(4)
	_check(GameState.carrying == 3, "Drei Stämme eingesammelt (getragen: %d)" % GameState.carrying)

	player.drop_logs()
	await _frames(20)
	_check(GameState.carrying == 0 and get_tree().get_nodes_in_group("log").size() == 3,
			"Stämme abgelegt und nicht sofort wieder aufgehoben")
	var pile: Vector3 = get_tree().get_nodes_in_group("log")[0].global_position
	player.global_position = Vector3(pile.x + 6.0, 0.1, pile.z)
	await _frames(4)
	for attempt in 20:
		var lying := get_tree().get_nodes_in_group("log")
		if lying.is_empty():
			break
		var spot: Vector3 = lying[0].global_position
		player.global_position = Vector3(spot.x, 0.1, spot.z)
		await _frames(4)
	_check(GameState.carrying == 3, "Abgelegte Stämme nach dem Weggehen wieder aufgehoben")

	player.global_position = Vector3(0, 0.1, 5.5)
	await _frames(6)
	_check(GameState.money == 3 * Balance.LOG_PRICE, "Stämme an der Zentrale verkauft")
	_check(GameState.near_hut, "Verkaufszone erkannt")
	# Zahltag: Die Anzeige rechnet den Verkauf in Schritten ab und zeigt am Ende die Summe.
	var payout: PayoutView = main.get_node("HUD").get("_payout")
	await get_tree().create_timer(3 * Balance.PAYOUT_STEP_SECONDS + 0.3).timeout
	var payout_sum: Label = payout.get("_sum")
	_check(payout.pending() == 0 and payout_sum.visible and payout_sum.text == tr("TOAST_EARNED") % (3 * Balance.LOG_PRICE),
			"Zahltag rechnet den Verkauf ab und zeigt die Summe")
	# Erster Baum gefällt und verkauft: Das ist die erste Beförderung. Ihre Tafel wartet auf das Ende des Zahltags.
	var career: CareerView = main.get_node("HUD").get("_career")
	var promotion: PromotionView = main.get_node("HUD").get("_promotion")
	_check(GameState.career == 1 and promotion.is_showing() and career.title().contains(tr("CAREER_HELPER")),
			"Nach dem ersten Verkauf kommt die erste Beförderung (%s)" % career.title())

	GameState.money = 100
	GameState.buy_tool()
	_check(GameState.tool_level == 1 and GameState.money == 100 - Balance.TOOLS[1]["cost"], "Handsäge gekauft")
	var goal: GoalView = main.get_node("HUD").get("_goal")
	_check(goal.visible and goal.get("_goal").get("name") == "CARRY_SLED", "Nächstes Ziel ist nach der Säge der Rodelschlitten")

	var menu: GameMenu = main.get_node("Menue")
	_check(menu.page == GameMenu.Page.NONE and not GameState.menu_open, "Im Spiel ist kein Menü offen")
	menu.open_pause()
	_check(get_tree().paused and GameState.menu_open, "Pause hält das Spiel an")
	menu.resume()
	_check(not get_tree().paused and not GameState.menu_open, "Weiter beendet die Pause")

	var shop: CanvasLayer = main.get_node("Laden")
	shop.open()
	await _frames(2)
	_check(shop.visible and GameState.menu_open, "Laden öffnet sich")
	# Kauf über den Laden selbst: Geld weg, Stufe gekauft, und oben steht das Band "... gekauft".
	var money_before_shop := GameState.money
	GameState.money = Balance.CARRY[1]["cost"]
	var sled: Dictionary = ShopModel.rows()[ShopModel.ROW_TRANSPORT]["steps"][1]
	shop.call(&"_buy", Vector2i(ShopModel.ROW_TRANSPORT, 1), sled)
	await _frames(3)
	var banner: Control = shop.get("_banner")
	_check(GameState.carry_level == 1 and GameState.money == 0 and banner.visible,
			"Kauf im Laden zieht Geld ab und zeigt die Rückmeldung")
	_check(career.done() == [true, true, false], "Säge und Schlitten sind in den Aufgaben abgehakt")
	# Der Rest des Tests rechnet mit bloßen Händen und dem alten Kontostand.
	GameState.carry_level = 0
	GameState.money = money_before_shop
	GameState.changed.emit()
	shop.close()
	_check(not GameState.menu_open, "Laden schließt sich")

	main.save()
	var seed_before := GameState.world_seed
	GameState.new_game()
	_check(GameState.money == 0 and GameState.felled.is_empty(), "Neues Spiel setzt alles zurück")
	_check(GameState.load_game(), "Spielstand lässt sich laden")
	_check(GameState.money == 100 - Balance.TOOLS[1]["cost"] and GameState.tool_level == 1, "Geld und Werkzeug sind wieder da")
	_check(GameState.felled.size() == 1 and GameState.world_seed == seed_before, "Wald und gefällter Baum sind wieder da")
	_check(GameState.career == 1, "Die Stelle ist wieder da")

	main.queue_free()
	await _frames(2)
	GameMenu.skip_main_menu = true
	var reloaded := MAIN_SCENE.instantiate()
	add_child(reloaded)
	await _frames(3)
	_check(GameState.trees_left == total - 1 and GameState.trees_total == total, "Geladener Wald hat einen Baum weniger")

	# Rückewagen: kaufen, von Hand beladen, einsteigen, fahren, im Ring verkaufen, aussteigen.
	GameState.money = Balance.VEHICLE["cost"]
	GameState.buy_vehicle()
	await _frames(3)
	var vehicle: Vehicle = get_tree().get_first_node_in_group("vehicle")
	_check(vehicle != null and GameState.money == 0, "Rückewagen steht nach dem Kauf in der Welt")
	var driver: Player = get_tree().get_first_node_in_group("player")
	driver.global_position = vehicle.global_position + Vector3(-3.0, 0.1, 0.0)
	driver.look_at(vehicle.global_position + Vector3.UP * 0.1)
	await _frames(3)
	_check(GameState.near_vehicle and not GameState.near_hut, "Spieler steht am Rückewagen und schaut hin")
	GameState.carrying = 3
	vehicle.interact()
	_check(GameState.vehicle_load == 3 and GameState.carrying == 0, "Drei Stämme von Hand aufgeladen")
	vehicle.interact()
	_check(GameState.driving and driver.collision.disabled, "Eingestiegen")
	var drive_start := vehicle.global_position
	Input.action_press("move_forward")
	await _frames(60)
	Input.action_release("move_forward")
	_check(drive_start.distance_to(vehicle.global_position) > 2.0, "Rückewagen fährt los")
	_check(driver.global_position.distance_to(vehicle.global_position) < 0.5, "Spieler fährt mit")
	vehicle.speed = 0.0
	vehicle.global_position = Vector3(0.0, 0.0, 5.5)
	await _frames(5)
	_check(GameState.vehicle_load == 0 and GameState.money == 3 * Balance.LOG_PRICE, "Ladung im Ring verkauft")
	vehicle.interact()
	_check(not GameState.driving and not driver.collision.disabled, "Ausgestiegen")
	_check(driver.global_position.distance_to(vehicle.global_position) > 1.5, "Spieler steht neben dem Rückewagen")
	reloaded.save()
	_check(GameState.vehicle_position.distance_to(vehicle.global_position) < 0.1, "Spielstand kennt den Ort des Rückewagens")

	# Kran: Der stehende Rückewagen lädt selbst auf, was in Reichweite liegt (docs/specs/kran.md).
	# Der Spieler steht weit weg, damit nicht er die Stämme aufhebt.
	var ring_spot := vehicle.global_position
	var crane_wait: float = Balance.VEHICLE["crane_seconds"] + 0.6
	vehicle.global_position = Balance.VEHICLE_START
	driver.global_position = Balance.VEHICLE_START + Vector3(0.0, 0.1, -10.0)
	await _frames(3)
	var beside := Balance.VEHICLE_START + Vector3(-2.5, 0.4, 0.0)
	var near_log := _spawn_log(reloaded, beside)
	var far_log := _spawn_log(reloaded,
			Balance.VEHICLE_START + Vector3(0.0, 0.4, Balance.VEHICLE["crane_reach"] + 3.0))
	await get_tree().create_timer(crane_wait).timeout
	_check(GameState.vehicle_load == 1 and not is_instance_valid(near_log),
			"Kran hat den Stamm in Reichweite aufgeladen")
	_check(is_instance_valid(far_log) and far_log.is_in_group("log"),
			"Stamm außerhalb der Reichweite bleibt liegen")
	GameState.vehicle_load = Balance.VEHICLE["capacity"]
	var extra_log := _spawn_log(reloaded, beside)
	await get_tree().create_timer(crane_wait).timeout
	_check(is_instance_valid(extra_log) and GameState.vehicle_load == Balance.VEHICLE["capacity"],
			"Voller Rückewagen lässt den Stamm liegen")
	extra_log.queue_free()
	far_log.queue_free()
	GameState.vehicle_load = 0
	vehicle.global_position = ring_spot
	await _frames(3)

	# Sägewerk: Bauplatz aussuchen, bauen, Stämme abgeben, sägen lassen, Bretter verkaufen.
	var mill: Dictionary = Balance.BUILDINGS["sawmill"]
	GameState.money = mill["cost"]
	GameState.build_requested.emit("sawmill")
	await _frames(3)
	var build: BuildMode = reloaded.get_node_or_null("Bauplatz")
	_check(build != null and GameState.build_mode, "Bau-Umriss erscheint")
	for tree_node: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree_node.global_position.distance_to(Vector3(-35.0, 0.0, 40.0)) < 14.0:
			tree_node.remove_from_group("tree")
			tree_node.queue_free()
	driver.global_position = Vector3(-35.0, 0.1, 50.0)
	driver.rotation.y = 0.0
	await _frames(3)
	_check(build.spot_free, "Auf dem Kahlschlag ist der Bauplatz frei")
	build.confirm()
	await _frames(3)
	var sawmill: Sawmill = get_tree().get_first_node_in_group("building")
	_check(sawmill != null and GameState.money == 0 and not GameState.build_mode, "Sägewerk steht und ist bezahlt")
	GameState.carrying = 2
	driver.global_position = sawmill.global_position + Vector3(0.0, 0.1, 5.0)
	driver.rotation.y = 0.0
	await _frames(3)
	_check(GameState.building_hint == "HUD_HINT_DELIVER", "Am Sägewerk steht der Hinweis zum Abgeben")
	sawmill.interact()
	_check(GameState.carrying == 0 and GameState.buildings[0]["input"] == 2, "Zwei Stämme abgegeben")
	await get_tree().create_timer(mill["seconds"] * 2.0 + 1.0).timeout
	_check(GameState.buildings[0]["output"] == 2 * mill["boards_out"], "Sägewerk hat beide Stämme zu Brettern gesägt")
	sawmill.interact()
	_check(GameState.carrying_boards == 2 * mill["boards_out"], "Bretter mitgenommen")
	driver.global_position = Vector3(0.0, 0.1, 5.0)
	await _frames(5)
	_check(GameState.money == 2 * mill["boards_out"] * Balance.BOARD_PRICE and GameState.carrying_boards == 0,
			"Bretter im Ring verkauft")

	await _check_storage(reloaded, driver, vehicle)
	await _check_truck(reloaded, driver, vehicle)
	await _check_overview(reloaded, sawmill)
	await _check_elves(reloaded, driver)

	# Ausbaustufen: Sägewerk sägt schneller, Zentrale zahlt besser.
	GameState.money = mill["levels"][0]["cost"] + Balance.HUT_LEVELS[1]["cost"]
	_check(not GameState.upgrade_building(0), "Ohne das Holz geht kein Ausbau")
	Wood.add(GameState, "vehicle_load", mill["levels"][0]["wood"], mill["levels"][0]["wood_count"])
	_check(GameState.upgrade_building(0) and GameState.buildings[0]["level"] == 1, "Sägewerk auf Stufe 2 ausgebaut")
	GameState.upgrade_hut()
	await _frames(2)
	_check(GameState.hut_level == 1 and GameState.money == 0 and reloaded.get_node("Fahnenmast").visible,
			"Zentrale auf Stufe 2 ausgebaut, der Fahnenmast steht")
	shop = reloaded.get_node("Laden")
	shop.open()
	await _frames(3)
	_check(shop.visible, "Laden zeigt die Ausbaustufen ohne Fehler")
	shop.close()

	# Schlitten abstellen: Er bleibt mit Ladung stehen, die Hände sind frei, aus der Nähe nimmt man ihn wieder.
	driver.global_position = Vector3(0.0, 0.1, 11.0)
	driver.rotation.y = 0.0
	# Erst aus dem Ring heraus sein, sonst wird die Ladung sofort verkauft.
	await _frames(5)
	GameState.carry_level = 1
	GameState.carrying = 4
	GameState.changed.emit()
	await _frames(3)
	var carry_view: Node3D = driver.carry_view
	var sled_node: Node3D = carry_view.get("_sled")
	# Einmal über die echte Taste, damit auch die Tastenbelegung geprüft ist.
	var sled_key := InputEventKey.new()
	sled_key.physical_keycode = InputSetup.KEYS[&"sled"]
	sled_key.pressed = true
	Input.parse_input_event(sled_key)
	Input.flush_buffered_events()
	await _frames(3)
	var parked_at := sled_node.global_position
	_check(GameState.sled_parked and GameState.sled_load == 4 and GameState.carrying == 0
			and GameState.capacity() == Balance.CARRY[0]["capacity"],
			"Schlitten abgestellt, die Ladung bleibt drauf, die Hände sind frei")
	driver.global_position = Vector3(9.0, 0.1, 9.0)
	await _frames(5)
	_check(sled_node.visible and sled_node.global_position.distance_to(parked_at) < 0.01 and not GameState.near_sled,
			"Abgestellter Schlitten bleibt stehen, wenn man weggeht")
	carry_view.call(&"toggle_sled")
	_check(GameState.sled_parked, "Aus der Ferne lässt sich der Schlitten nicht nehmen")
	driver.global_position = parked_at + Vector3(1.5, 0.1, 0.0)
	await _frames(3)
	_check(GameState.near_sled, "Am abgestellten Schlitten erkennt das Spiel die Nähe")
	carry_view.call(&"toggle_sled")
	await _frames(3)
	_check(not GameState.sled_parked and GameState.carrying == 4 and GameState.capacity() == Balance.CARRY[1]["capacity"],
			"Schlitten wieder genommen, die Ladung ist noch da")
	GameState.carry_level = 0
	GameState.carrying = 0
	GameState.changed.emit()

	# Goldene Tanne: steht im Wald, bringt beim Fällen den Bonus und zählt mit.
	var golden_tree: Node3D = null
	for tree_node: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree_node.golden:
			golden_tree = tree_node
			break
	_check(golden_tree != null and GameState.gold_total > 0, "Im Wald stehen goldene Tannen (%d)" % GameState.gold_total)
	if golden_tree != null:
		var money_before := GameState.money
		golden_tree.take_damage(golden_tree.max_hp, golden_tree.global_position + Vector3(0, 0, 2))
		_check(GameState.money == money_before + Balance.GOLD_TREE_BONUS and GameState.gold_found == 1,
				"Goldene Tanne bringt den Bonus und zählt mit")
	await _check_kinds(reloaded, driver)
	await _check_machines(reloaded, driver)
	await _check_goods(reloaded, driver)
	await _check_ropeway(reloaded, driver)
	await _check_trinkets(reloaded, driver)
	await _check_dev_tools(reloaded)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

	print("RAUCHTEST: ", "FEHLGESCHLAGEN" if _failed else "BESTANDEN")
	get_tree().quit(1 if _failed else 0)


## Polter (docs/specs/lager.md): bauen, ablegen, holen, voll machen, ausbauen. Das Sägewerk steht
## 12,5 m daneben, damit auch geprüft ist, welches Gebäude und wann der Rückewagen die Taste E bekommt.
func _check_storage(main: Node, driver: Player, vehicle: Vehicle) -> void:
	var recipe: Dictionary = Balance.BUILDINGS["storage"]
	var spot := Vector3(-35.0, 0.0, 27.5)
	var vehicle_before := vehicle.global_position
	for tree_node: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree_node.global_position.distance_to(spot) < 14.0:
			tree_node.remove_from_group("tree")
			tree_node.queue_free()
	driver.global_position = spot + Vector3(10.0, 0.1, 0.0)
	driver.rotation.y = PI / 2.0
	GameState.money = recipe["cost"]
	GameState.build_requested.emit("storage")
	await _frames(3)
	var build: BuildMode = main.get_node_or_null("Bauplatz")
	_check(build != null and build.spot_free, "Bauplatz für das Polter ist frei")
	if build == null:
		return
	build.confirm()
	await _frames(3)
	var storage: Storage = null
	for node: Node in get_tree().get_nodes_in_group("building"):
		if node is Storage:
			storage = node
	_check(storage != null and GameState.money == 0, "Polter steht und ist bezahlt")
	if storage == null:
		return
	var stored: Dictionary = GameState.buildings[storage.index]

	driver.global_position = Vector3(-32.5, 0.1, 33.5)
	await _frames(3)
	_check(GameState.building_hint == "HUD_HINT_STORAGE_EMPTY", "Zwischen zwei Gebäuden gilt das nähere, hier das Polter")
	driver.global_position.z = 34.0
	await _frames(3)
	_check(GameState.building_hint == "HUD_HINT_SAWMILL_EMPTY", "Einen Schritt weiter gilt das Sägewerk")

	driver.global_position = Vector3(-32.0, 0.1, 32.0)
	driver.look_at(Vector3(spot.x, 0.1, spot.z))
	GameState.carrying = 3
	await _frames(3)
	_check(GameState.building_hint == "HUD_HINT_STORE", "Am Polter steht der Hinweis zum Ablegen")
	await _press_interact()
	_check(stored["input"] == 3 and GameState.carrying == 0, "Drei Stämme ins Polter gelegt")
	await _press_interact()
	_check(stored["input"] == 0 and GameState.carrying == 3, "Drei Stämme wieder mitgenommen")

	vehicle.speed = 0.0
	vehicle.global_position = Vector3(-28.5, 0.0, 31.0)
	stored["input"] = recipe["input_storage"] - 10
	GameState.vehicle_load = 20
	await _frames(3)
	await _press_interact()
	var pieces := 0
	for stack: MultiMesh in storage.get("_stacks").values():
		pieces += stack.visible_instance_count
	_check(stored["input"] == recipe["input_storage"] and GameState.carrying + GameState.vehicle_load == 13
			and pieces == ceili(float(recipe["input_storage"]) / Storage.LOGS_PER_PIECE),
			"Volles Polter nimmt nur, was hineinpasst, der Rest bleibt auf dem Rückewagen")
	await _press_interact()
	_check(GameState.vehicle_load == Balance.VEHICLE["capacity"] and stored["input"] == recipe["input_storage"] - 47,
			"Rückewagen am Polter voll beladen")
	driver.look_at(vehicle.global_position + Vector3.UP * 0.1)
	await _frames(3)
	_check(GameState.near_vehicle and GameState.building_hint == "", "Wer den Rückewagen ansieht, meint nicht das Polter")
	await _press_interact()
	_check(GameState.driving and stored["input"] == recipe["input_storage"] - 47, "Neben dem Polter in den Rückewagen eingestiegen")
	vehicle.leave()
	GameState.money = recipe["levels"][0]["cost"]
	Wood.add(GameState, "sled_load", recipe["levels"][0]["wood"], recipe["levels"][0]["wood_count"])
	_check(GameState.upgrade_building(storage.index)
			and FactorySim.input_capacity(stored) == recipe["levels"][0]["input_storage"], "Polter ausgebaut")

	GameState.vehicle_load = 0
	GameState.carrying = 0
	vehicle.global_position = vehicle_before
	driver.global_position = Vector3(0.0, 0.1, 15.0)
	await _frames(3)


## Holz-LKW (docs/specs/holz-lkw.md): Ladeplatz aufstellen, vom Boden und aus dem Polter laden, eine ganze
## Runde durch den echten Wald fahren, verkaufen, Schild versetzen. Läuft vierfach schnell.
func _check_truck(main: Node, driver: Player, vehicle: Vehicle) -> void:
	var post := Vector3(-49.0, 0.0, 27.5)
	for tree_node: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree_node.global_position.distance_to(post) < 14.0:
			tree_node.remove_from_group("tree")
			tree_node.queue_free()
	driver.global_position = post + Vector3(0.0, 0.1, 10.0)
	driver.rotation.y = 0.0
	GameState.money = Balance.TRUCK["cost"]
	GameState.build_requested.emit(TruckSim.BUILD_TYPE)
	await _frames(3)
	var build: BuildMode = main.get_node_or_null("Bauplatz")
	_check(build != null and build.spot_free, "Platz für das Schild ist frei")
	if build == null:
		return
	build.confirm()
	await _frames(3)
	var truck: Truck = main.get_node_or_null("HolzLkw")
	var spot: LoadingSpot = main.get_node_or_null("Ladeplatz")
	_check(truck != null and spot != null and GameState.money == 0, "Holz-LKW und Ladeplatz stehen und sind bezahlt")
	if truck == null or spot == null:
		return
	var state := GameState.truck
	var bay := TruckSim.bay(state["sign"], state["turn"])
	var storage: Dictionary = TruckSim.storage_in_reach(bay, GameState.buildings)
	_check(not storage.is_empty(), "Das Polter ist in Reichweite")
	var mill := TruckSim.sawmill(GameState.buildings)
	storage["input"] = 6
	mill["output"] = 8

	# Wer im Weg steht, wird nicht überfahren.
	driver.global_position = truck.to_global(Vector3(0.0, 0.1, -6.0))
	await _frames(40)
	var halted := truck.global_position
	await _frames(20)
	_check(truck.global_position.distance_to(halted) < 0.05 and state["driving"], "Der LKW wartet, wenn der Spieler im Weg steht")
	driver.global_position = Vector3(-49.0, 0.1, 55.0)
	vehicle.global_position = Balance.VEHICLE_START
	for i in 2:
		_spawn_log(main, bay + Vector3(5.5, 0.4, i * 1.5 - 1.0))

	# Die Anfahrt abkürzen. Durch den Wald fährt er auf dem Rest der Runde noch genug.
	state["position"] = bay + Vector3(0.0, 0.0, 9.0)
	state["route"] = PackedVector2Array()
	Engine.time_scale = 4.0
	var nearest_tree := INF
	var stops: Array[TruckSim.Stop] = []
	var most_logs := 0
	for i in 1500:
		await get_tree().physics_frame
		most_logs = maxi(most_logs, state["logs"])
		if state["driving"]:
			for tree_node: Node3D in get_tree().get_nodes_in_group("tree"):
				nearest_tree = minf(nearest_tree, tree_node.global_position.distance_to(truck.global_position))
		elif stops.is_empty() or stops[-1] != state["stop"]:
			stops.append(state["stop"])
			if stops.size() == 4:
				break
	Engine.time_scale = 1.0
	var one_round: Array[TruckSim.Stop] = [TruckSim.Stop.SIGN, TruckSim.Stop.MILL, TruckSim.Stop.HUT, TruckSim.Stop.SIGN]
	_check(stops == one_round,
			"Der LKW fährt Ladeplatz, Sägewerk, Zentrale und zurück")
	_check(most_logs == 8 and storage["input"] == 0, "Zwei Stämme vom Boden und sechs aus dem Polter geladen (%d)" % most_logs)
	_check(GameState.money > 0 and GameState.money % Balance.BOARD_PRICE == 0, "Bretter an der Zentrale verkauft (%d €)" % GameState.money)
	_check(nearest_tree > 1.4, "Auf der ganzen Runde kein Baum gestreift (%.1f m)" % nearest_tree)

	driver.global_position = post + Vector3(-2.5, 0.1, -1.0)
	driver.look_at(Vector3(post.x, 0.1, post.z))
	await _frames(3)
	_check(GameState.building_hint == "HUD_HINT_MOVE_LOADING", "Am Schild steht der Hinweis zum Versetzen")
	var money := GameState.money
	await _press_interact()
	_check(main.get_node_or_null("Bauplatz") != null, "E am Schild zeigt den Umriss für den neuen Platz")
	GameState.place_loading_spot(post + Vector3(0.0, 0.0, 8.0), 0.0)
	main.get_node("Bauplatz").queue_free()
	await _frames(3)
	_check(GameState.money == money and spot.global_position.distance_to(post) > 7.0, "Versetzen ist gratis, das Schild steht am neuen Platz")
	main.save()
	_check(GameState.load_game() and GameState.has_truck(), "Der Spielstand kennt den LKW")

	# Der Rest des Tests rechnet ohne LKW.
	truck.queue_free()
	spot.queue_free()
	GameState.truck = {}
	GameState.carrying = 0
	for building in GameState.buildings:
		building["input"] = 0
		building["output"] = 0
	driver.global_position = Vector3(0.0, 0.1, 15.0)
	await _frames(3)


## Übersicht (docs/specs/uebersicht.md): Das Sägewerk läuft voll, Lampe, Meldung und Pfeil zeigen es.
## Sind die Bretter weg, verschwindet die Meldung von selbst.
func _check_overview(main: Node, sawmill: Sawmill) -> void:
	var alert: AlertView = main.get_node("HUD").get("_alert")
	var lamp: SignalLamp = null
	for child in sawmill.get_children():
		if child is SignalLamp:
			lamp = child
	_check(lamp != null and not alert.is_showing(), "Sägewerk hat eine Lampe, und ohne Stau gibt es keine Meldung")
	if lamp == null:
		return
	var mill := GameState.buildings[sawmill.index]
	mill["input"] = 5
	mill["output"] = Balance.BUILDINGS["sawmill"]["output_storage"]
	await get_tree().create_timer(1.0).timeout
	_check(lamp.state == FlowStatus.State.STUCK and not alert.is_showing(), "Lampe ist sofort rot, die Meldung lässt sich Zeit")
	await get_tree().create_timer(Balance.ALERT_DELAY).timeout
	var mark: Node2D = alert.get("_mark")
	# Wo der Pfeil steht, prüft test_waypoint.gd. Ohne Fenster ist das Bild hier nur 64 Pixel groß.
	_check(alert.is_showing() and mark.visible,
			"Meldung und Pfeil zeigen, dass das Sägewerk steht")
	mill["output"] = 0
	await get_tree().create_timer(0.6).timeout
	_check(not alert.is_showing() and not mark.visible and lamp.state == FlowStatus.State.RUNS,
			"Sind die Bretter weg, ist die Lampe grün und die Meldung verschwunden")
	mill["input"] = 0
	mill["output"] = 0


## Elfen-Hütte (docs/specs/elfenhuette.md): bauen, mit E einstellen, Lohn zahlen, Pause und weiter.
func _check_elves(main: Node, driver: Player) -> void:
	var spot := Vector3(48.0, 0.0, -48.0)
	# So weit frei, dass die Elfen an der Hütte nichts zu fällen finden.
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree.global_position.distance_to(spot) < Balance.ELF_WORK["radius"] + 6.0:
			tree.remove_from_group("tree")
			tree.queue_free()
	await _frames(2)
	var kept := GameState.money
	GameState.money = Balance.BUILDINGS["elf_hut"]["cost"]
	driver.global_position = spot + Vector3(0.0, 0.1, BuildMode.DISTANCE)
	driver.rotation.y = 0.0
	GameState.build_requested.emit("elf_hut")
	await _frames(3)
	var outline: BuildMode = main.get_node_or_null("Bauplatz")
	_check(outline != null and outline.spot_free, "Umriss der Elfen-Hütte ist auf freiem Boden grün")
	if outline == null:
		return
	outline.confirm()
	await _frames(3)
	var hut: ElfHut = null
	for building in get_tree().get_nodes_in_group("building"):
		if building is ElfHut:
			hut = building
	_check(hut != null and GameState.money == 0, "Elfen-Hütte steht und ist bezahlt")
	if hut == null:
		return
	var crew: Dictionary = GameState.buildings[hut.index]
	_check(crew["elves"] == 0 and hut.find_children("*", "ElfView", true, false).is_empty(), "Eine neue Hütte ist leer")

	driver.global_position = spot + Vector3(0.0, 0.1, 5.5)
	await _frames(3)
	await _press_interact()
	_check(crew["elves"] == 0, "Ohne Geld kommt kein Elf")
	GameState.money = 2 * Balance.ELF["cost"] + 2 * Balance.ELF["wage"]
	await _press_interact()
	await _press_interact()
	await _frames(2)
	var elves: Array[ElfView] = []
	elves.assign(hut.find_children("*", "ElfView", true, false))
	_check(crew["elves"] == 2 and elves.size() == 2 and elves[0].pose != ElfView.Pose.SIT, "E stellt Elfen ein, und sie stehen vor der Hütte")
	if elves.size() != 2:
		return

	GameState.wage_left = 0.1
	await get_tree().create_timer(0.6).timeout
	_check(GameState.money == 2 * Balance.ELF["wage"], "Vor dem ersten Holz kostet kein Elf Lohn")
	# Ein Lager voll echtem Holz würde die Prüfungen danach stören, deshalb nur der Schalter.
	GameState.wages_started = true
	await get_tree().create_timer(0.6).timeout
	_check(GameState.money == 0 and not GameState.elves_paused, "Am Zahltag geht der Lohn ab")
	GameState.wage_left = 0.1
	await get_tree().create_timer(0.6).timeout
	_check(GameState.elves_paused and elves[0].pose == ElfView.Pose.SIT and crew["elves"] == 2, "Ohne Geld machen die Elfen Pause, keiner geht")
	await get_tree().create_timer(Balance.ALERT_DELAY + 0.3).timeout
	var alert: AlertView = main.get_node("HUD").get("_alert")
	var mark: Node2D = alert.get("_mark")
	_check(alert.is_showing() and not mark.visible, "Die Meldung nennt den fehlenden Lohn, ohne Pfeil")
	GameState.money = 2 * Balance.ELF["wage"] + 1
	await get_tree().create_timer(0.8).timeout
	_check(GameState.money == 1 and not GameState.elves_paused and elves[0].pose != ElfView.Pose.SIT,
			"Mit Geld zahlt sich der Lohn von selbst, und es geht weiter")
	await _check_elf_work(main, driver, hut, alert)
	# Der Rest des Tests rechnet ohne Lohn.
	crew["elves"] = 0
	GameState.money = kept
	GameState.changed.emit()


## Arbeit der Elfen (docs/specs/elfen.md): Das Revier ist leer und meldet sich, die Fahne zieht um, ein Elf fällt,
## trägt ins Polter, wartet am vollen und liefert den Rest, sobald Platz ist.
func _check_elf_work(main: Node, driver: Player, hut: ElfHut, alert: AlertView) -> void:
	var crew: Dictionary = GameState.buildings[hut.index]
	crew["elves"] = 1
	GameState.wage_left = Balance.ELF["payday"]
	# Schneller, damit der Test nicht auf Fußwege wartet. Timer und Physik laufen gleich schnell mit.
	Engine.time_scale = 3.0
	var flag: ElfFlag = get_tree().get_first_node_in_group("elf_flag")
	await get_tree().create_timer(Balance.ALERT_DELAY + 1.5).timeout
	var problem := FlowStatus.problem(GameState.buildings, GameState.truck, false, GameState.elf_status)
	_check(alert.is_showing() and problem.get("title") == "HUD_ALERT_TERRITORY", "Ein leeres Revier meldet sich")

	# Der Baum, der neue Platz der Fahne und das Polter liegen dicht beieinander, damit der Test kurz bleibt.
	var storage := GameState.elf_storage()
	var store_at := GameState.building_position(GameState.buildings.find(storage))
	var tree: Node3D = null
	for other: Node3D in get_tree().get_nodes_in_group("tree"):
		if not other.golden and (tree == null or other.global_position.distance_to(store_at)
				< tree.global_position.distance_to(store_at)):
			tree = other
	driver.global_position = flag.global_position + Vector3(0.0, 0.1, 2.5)
	driver.rotation.y = 0.0
	await _frames(3)
	_check(GameState.building_hint == "HUD_HINT_MOVE_FLAG", "An der Fahne steht der Hinweis zum Versetzen")
	await _press_interact()
	var outline: BuildMode = main.get_node_or_null("Bauplatz")
	_check(outline != null and outline.spot_free and not flag.visible, "E nimmt die Fahne auf, der Umriss ist grün")
	if outline == null:
		return
	var money := GameState.money
	outline.confirm()
	await _frames(3)
	_check(flag.visible and GameState.money == money and flag.global_position.distance_to(_outline_spot(driver)) < 0.5,
			"Die Fahne steht am neuen Platz, das ist gratis")
	GameState.move_flag(hut.index, tree.global_position + Vector3(1.5, 0.0, 0.0))
	await _frames(2)

	storage["level"] = 0
	storage["input"] = FactorySim.input_capacity(storage) - 1
	var fir_id := tree.get_instance_id()
	var worker: Dictionary = hut.find_children("*", "ElfCrew", true, false)[0].get("_elves")[0]
	# Der Weg von der Hütte ist weit, er beginnt deshalb gleich neben dem Baum.
	worker["position"] = tree.global_position + Vector3(0.0, 0.0, 1.5)
	worker["task"] = ElfSim.Task.SEEK
	tree.hp = ElfSim.hit_damage() * 2.0
	_check(await _elf_reaches(worker, ElfSim.Task.FELL, 10.0) and worker["target"] == fir_id, "Der Elf geht zum nächsten Baum und fällt ihn")
	_check(await _elf_reaches(worker, ElfSim.Task.TO_DROP, 25.0) and worker["logs"] == Balance.ELF_WORK["carry"],
			"Der Baum fällt, der Elf sammelt seine Stämme ein")
	_check(await _elf_reaches(worker, ElfSim.Task.WAIT, 40.0), "Er kommt mit dem Holz am Polter an")
	await get_tree().create_timer(1.0).timeout
	_check(FactorySim.is_full(storage) and worker["logs"] == Balance.ELF_WORK["carry"] - 1
			and worker["task"] == ElfSim.Task.WAIT, "Ins volle Polter passt nur einer, mit dem Rest wartet er")
	await get_tree().create_timer(Balance.ALERT_DELAY + 0.5).timeout
	problem = FlowStatus.problem(GameState.buildings, GameState.truck, false, GameState.elf_status)
	_check(alert.is_showing() and problem.get("title") == "HUD_ALERT_STORAGE", "Das volle Polter meldet sich")
	storage["input"] = 0
	await get_tree().create_timer(1.0).timeout
	_check(storage["input"] == Balance.ELF_WORK["carry"] - 1 and worker["task"] != ElfSim.Task.WAIT,
			"Ist wieder Platz, gibt er den Rest ab und geht weiter")
	var flag_at := GameState.flag_position(hut.index)
	main.save()
	_check(GameState.load_game() and GameState.flag_position(hut.index).distance_to(flag_at) < 0.01, "Der Spielstand kennt die Fahne")
	GameState.elf_storage()["input"] = 0
	Engine.time_scale = 1.0


## Wo der Umriss vor dem Spieler steht.
func _outline_spot(driver: Player) -> Vector3:
	var at := driver.global_position - driver.global_basis.z * BuildMode.DISTANCE
	return Vector3(at.x, 0.0, at.z)


## Wartet, bis der Elf bei dieser Aufgabe ist.
func _elf_reaches(elf: Dictionary, task: ElfSim.Task, seconds: float) -> bool:
	var left := seconds
	while left > 0.0:
		if elf["task"] == task:
			return true
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
	return false


## Baumarten (docs/specs/baumarten.md): Eine Birke fällen, ihre Stämme aufheben und zu ihrem Preis verkaufen.
func _check_kinds(main: Node, driver: Player) -> void:
	var birch: Node3D = null
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree.kind == "birch":
			birch = tree
			break
	_check(birch != null, "Im Wald stehen Birken")
	if birch == null:
		return
	var stump := birch.global_position
	driver.global_position = stump + Vector3(0.0, 0.1, 25.0)
	birch.take_damage(birch.max_hp, birch.global_position + Vector3(0, 0, 2))
	# Nur was neben dem Stumpf liegt: Woanders fallen gerade noch die goldene Tanne und die Bäume der Elfen.
	var beside := func(piece: Node3D) -> bool: return piece.global_position.distance_to(stump) < 12.0
	for i in 70:
		if get_tree().get_nodes_in_group("log").any(beside):
			break
		await get_tree().create_timer(0.1).timeout
	var recipe: Dictionary = Balance.TREE_KINDS["birch"]
	var lying := get_tree().get_nodes_in_group("log").filter(beside)
	_check(lying.size() == recipe["logs"] and lying.all(func(piece: Node) -> bool: return piece.kind == "birch"),
			"Eine gefällte Birke wird zu Birkenstämmen")
	for attempt in 20:
		lying = get_tree().get_nodes_in_group("log").filter(beside)
		if lying.is_empty() or GameState.carry_used() >= GameState.capacity():
			break
		var spot: Vector3 = lying[0].global_position
		driver.global_position = Vector3(spot.x, 0.1, spot.z)
		await _frames(4)
	_check(GameState.carrying == 3 and GameState.carrying_kinds == {"birch": 3}, "Birkenstämme bleiben in der Hand Birke")
	# Aufträge (docs/specs/auftraege.md): Sie hängen seit der Handsäge da. Hier fehlen genau diese drei Birken.
	var hud: Node = main.get_node("HUD")
	_check(not GameState.order.is_empty() and main.get_node("Auftragstafel").visible and hud.get("_order").visible,
			"Der Auftrag hängt an der Zentrale und steht in der Anzeige")
	GameState.order = {"kind": "birch", "count": 3, "parts": 0}
	var money := GameState.money
	var price := roundi(3 * recipe["log_price"] * GameState.price_factor())
	GameState.sell_carried()
	_check(GameState.money == money + 2 * price and GameState.order["kind"] != "birch",
			"Birkenstämme bringen ihren eigenen Preis, der Auftrag noch einmal so viel, danach hängt ein neuer da")


## Harvester und Skidder (docs/specs/maschinen.md): mit einem Klick fällen, das Bündel greifen und ins Polter ziehen,
## dann einen Elf ans Steuer setzen.
func _check_machines(main: Node, driver: Player) -> void:
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.money = Balance.HARVESTER["cost"] + Balance.SKIDDER["cost"]
	_check(GameState.buy_machine("harvester") and GameState.buy_machine("skidder"), "Harvester und Skidder gekauft")
	await _frames(3)
	var harvester: Harvester = main.get_node_or_null("Harvester")
	var skidder: Skidder = main.get_node_or_null("Skidder")
	_check(harvester != null and skidder != null, "Beide Maschinen stehen in der Welt")
	if harvester == null or skidder == null:
		return

	var fir: Node3D = null
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree.kind == "fir" and not tree.golden and tree.global_position.length() > 20.0:
			fir = tree
			break
	var root := fir.global_position
	# Freie Bahn, damit der Test nicht davon abhängt, was sonst noch hier steht.
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree != fir and tree.global_position.distance_to(root) < 18.0:
			tree.remove_from_group("tree")
			tree.queue_free()
	harvester.global_position = root + Vector3(0.0, 0.0, 7.0)
	driver.global_position = harvester.global_position + Vector3(-3.5, 0.1, 0.0)
	driver.look_at(harvester.global_position + Vector3.UP * 0.1)
	await _frames(3)
	_check(Drivable.near == harvester and GameState.near_vehicle, "Der Spieler steht am Harvester")
	await _press_interact()
	_check(harvester.is_driven() and driver.collision.disabled, "In den Harvester eingestiegen")
	await _frames(3)
	_check(harvester.target == fir, "Der Kran nimmt den Baum, zu dem der Spieler schaut")
	var standing := GameState.trees_left
	_check(harvester.cut_target() and not harvester.cut_target(), "Ein Klick startet, bis zum Ende zählt kein zweiter")
	await get_tree().create_timer(HarvesterSim.seconds_per_tree("fir") + 0.8).timeout
	var bundle: Array[Node3D] = []
	for piece: Node3D in get_tree().get_nodes_in_group("log"):
		if piece.global_position.distance_to(harvester.global_position) < 7.0:
			bundle.append(piece)
	_check(GameState.trees_left == standing - 1 and not is_instance_valid(fir), "Der Baum ist gefällt und zählt")
	_check(bundle.size() == Balance.LOGS_PER_TREE, "Seine Stämme liegen als Bündel neben der Maschine (%d)" % bundle.size())
	await _press_interact()
	_check(not GameState.driving, "Aus dem Harvester ausgestiegen")

	if bundle.is_empty():
		return
	var pile := bundle[0].global_position
	skidder.global_position = Vector3(pile.x, 0.0, pile.z) - Skidder.GRAPPLE - Vector3(0.0, 0.0, 1.0)
	harvester.global_position = root + Vector3(-12.0, 0.0, 7.0)
	driver.global_position = root + Vector3(0.0, 0.1, 25.0)
	skidder.enter()
	await _frames(2)
	_check(skidder.use() == Machines.SkidderAction.GRAB, "Der Skidder greift das Bündel")
	await get_tree().create_timer(Balance.SKIDDER["grab_seconds"] + 0.3).timeout
	_check(GameState.machines["skidder"]["logs"] == bundle.size() and get_tree().get_nodes_in_group("log").filter(
			func(piece: Node3D) -> bool: return piece.global_position.distance_to(pile) < 3.0).is_empty(),
			"Das ganze Bündel hängt am Greifer")
	var storage := GameState.elf_storage()
	storage["input"] = 0
	storage["input_kinds"] = {}
	skidder.speed = 0.0
	skidder.global_position = GameState.building_position(GameState.buildings.find(storage)) + Vector3(0.0, 0.0, 6.0)
	await _frames(2)
	_check(skidder.hint() == "HUD_HINT_SKIDDER_STORE" and skidder.use() == Machines.SkidderAction.STORE,
			"Am Polter zieht er es hinein")
	_check(storage["input"] == bundle.size() and GameState.machines["skidder"]["logs"] == 0, "Die Stämme liegen im Polter")
	await get_tree().create_timer(Balance.SKIDDER["drop_seconds"] + 0.2).timeout
	skidder.leave()

	# Ein Elf am Steuer: Die Fahne steht bei Bäumen, die Maschine ein Stück daneben.
	var hut := -1
	for i in GameState.buildings.size():
		if GameState.buildings[i]["type"] == "elf_hut":
			hut = i
	GameState.buildings[hut]["elves"] = 1
	GameState.money = 1000
	var away: Node3D = null
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if not tree.golden and tree.global_position.distance_to(root) > 40.0:
			away = tree
			break
	GameState.move_flag(hut, away.global_position + Vector3(1.5, 0.0, 0.0))
	# Weit genug weg, dass vom Start aus kein Baum des Reviers in Reichweite ist.
	harvester.global_position = away.global_position.move_toward(Vector3.ZERO,
			Balance.ELF_WORK["radius"] + Balance.HARVESTER["reach"] + 3.0)
	driver.global_position = harvester.global_position + Vector3(-3.5, 0.1, 0.0)
	driver.look_at(harvester.global_position + Vector3.UP * 0.1)
	await _frames(3)
	await _press_key(&"driver")
	_check(GameState.machines["harvester"]["hut"] == hut, "F setzt einen Elf ans Steuer")
	driver.global_position = harvester.global_position + Vector3(0.0, 0.1, 40.0)
	standing = GameState.trees_left
	var stood := harvester.global_position
	Engine.time_scale = 3.0
	for i in 100:
		if GameState.trees_left <= standing - 2:
			break
		await get_tree().create_timer(0.5).timeout
	Engine.time_scale = 1.0
	_check(GameState.trees_left <= standing - 2 and harvester.global_position.distance_to(stood) > 1.0,
			"Der Harvester fährt und fällt allein")
	main.save()
	_check(GameState.load_game() and GameState.machines["harvester"]["hut"] == hut and not GameState.lying.is_empty(),
			"Der Spielstand kennt Fahrer und Stämme am Boden")
	GameState.release_driver()


## Schreinerei und Fertighaus-Werk (docs/specs/schreinerei.md): bauen, Bretter abgeben, Möbel mitnehmen, ein Haus
## verkaufen, eins behalten und aufstellen, dazu eine Fahrt des LKW zu beiden.
func _check_goods(main: Node, driver: Player) -> void:
	var shop_spot := Vector3(-40.0, 0.0, -82.0)
	var works_spot := Vector3(-66.0, 0.0, -82.0)
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if minf(tree.global_position.distance_to(shop_spot), tree.global_position.distance_to(works_spot + Vector3(0.0, 0.0, 5.0))) < 24.0:
			tree.remove_from_group("tree")
			tree.queue_free()
	await _frames(2)
	GameState.carrying = 0
	GameState.sled_parked = false
	GameState.carry_level = 2
	GameState.money = 0
	var carpentry := await _build(main, driver, "carpentry", shop_spot, BuildMode.DISTANCE) as Carpentry
	_check(carpentry != null and GameState.money == 0, "Schreinerei steht und ist bezahlt")
	var works := await _build(main, driver, HouseSim.WORKS, works_spot, BuildMode.DISTANCE_WORKS) as HouseWorks
	_check(works != null and GameState.money == 0, "Fertighaus-Werk steht und ist bezahlt")
	if carpentry == null or works == null:
		return
	var shop := GameState.buildings[carpentry.index]
	var yard := GameState.buildings[works.index]

	Wood.add(GameState, "carrying_boards", "oak", 8)
	await _stand_at(driver, shop_spot + Vector3(0.0, 0.1, 5.5), shop_spot)
	_check(GameState.building_hint == "HUD_HINT_DELIVER_BOARDS", "An der Schreinerei steht der Hinweis zum Abgeben")
	await _press_interact()
	_check(shop["input"] == 8 and GameState.carrying_boards == 0, "Acht Bretter in der Schreinerei abgegeben")
	Engine.time_scale = 4.0
	await get_tree().create_timer(Balance.BUILDINGS["carpentry"]["seconds"] + 1.0).timeout
	Engine.time_scale = 1.0
	await _press_interact()
	_check(Wood.tally(GameState, "carrying_furniture") == {"oak": 1}, "Aus Eiche wurde ein Tisch, er kommt mit")

	await _stand_at(driver, works_spot + Vector3(0.0, 0.1, 9.0), works_spot)
	await _press_interact()
	_check(Wood.tally(yard, "furniture") == {"oak": 1}, "Der Tisch steht im Fertighaus-Werk")
	Wood.add(yard, "used", "fir", 52)
	Wood.add(yard, "input", "fir", 8)
	Wood.add(yard, "furniture", "fir", 3)
	await _press_interact()
	_check(yard["kept"], "E merkt das Haus vor, noch während es wächst")
	await _press_interact()
	_check(not yard["kept"], "Noch einmal E gibt es zum Verkauf frei")
	# Nebenher geht Lohn ab, und Elfen verkaufen Holz. Deshalb zählt der gemeldete Preis und nicht der Kontostand.
	# Ein Haus zählt auch für den Auftrag. Dessen Bonus käme sonst je nach Welt noch dazu.
	GameState.order = {}
	var sold: Array[int] = []
	var note := func(_index: int, amount: int) -> void: sold.append(amount)
	GameState.house_sold.connect(note)
	var loader_seen := false
	var tallest := 0.0
	Engine.time_scale = 4.0
	for i in 600:
		await get_tree().physics_frame
		var loader: LowLoader = works.get("_loader")
		loader_seen = loader_seen or loader.visible
		tallest = maxf(tallest, (works.get("_house") as Node3D).position.y)
		if not sold.is_empty():
			break
	Engine.time_scale = 1.0
	GameState.house_sold.disconnect(note)
	var worth := roundi(2 * (60 * Balance.BOARD_PRICE + 3 * 48 + 240) * GameState.price_factor())
	_check(sold.size() == 1 and sold[0] == worth and GameState.money > 0, "Haus für %d € verkauft (%s)" % [worth, sold])
	_check(loader_seen and tallest > 0.8 and yard["used"] == 0, "Der Tieflader hat es geholt, der Hof ist frei")

	Wood.add(yard, "used", "fir", 60)
	Wood.add(yard, "fitted", "fir", 4)
	await _press_interact()
	var outline: BuildMode = main.get_node_or_null("Bauplatz")
	_check(outline != null and yard["kept"] and outline.type == HouseSim.HOUSE, "E am fertigen Haus zeigt den Umriss zum Aufstellen")
	if outline == null:
		return
	outline.cancel()
	await _frames(2)
	_check(HouseSim.is_ready(yard), "Wer abbricht, behält das Haus")
	await _press_interact()
	outline = main.get_node_or_null("Bauplatz")
	await _stand_at(driver, shop_spot + Vector3(0.0, 0.1, 26.0), shop_spot)
	_check(outline != null and outline.spot_free, "Neben der Schreinerei ist Platz für das Haus")
	if outline == null:
		return
	outline.confirm()
	await _frames(3)
	var home: ElfHouse = null
	for building: Building in get_tree().get_nodes_in_group("building"):
		if building is ElfHouse:
			home = building
	_check(home != null and yard["used"] == 0 and not yard["kept"], "Das eigene Haus steht, der Hof ist frei")
	if home != null:
		_check(Crew.free_places(GameState.buildings[home.index]) == 4, "Darin ist Platz für vier Elfen")
		GameState.money = Balance.ELF["cost"]
		_check(GameState.hire_elf(home.index), "Ein Elf zieht ein")
		await _frames(3)
		_check(not home.find_children("*", "ElfView", true, false).is_empty(), "Er steht vor dem Haus")
	main.save()
	_check(GameState.load_game() and GameState.has_building(HouseSim.HOUSE), "Der Spielstand kennt das eigene Haus")
	await _check_goods_truck(main, driver, shop_spot)


## Der LKW kommt von der Schreinerei zum Werk und weiter, ohne durch ein Gebäude zu fahren.
func _check_goods_truck(main: Node, driver: Player, shop_spot: Vector3) -> void:
	var post := shop_spot + Vector3(0.0, 0.0, 30.0)
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree.global_position.distance_to(post) < 12.0:
			tree.remove_from_group("tree")
			tree.queue_free()
	driver.global_position = Vector3(0.0, 0.1, 15.0)
	GameState.money = Balance.TRUCK["cost"]
	GameState.place_loading_spot(post, 0.0)
	await _frames(3)
	var truck := GameState.truck
	var shop := TruckSim.building_at(TruckSim.Stop.CARPENTRY, GameState.buildings)
	var yard := TruckSim.building_at(TruckSim.Stop.HOUSE_WORKS, GameState.buildings)
	Wood.add(shop, "output", "birch", 2)
	Wood.add(truck, "boards", "fir", 80)
	truck["stop"] = TruckSim.Stop.CARPENTRY
	truck["position"] = TruckSim.stop_position(truck, GameState.buildings)
	truck["driving"] = false
	var delivered := false
	var closest := INF
	Engine.time_scale = 4.0
	for i in 1200:
		await get_tree().physics_frame
		var here := TruckSim.flat(truck["position"])
		for building: Building in get_tree().get_nodes_in_group("building"):
			if building is Carpentry or building is HouseWorks:
				for part in building.footprint():
					closest = minf(closest, here.distance_to(TruckSim.flat(building.to_global(Vector3(part.x, 0.0, part.y)))) - part.z)
		delivered = delivered or yard["furniture"] + yard["fitted"] >= 2
		if delivered and truck["stop"] == TruckSim.Stop.SIGN and truck["driving"]:
			break
	Engine.time_scale = 1.0
	_check(delivered and shop["input"] + shop["output"] * 8 > 0,
			"Der LKW bringt 60 Bretter und die Möbel ins Werk, der Rest bleibt in der Schreinerei")
	_check(truck["stop"] == TruckSim.Stop.SIGN, "Leer fährt er gleich wieder zum Ladeplatz")
	_check(closest > 0.6, "Er fährt an den neuen Gebäuden vorbei, nicht hindurch (%.1f m)" % closest)
	main.save()


## Seilbahn (docs/specs/foerderstrecken.md): mit zwei Klicks vom Polter zum Sägewerk, die Stämme fahren hinüber, und
## dieselben zwei Klicks reißen sie wieder ab.
func _check_ropeway(main: Node, driver: Player) -> void:
	var pile := RopewaySim.find("storage", GameState.buildings)
	var mill := RopewaySim.find("sawmill", GameState.buildings)
	var link := RopewaySim.pair(GameState.buildings.find(pile), GameState.buildings.find(mill), GameState.buildings)
	var pile_at := GameState.building_position(link.x)
	var mill_at := GameState.building_position(link.y)
	var stand := (pile_at + mill_at) / 2.0 + Vector3(16.0, 0.1, 0.0)
	await _stand_at(driver, stand, pile_at)
	GameState.build_requested.emit(RopewaySim.BUILD_TYPE)
	await _frames(3)
	var mode: RopewayMode = main.get_node_or_null("Bauplatz")
	_check(mode != null and mode.looked_at == link.x and GameState.build_mode, "Das angeschaute Polter ist hervorgehoben")
	if mode == null:
		return
	_click(MOUSE_BUTTON_LEFT)
	await _stand_at(driver, stand, mill_at)
	var cost := RopewaySim.price(mode.path)
	_check(mode.first == link.x and mode.looked_at == link.y and cost > 0,
			"Zum Sägewerk erscheint die Strecke (%d € für %.0f m)" % [cost, RopewaySim.length(mode.path)])
	GameState.money = cost - 1
	_click(MOUSE_BUTTON_LEFT)
	_check(not pile.has("rope") and GameState.money == cost - 1, "Ohne genug Geld entsteht nichts")
	GameState.money = cost
	_click(MOUSE_BUTTON_LEFT)
	_check(pile.has("rope") and GameState.money == 0, "Der zweite Klick baut die Seilbahn und bezahlt sie")
	await _frames(3)
	var standing := get_tree().get_nodes_in_group("ropeway").size()
	_check(standing == 1 and get_tree().get_nodes_in_group("mast").size() >= 4 and not GameState.build_mode,
			"Sie steht mit ihren Masten in der Welt")

	Wood.remove(mill, "input", mill["input"])
	Wood.remove(mill, "output", mill["output"])
	Wood.add(pile, "input", "oak", 6)
	var ropeway: Ropeway = get_tree().get_first_node_in_group("ropeway")
	var hung := false
	Engine.time_scale = 4.0
	for i in 900:
		await get_tree().physics_frame
		hung = hung or not (ropeway.get("_hooks") as Array).is_empty()
		if Wood.tally(mill, "output").get("oak", 0) > 0:
			break
	Engine.time_scale = 1.0
	_check(hung and Wood.tally(mill, "output").get("oak", 0) > 0, "Eichenstämme fahren hinüber und werden zu Brettern")

	await _stand_at(driver, stand, mill_at)
	GameState.build_requested.emit(RopewaySim.BUILD_TYPE)
	await _frames(3)
	_click(MOUSE_BUTTON_LEFT)
	await _stand_at(driver, stand, pile_at)
	var before := GameState.money
	_click(MOUSE_BUTTON_LEFT)
	_check(not pile.has("rope") and GameState.money == before + cost, "Dieselben zwei Klicks reißen sie ab, das Geld ist wieder da")
	await _frames(3)
	_check(get_tree().get_nodes_in_group("ropeway").is_empty() and get_tree().get_nodes_in_group("mast").is_empty(),
			"Auch in der Welt ist sie weg")
	GameState.build_requested.emit(RopewaySim.BUILD_TYPE)
	await _frames(3)
	_click(MOUSE_BUTTON_RIGHT)
	await _frames(3)
	_check(main.get_node_or_null("Bauplatz") == null and not GameState.build_mode, "Rechtsklick bricht ab")


## Klickt mit der echten Maustaste, damit auch geprüft ist, wer den Klick bekommt.
## Sammelobjekte (docs/specs/sammelobjekte.md): Ein Stück fällt mit seinem Baum, wird im Vorbeigehen aufgehoben und hängt
## dann an der Tanne. Eins holt der Harvester herunter. Mit dem zwölften kommt die goldene Nagelfeile.
func _check_trinkets(main: Node, driver: Player) -> void:
	var field: TrinketField = main.get_node("Schmuck")
	var shown: TrinketTree = main.get_node("Schmucktanne")
	var hud: Node = main.get_node("HUD")
	var view: TrinketView = hud.get("_trinket")
	var promotion: PromotionView = hud.get("_promotion")
	var trees := {}
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		trees[tree.index] = tree
	var hanging: Array = Trinkets.PIECES.keys().filter(func(piece: String) -> bool:
		return field.piece(piece) != null and field.piece(piece).is_hanging())
	_check(hanging.size() >= 8 and GameState.trinkets.is_empty() and shown.shown().is_empty() and not shown.is_lit(),
			"Schmuck hängt im Wald (%d Stück), die Tanne an der Zentrale ist kahl" % hanging.size())
	(hud.get("_payout") as PayoutView).clear()
	promotion.clear()

	var piece: String = hanging[0]
	var tree: Node3D = trees[GameState.trinket_trees[piece]]
	driver.global_position = tree.global_position + Vector3(0.0, 0.1, 14.0)
	tree.take_damage(tree.max_hp, tree.global_position + Vector3(0, 0, 2))
	await get_tree().create_timer(Trinket.FALL_SECONDS + 0.2).timeout
	var lying := field.piece(piece)
	_check(lying != null and lying.is_lying() and lying.global_position.distance_to(tree.global_position) < 4.0
			and GameState.trinkets.is_empty(), "Mit dem Baum fällt das Schmuckstück in den Schnee und wartet dort")
	await get_tree().create_timer(Trinket.SEEN_SECONDS).timeout
	if lying != null:
		await _walk_to(driver, lying)
	_check(GameState.trinkets == ([piece] as Array[String]) and shown.shown() == GameState.trinkets
			and SaveFile.read(TEST_SAVE).get("trinkets") == [piece], "Aufgehoben, es hängt an der Tanne und steht im Spielstand")
	_check(view.is_showing() and view.texts() == [tr(Trinkets.PIECES[piece]), "1 von 12"], "Die Tafel sagt, was es war")
	view.clear()
	GameState.promoted.emit(GameState.career, 0)
	GameState.trinket_found.emit(piece)
	await _frames(4)
	_check(promotion.is_showing() and not view.is_showing() and view.waiting() == 1, "Zwei Tafeln stehen nie übereinander")
	promotion.clear()
	view.clear()

	driver.global_position = GameState.START_POSITION
	for other: String in hanging.slice(1):
		var cut: Node3D = trees[GameState.trinket_trees[other]]
		if not cut.falling:
			cut.cut_by_machine()
			cut.queue_free()
	await get_tree().create_timer(Trinket.FALL_SECONDS + 0.2).timeout
	_check(GameState.trinkets.size() == 1 and not GameState.has_gold_file(), "Was der Harvester herunterholt, bleibt liegen")
	# Ein paar Bäume hat dieser Test weiter oben weggeräumt, ohne sie zu fällen. Deren Schmuck gilt hier als gefunden.
	for other: String in Trinkets.PIECES:
		if field.piece(other) == null and not GameState.trinkets.has(other):
			GameState.trinkets.append(other)
	await get_tree().create_timer(Trinket.SEEN_SECONDS).timeout
	for other: String in hanging.slice(1):
		await _walk_to(driver, field.piece(other))
	_check(GameState.trinkets.size() == 12 and shown.is_lit(), "Alle zwölf gefunden, die Lichterkette ist an")
	var oak: Node3D = null
	for other: Node3D in get_tree().get_nodes_in_group("tree"):
		if other.kind == "oak":
			oak = other
			break
	driver.global_position = oak.global_position + Vector3(0.0, 0.1, 2.0)
	driver.target = oak
	driver.hit_target()
	_check(GameState.current_tool()["name"] == "TOOL_GOLD_FILE" and oak.falling, "Ein Strich mit der goldenen Nagelfeile fällt eine Eiche")
	view.clear()
	GameState.trinkets.clear()
	GameState.changed.emit()


func _walk_to(driver: Player, thing: Node3D) -> void:
	driver.global_position = Vector3(thing.global_position.x, 0.1, thing.global_position.z)
	await _frames(4)


func _click(button: MouseButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


## Stellt den Umriss auf, bestätigt ihn und gibt das neue Gebäude zurück.
func _build(main: Node, driver: Player, type: String, at: Vector3, distance: float) -> Building:
	await _stand_at(driver, at + Vector3(0.0, 0.1, distance), at)
	GameState.money = Balance.BUILDINGS[type]["cost"]
	GameState.build_requested.emit(type)
	await _frames(3)
	var outline: BuildMode = main.get_node_or_null("Bauplatz")
	if outline == null or not outline.spot_free:
		return null
	outline.confirm()
	await _frames(3)
	for building: Building in get_tree().get_nodes_in_group("building"):
		if building.index == GameState.buildings.size() - 1 and not building is ElfFlag:
			return building
	return null


func _stand_at(driver: Player, at: Vector3, look: Vector3) -> void:
	driver.global_position = at
	driver.velocity = Vector3.ZERO
	driver.look_at(Vector3(look.x, at.y, look.z))
	await _frames(3)


## Drückt E über die echte Taste, damit auch geprüft ist, wer sie bekommt.
func _press_interact() -> void:
	await _press_key(&"interact")


func _press_key(action: StringName) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = InputSetup.KEYS[action]
		key.pressed = down
		Input.parse_input_event(key)
		# Sonst kommt die Taste auf einem ausgelasteten Rechner erst nach den nächsten Physik-Schritten an.
		Input.flush_buffered_events()
		await _frames(2)


## Abkürzungen zum Testen (docs/specs/testabkuerzungen.md): ohne Testmodus tut keine Taste etwas,
## mit ihm gibt es Geld und Tempo, und ein fertiger Spielstand baut die Welt dazu auf.
func _check_dev_tools(main: Node) -> void:
	DevTools.reset()
	DevTools.test_save_path = TEST_DEV_SAVE
	var overlay: DevOverlay = main.get_node_or_null("Testmodus")
	_check(overlay != null and not overlay.visible, "Testmodus ist da und zeigt nichts, solange er aus ist")
	if overlay == null:
		return
	var money := GameState.money
	_check(not overlay.press(KEY_1) and GameState.money == money and GameState.save_path == TEST_SAVE,
			"Ohne Testmodus tun die Abkürzungen nichts")
	overlay.press(KEY_F1)
	_check(DevTools.active and overlay.visible, "F1 schaltet den Testmodus ein und zeigt ihn an")
	overlay.press(KEY_1)
	_check(GameState.money == money + DevTools.MONEY_STEP and GameState.save_path == TEST_DEV_SAVE,
			"Abkürzung gibt Geld, gespeichert wird ab jetzt in die Testdatei")
	overlay.press(KEY_2)
	_check(is_equal_approx(Engine.time_scale, DevTools.FAST_FORWARD), "Vorspulen läuft")
	overlay.press(KEY_F1)
	_check(not DevTools.active and is_equal_approx(Engine.time_scale, 1.0) and overlay.visible,
			"F1 schaltet aus, das Tempo ist wieder normal, der Hinweis auf den Testspielstand bleibt")

	# Die Taste selbst lädt die Szene neu. Das ginge hier nicht, weil der Rauchtest die Szene ist.
	DevTools.toggle(true)
	var preset := DevTools.PRESETS[1]
	_check(DevTools.load_preset(1), "Fertiger Spielstand geladen (%s)" % preset["name"])
	main.queue_free()
	await _frames(2)
	GameMenu.skip_main_menu = true
	var world := MAIN_SCENE.instantiate()
	add_child(world)
	await _frames(3)
	_check(GameState.trees_left == GameState.trees_total - int(preset["felled"]),
			"Welt des Spielstands steht: %d Bäume gefällt" % preset["felled"])
	_check(get_tree().get_nodes_in_group("building").size() == 1
			and get_tree().get_first_node_in_group("vehicle") != null,
			"Sägewerk und Rückewagen des Spielstands stehen in der Welt")
	DevTools.reset()
	GameState.save_path = TEST_SAVE
	if FileAccess.file_exists(TEST_DEV_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DEV_SAVE))


func _spawn_log(world: Node, at: Vector3) -> RigidBody3D:
	var log_body: RigidBody3D = LOG_SCENE.instantiate()
	log_body.position = at
	world.add_child(log_body)
	return log_body


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FEHLER "), what)
	if not ok:
		_failed = true
