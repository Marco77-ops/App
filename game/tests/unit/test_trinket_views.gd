extends GutTest
## Unit-Tests für alles, was man von den Sammelobjekten sieht (P3-13), soweit es ohne Fenster prüfbar ist: Modelle, Stück im
## Baum und im Schnee, Tanne neben der Zentrale, Tafel und goldene Nagelfeile.

const TEST_SAVE := "user://unit_test_trinket_views_save.json"
const TREE_SCENE := preload("res://scenes/fir_tree.tscn")
const TOOL_VIEW := preload("res://scripts/tool_view.gd")
const TREE_AT := Vector3(30.0, 0.0, 0.0)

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


## Ein Wald aus einem Baum mit der Nummer 0, in dem der Nussknacker hängt.
func _forest(kind := "fir", standing := true) -> TrinketField:
	var plan: Array[Dictionary] = [{"spot": Vector2(TREE_AT.x, TREE_AT.z), "size": 1.2, "shape": 1, "golden": false, "kind": kind}]
	GameState.register_trees(1, 1)
	GameState.register_trinkets({"nutcracker": 0})
	if standing:
		var tree: Node3D = TREE_SCENE.instantiate()
		tree.index = 0
		tree.size = 1.2
		tree.kind = kind
		tree.variant = 1
		tree.position = TREE_AT
		add_child_autofree(tree)
	else:
		GameState.felled.append(0)
	var field := TrinketField.new()
	add_child_autofree(field)
	field.hide_pieces(plan)
	return field


func _player(at: Vector3) -> Node3D:
	var player := Node3D.new()
	player.add_to_group("player")
	player.position = at
	return add_child_autofree(player)


func _found(count: int) -> void:
	GameState.trinkets.assign(Trinkets.PIECES.keys().slice(0, count))
	GameState.changed.emit()


func _view() -> TrinketView:
	return add_child_autofree(TrinketView.new())


# --- Modelle ---

func test_every_piece_has_a_model_of_the_same_size() -> void:
	for piece: String in Trinkets.PIECES:
		var box := TrinketModel.mesh(piece).get_aabb()
		assert_between(box.get_longest_axis_size(), 0.45, 0.85, piece)
		assert_lt(box.get_center().length(), 0.12, "%s sitzt in der Mitte" % piece)
	assert_eq(TrinketModel.mesh("sock"), TrinketModel.mesh("sock"), "Wird nur einmal gebaut")


func test_pieces_hang_at_the_edge_of_every_crown() -> void:
	for kind: String in Balance.TREE_KINDS:
		for variant in LowPoly.variants(kind):
			var at := LowPoly.hang_point(kind, variant)
			var closest := INF
			for corner in LowPoly.tree(kind, variant).get_faces():
				closest = minf(closest, corner.distance_to(at))
			assert_lt(closest, 1.1, "%s %d: hängt am Laub" % [kind, variant])
			assert_gt(at.y, 1.5, "%s %d: über dem Kopf" % [kind, variant])


# --- Im Baum und im Schnee ---

func test_a_piece_hangs_on_the_side_towards_the_centre() -> void:
	for kind: String in Balance.TREE_KINDS:
		var piece := _forest(kind).piece("nutcracker")
		assert_true(piece.is_hanging())
		assert_lt(piece.global_position.x, TREE_AT.x - 0.8, kind)
		assert_almost_eq(piece.global_position.z, TREE_AT.z, 0.05, kind)
		assert_almost_eq(piece.global_basis.get_scale().x, 1.0, 0.01, "%s: so groß wie alle" % kind)


func test_a_hanging_piece_is_not_picked_up() -> void:
	var piece := _forest().piece("nutcracker")
	_player(Vector3(piece.global_position.x, 0.1, piece.global_position.z))
	await wait_process_frames(3)
	assert_eq(GameState.trinkets.size(), 0)


