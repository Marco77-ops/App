extends Node
## Rauchtest für die Kernschleife: fällen, einsammeln, verkaufen, kaufen.
## Start: godot --headless --path game res://tests/smoke_test.tscn
## Endet mit Exit-Code 0 bei Erfolg und 1 bei einem Fehler.

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _failed := false


func _ready() -> void:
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

	player.global_position = Vector3(0, 0.1, 5.5)
	await _frames(6)
	_check(GameState.money == 3 * GameState.LOG_PRICE, "Stämme an der Zentrale verkauft")
	_check(GameState.near_hut, "Verkaufszone erkannt")

	GameState.money = 100
	GameState.buy_tool()
	_check(GameState.tool_level == 1 and GameState.money == 60, "Handsäge gekauft")

	print("RAUCHTEST: ", "FEHLGESCHLAGEN" if _failed else "BESTANDEN")
	get_tree().quit(1 if _failed else 0)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FEHLER "), what)
	if not ok:
		_failed = true
