extends Node
## Rauchtest für die Kernschleife: fällen, einsammeln, verkaufen, kaufen.
## Start: godot --headless --path game res://tests/smoke_test.tscn
## Endet mit Exit-Code 0 bei Erfolg und 1 bei einem Fehler.

const MAIN_SCENE := preload("res://scenes/main.tscn")
## Eigene Datei, damit der Test den echten Spielstand nicht anfasst.
const TEST_SAVE := "user://smoke_test_save.json"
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
	_check(total > 300, "Wald gepflanzt (%d Bäume)" % total)

	var tree: Node3D = get_tree().get_first_node_in_group("tree")
	var tree_pos: Vector3 = tree.global_position
	tree.take_damage(tree.MAX_HP, tree.global_position + Vector3(0, 0, 2))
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

	GameState.money = 100
	GameState.buy_tool()
	_check(GameState.tool_level == 1 and GameState.money == 100 - Balance.TOOLS[1]["cost"], "Handsäge gekauft")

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
	shop.close()
	_check(not GameState.menu_open, "Laden schließt sich")

	main.save()
	var seed_before := GameState.world_seed
	GameState.new_game()
	_check(GameState.money == 0 and GameState.felled.is_empty(), "Neues Spiel setzt alles zurück")
	_check(GameState.load_game(), "Spielstand lässt sich laden")
	_check(GameState.money == 100 - Balance.TOOLS[1]["cost"] and GameState.tool_level == 1, "Geld und Werkzeug sind wieder da")
	_check(GameState.felled.size() == 1 and GameState.world_seed == seed_before, "Wald und gefällter Baum sind wieder da")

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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

	print("RAUCHTEST: ", "FEHLGESCHLAGEN" if _failed else "BESTANDEN")
	get_tree().quit(1 if _failed else 0)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FEHLER "), what)
	if not ok:
		_failed = true