func test_a_felled_tree_drops_it_into_the_snow() -> void:
	var field := _forest()
	var piece := field.piece("nutcracker")
	GameState.tree_felled(0)
	assert_false(piece.is_hanging())
	assert_eq(piece.get_parent(), field, "Fällt nicht mit dem Baum um")
	await wait_seconds(Trinket.FALL_SECONDS + 0.2)
	assert_lt(piece.global_position.y, 0.6)
	assert_lt(TruckSim.flat(piece.global_position).distance_to(TruckSim.flat(TREE_AT)), 3.0)


## Wer mit der Nagelfeile fällt, steht direkt daneben. Ohne die Pause sähe man das Stück nie im Schnee liegen.
func test_it_lies_there_for_a_moment_before_it_is_picked_up() -> void:
	var field := _forest()
	_player(TREE_AT - TREE_AT.normalized() * 1.5)
	GameState.tree_felled(0)
	await wait_seconds(Trinket.FALL_SECONDS + 0.3)
	assert_eq(GameState.trinkets.size(), 0)
	assert_true(field.piece("nutcracker") != null and field.piece("nutcracker").is_lying())
	await wait_seconds(Trinket.SEEN_SECONDS)
	assert_eq(GameState.trinkets, ["nutcracker"] as Array[String])


func test_walking_over_it_picks_it_up() -> void:
	var field := _forest("fir", false)
	var piece := field.piece("nutcracker")
	assert_false(piece.is_hanging(), "Baum schon gefällt, wie in einem alten Spielstand")
	var player := _player(piece.global_position + Vector3(5.0, 0.0, 0.0))
	await wait_process_frames(3)
	assert_eq(GameState.trinkets.size(), 0, "Zu weit weg")
	player.global_position = piece.global_position + Vector3(1.5, 0.0, 0.0)
	await wait_process_frames(3)
	assert_eq(GameState.trinkets, ["nutcracker"] as Array[String])
	assert_null(field.piece("nutcracker"), "Ist aus der Welt verschwunden")


func test_a_find_is_heard_at_once() -> void:
	_forest()
	GameState.find_trinket("nutcracker")
	var playing: Array = Sfx.get("_players").map(func(player: AudioStreamPlayer) -> AudioStream: return player.stream)
	assert_has(playing, Sfx.get("_streams")[&"trinket"])


func test_found_pieces_are_not_in_the_forest() -> void:
	GameState.trinkets.assign(["nutcracker"])
	assert_null(_forest().piece("nutcracker"))


func test_a_building_pushes_it_aside() -> void:
	var field := _forest("fir", false)
	var piece := field.piece("nutcracker")
	var before := piece.global_position
	var rock := Node3D.new()
	rock.add_to_group("rock")
	rock.set_meta(&"radius", 3.0)
	rock.position = Vector3(before.x, 0.0, before.z)
	add_child_autofree(rock)
	GameState.building_placed.emit(0)
	await wait_process_frames(2)
	assert_gt(TruckSim.flat(piece.global_position).distance_to(TruckSim.flat(before)), 3.0)


## Nur Werkzeuge und Tests räumen Bäume weg, ohne sie zu fällen. Nach dem nächsten Laden hängt das Stück wieder dort.
func test_a_tree_that_just_vanishes_breaks_nothing() -> void:
	var field := _forest()
	get_tree().get_first_node_in_group("tree").free()
	assert_null(field.piece("nutcracker"))
	GameState.building_placed.emit(0)
	GameState.tree_felled(0)
	await wait_process_frames(2)
	assert_eq(GameState.trinkets.size(), 0)


func test_it_jingles_more_often_when_you_are_close() -> void:
	assert_eq(Trinket.jingle_pause(Balance.TRINKETS["jingle_range"] + 1.0), INF)
	assert_lt(Trinket.jingle_pause(3.0), Trinket.jingle_pause(15.0))
	assert_gt(Trinket.jingle_pause(0.0), 1.0, "Nie ein Dauerton")


# --- Die Tanne neben der Zentrale ---

func test_the_tree_is_bare_at_the_start() -> void:
	var tree: TrinketTree = add_child_autofree(TrinketTree.new())
	assert_eq(tree.shown(), [] as Array[String])
	assert_eq(tree.sign_text(), "0 von 12")
	assert_false(tree.is_lit())


func test_found_pieces_hang_on_it() -> void:
	var tree: TrinketTree = add_child_autofree(TrinketTree.new())
	_found(7)
	assert_eq(tree.shown().size(), 7)
	assert_eq(tree.sign_text(), "7 von 12")
	assert_false(tree.is_lit())
	_found(12)
	assert_eq(tree.shown().size(), 12)
	assert_true(tree.is_lit(), "Lichterkette an")


func test_everybody_walks_around_the_tree() -> void:
	var tree: TrinketTree = add_child_autofree(TrinketTree.new())
	tree.global_position = Vector3(50.0, 0.0, 50.0)
	var near := WalkMap.obstacles(get_tree()).filter(func(thing: Vector3) -> bool:
		return Vector2(thing.x, thing.y).distance_to(Vector2(50.0, 50.0)) < 0.1)
	assert_eq(near.size(), 1)
	assert_false(tree.is_in_group("tree"), "Man kann sie nicht fällen, und sie zählt nicht mit")


## Der LKW hält an der Zentrale neben der Tanne. Steht sie im Weg, sucht er für immer einen Platz.
func test_the_truck_still_reaches_its_stop() -> void:
	var main := preload("res://scripts/main.gd")
	var stop := TruckSim.flat(Balance.TRUCK_HUT_STOP)
	var gap := TruckSim.flat(main.TRINKET_TREE_AT).distance_to(stop) - TrinketTree.RADIUS
	assert_gt(gap, TruckRoute.CLEARANCES[0])


# --- Die Tafel ---

func test_the_panel_says_what_was_found() -> void:
	var view := _view()
	GameState.trinkets.assign(["ball", "nutcracker"])
	GameState.trinket_found.emit("nutcracker")
	await wait_process_frames(2)
	assert_true(view.is_showing())
	assert_eq(view.texts(), ["Nussknacker", "2 von 12"])


func test_the_panel_waits_for_menus_and_other_panels() -> void:
	var view := _view()
	GameState.menu_open = true
	GameState.trinkets.assign(["ball"])
	GameState.trinket_found.emit("ball")
	await wait_process_frames(2)
	assert_false(view.is_showing())
	GameState.menu_open = false
	view.busy = true
	await wait_process_frames(2)
	assert_false(view.is_showing())
	view.busy = false
	await wait_process_frames(2)
	assert_true(view.is_showing())


func test_the_last_piece_also_announces_the_golden_file() -> void:
	var view := _view()
	_found(12)
	GameState.trinket_found.emit("star")
	await wait_process_frames(2)
	assert_eq(view.texts(), ["Stern", "12 von 12"])
	assert_eq(view.waiting(), 1)
	view.skip()
	await wait_process_frames(2)
	assert_eq(view.texts(), ["Goldene Nagelfeile", "Ein Strich fällt jeden Baum"])
	view.clear()
	assert_false(view.is_showing())
	assert_eq(view.waiting(), 0)


# --- Die goldene Nagelfeile ---

func test_every_tool_has_a_look_and_a_sound() -> void:
	var tools: Array[Dictionary] = Balance.TOOLS.duplicate()
	tools.append(Balance.GOLD_FILE)
	for tool in tools:
		assert_true(TOOL_VIEW.MODELS.has(tool["style"]), tool["style"])
		assert_true(Sfx.has(StringName("hit_" + tool["style"])), tool["style"])
	for sound: StringName in [&"jingle", &"trinket"]:
		assert_true(Sfx.has(sound), sound)


func test_the_golden_file_appears_in_the_hand() -> void:
	GameState.tool_level = 3
	var view: Node3D = add_child_autofree(TOOL_VIEW.new())
	_found(12)
	await wait_process_frames(2)
	assert_gt(view.get_child_count(), 0)
	for part: MeshInstance3D in view.get_children():
		assert_eq(part.mesh.surface_get_material(0), LowPoly.gold_material())
