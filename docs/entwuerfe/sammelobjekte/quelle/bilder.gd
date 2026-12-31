extends Node
## Rendert die Entwurfsbilder für P3-13 im echten Spiel.
## Aufruf: siehe docs/entwuerfe/sammelobjekte/quelle/LIESMICH.md
##
## Je Aufruf entsteht nur eine Welt ("teile", "wald", "hof" oder "nacht"), weil häufiges Neuaufbauen manche Grafiktreiber
## zum Absturz bringt.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const Pieces := preload("res://_mess/stuecke.gd")
const WIDE := Vector2i(1440, 810)
const SAVE := "user://bilder_p313_%s.json"
const SETTINGS := "user://bilder_p313_%s_settings.json"
const HOUR_TWO := 1
const TREE_SPOT := Vector3(6.6, 0.0, 4.6)

var _out := ""
var _main: Node3D
var _camera: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var world: String = args[1]
	AudioServer.set_bus_mute(0, true)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = WIDE
	if world == "teile":
		await _world_teile()
		get_tree().quit()
		return
	GameState.save_path = SAVE % world
	Settings.save_path = SETTINGS % world
	DevTools.test_save_path = SAVE % world
	Atmosphere.current = {"wald": &"klar", "hof": &"klar", "nacht": &"daemmerung"}[world]
	if world == "wald":
		GameState.new_game()
		GameState.world_seed = DevTools.PRESET_SEED
	else:
		DevTools.toggle(true)
		DevTools.load_preset(HOUR_TWO)
		DevTools.reset()
	GameMenu.skip_main_menu = true
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _wait(0.6)
	_player().set_physics_process(false)
	_camera = Camera3D.new()
	add_child(_camera)
	# So blendet sich die Anzeige aus.
	GameState.in_main_menu = true
	GameState.changed.emit()
	await call("_world_" + world)
	for file: String in [SAVE % world, SETTINGS % world]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	get_tree().quit()


## Jedes Stück einzeln vor durchsichtigem Grund.
func _world_teile() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(320, 320)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.85, 0.88, 1.0)
	environment.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = environment
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -32, 0)
	sun.light_energy = 1.1
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 24.0
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0.45, 0.35, 1.75), Vector3(0, 0.01, 0))
	for piece in Pieces.NAMES:
		var node := Pieces.build(piece)
		view.add_child(node)
		await _wait(0.15)
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png(_out.path_join("teile/%s.png" % piece))
		node.queue_free()
		await get_tree().process_frame


# --- Wald: was man sammelt und wie man es findet ---

func _world_wald() -> void:
	# Alle zwölf nebeneinander im Schnee, vor dem Waldrand.
	var row := Node3D.new()
	_main.add_child(row)
	for i in Pieces.NAMES.size():
		var node := Pieces.build(Pieces.NAMES[i])
		node.position = Vector3(-3.74 + i * 0.68, 0.3, 0.12 * (i % 2))
		node.rotation = Vector3(0, 0.3 - i * 0.055, 0)
		row.add_child(node)
	row.position = Vector3(0, 0, 3.0)
	_look(Vector3(0.0, 1.35, 8.7), Vector3(0, 0.95, 0), 46.0)
	_main.get_node("Zentrale").visible = false
	_main.get_node("Verkaufszone").visible = false
	await _save("alle")
	_main.get_node("Zentrale").visible = true
	_main.get_node("Verkaufszone").visible = true
	row.queue_free()

	var tree := _pick_tree()
	var at := tree.global_position
	var from := at + (Vector3(0, 0, 0) - at).normalized() * 5.6
	from.y = 0.1
	var piece := _hang(tree, "kugel", from)
	_eyes(from, at + Vector3.UP * 3.0)
	await _save("schmuck")

	# Von weiter weg, mit Funkeln.
	var far := at + (Vector3(0, 0, 0) - at).normalized() * 10.5
	far.y = 0.1
	var sparks := _sparkle(piece.global_position, far + Vector3.UP * 1.6, 3.2)
	_player().camera.fov = 42.0
	_eyes(far, at + Vector3.UP * 2.2)
	await _save("glitzern")
	_player().camera.fov = 75.0
	sparks.queue_free()

	# Gefällt: der Stumpf, drei Stämme und das Stück im Schnee.
	piece.queue_free()
	tree.visible = false
	_main.get_node("Wald").add_child(LowPoly.make_stump(at, tree.size, tree.kind))
	var side := (at - from).normalized().cross(Vector3.UP)
	var logs: Array[Node3D] = []
	for i in 3:
		var log_body: Node3D = preload("res://scenes/log.tscn").instantiate()
		log_body.freeze = true
		_main.add_child(log_body)
		logs.append(log_body)
		log_body.global_position = at + (at - from).normalized() * (1.0 + i * 1.1) + side * (0.9 + 0.25 * i) + Vector3.UP * 0.22
		log_body.rotation.y = 0.6 + i * 0.4
	var fallen := Pieces.build("nussknacker")
	_main.add_child(fallen)
	fallen.global_position = at + (from - at).normalized() * 1.6 - side * 0.9 + Vector3.UP * 0.33
	fallen.look_at(from + Vector3.UP * 0.33, Vector3.UP, true)
	fallen.rotate_object_local(Vector3.BACK, 0.35)
	var near := at + (from - at).normalized() * 5.2
	near.y = 0.1
	_eyes(near, at + Vector3.UP * 0.5)
	await _save("gefaellt")
	fallen.queue_free()
	for log_body in logs:
		log_body.queue_free()

	# Wunschzettel im Schnee.
	var letter := Pieces.build("brief")
	_main.add_child(letter)
	letter.global_position = at + (from - at).normalized() * 2.4 + side * 0.4 + Vector3.UP * 0.2
	letter.look_at(near + Vector3.UP * 0.9, Vector3.UP, true)
	letter.rotate_object_local(Vector3.BACK, 0.22)
	tree.visible = true
	_eyes(near + (from - at).normalized() * 0.4, at + Vector3.UP * 1.0)
	await _save("zettel")
	letter.queue_free()

	# Tiere zum Fotografieren.
	var deer := Pieces.build("reh")
	_main.add_child(deer)
	deer.global_position = at + (from - at).normalized() * 1.0 + side * 2.4
	deer.rotation.y = atan2(-side.x, -side.z) + 0.35
	var fox := Pieces.build("fuchs")
	_main.add_child(fox)
	fox.global_position = at + (from - at).normalized() * 2.6 - side * 1.6
	fox.rotation.y = atan2(side.x, side.z) - 0.4
	_player().tool_view.visible = false
	_look(from + Vector3.UP * 1.5, at + Vector3.UP * 1.1, 52.0)
	await _save("tiere")


## Hängt ein Stück an den Rand der zweiten Etage dieser Tanne, auf der Seite, von der man kommt.
func _hang(tree: Node3D, piece: String, seen_from: Vector3) -> Node3D:
	var shape: Dictionary = LowPoly.FIR_VARIANTS[posmod(tree.variant, LowPoly.FIR_VARIANTS.size())]
	var level: float = 1.0 / shape["tiers"]
	var height: float = shape["trunk"] + (shape["height"] - shape["trunk"]) * level
	var reach: float = shape["radius"] * (1.0 - level * 0.72)
	var way := seen_from - tree.global_position
	way.y = 0.0
	way = way.normalized().rotated(Vector3.UP, 0.25)
	var node := Pieces.build(piece)
	_main.add_child(node)
	node.global_position = tree.global_position + (way * reach + Vector3.UP * height) * tree.size + Vector3.DOWN * 0.12
	node.look_at(node.global_position + way, Vector3.UP, true)
	return node


func _sparkle(at: Vector3, seen_from: Vector3, size: float) -> Node3D:
	var root := Node3D.new()
	_main.add_child(root)
	root.look_at_from_position(at, seen_from, Vector3.UP, true)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ffe680")
	material.disable_fog = true
	for spot: Array in [[Vector3(0.32, 0.3, 0.4), 1.0], [Vector3(-0.42, 0.05, 0.4), 0.6], [Vector3(0.12, -0.45, 0.4), 0.45], [Vector3(-0.2, 0.55, 0.4), 0.4]]:
		var spark := Pieces.build("funkeln")
		spark.material_override = material
		spark.position = spot[0]
		spark.scale = Vector3.ONE * spot[1] * size * 0.62
		root.add_child(spark)
	return root


# --- Zentrale: wo das Set zu sehen ist ---

func _world_hof() -> void:
	var corner := Vector3(6.2, 1.8, 11.4)
	var focus := Vector3(4.7, 1.95, 3.2)
	var shown := _show_tree(7, false)
	_look(corner, focus, 58.0)
	await _save("baum")
	shown.queue_free()
	var case_node := _show_case(7)
	_look(Vector3(5.4, 1.75, 11.0), Vector3(5.0, 1.55, 3.0), 50.0)
	await _save("kasten")
	case_node.queue_free()
	_look(corner, focus, 58.0)
	await _save("hof_leer")
	# Hinweis auf einer Tafel.
	var board := _hint_board()
	_look(Vector3(5.6, 1.7, 8.2), Vector3(5.6, 1.5, 3.4), 46.0)
	await _save("tafel")
	board.queue_free()

	# Die goldene Nagelfeile vor einer Eiche.
	var oak: Node3D = null
	for node: Node3D in get_tree().get_nodes_in_group("tree"):
		if node.kind == "oak" and (oak == null or node.global_position.length() < oak.global_position.length()):
			oak = node
	GameState.tool_level = 0
	GameState.changed.emit()
	await _wait(0.1)
	for part: MeshInstance3D in _player().tool_view.get_children():
		if not part.is_queued_for_deletion():
			part.material_override = LowPoly.gold_material()
	var at := oak.global_position
	var from := at + (Vector3.ZERO - at).normalized() * 3.6
	from.y = 0.1
	_eyes(from, at + Vector3.UP * 2.3)
	await _save("feile")


func _world_nacht() -> void:
	var shown := _show_tree(12, true)
	_look(Vector3(6.2, 1.8, 11.8), Vector3(4.7, 2.2, 3.2), 58.0)
	await _save("lichter")
	shown.queue_free()


## Eine kleine Tanne neben der Zentrale mit so vielen Stücken daran.
func _show_tree(count: int, lights: bool) -> Node3D:
	var root := Node3D.new()
	root.position = TREE_SPOT
	_main.add_child(root)
	var tree := MeshInstance3D.new()
	tree.mesh = LowPoly.tree("fir", 2)
	tree.scale = Vector3(0.95, 0.9, 0.95)
	root.add_child(tree)
	var shape: Dictionary = LowPoly.FIR_VARIANTS[2]
	# Die Spitze kommt als letztes Stück nach oben, die übrigen elf verteilen sich auf drei Etagen.
	var spots: Array[Vector3] = []
	for level: Array in [[0.0, 5, 0.15], [1.0, 4, -0.3], [2.0, 2, 0.2]]:
		var t: float = level[0] / shape["tiers"]
		var height: float = (shape["trunk"] + (shape["height"] - shape["trunk"]) * t) * 0.9
		var reach: float = shape["radius"] * (1.0 - t * 0.72) * 0.95
		for i: int in level[1]:
			var turn: float = lerpf(-1.0, 1.0, float(i) / (level[1] - 1)) + level[2] * 0.6 + 0.08
			spots.append(Vector3(sin(turn) * reach, height - 0.12, cos(turn) * reach))
	for i in mini(count, spots.size()):
		var node := Pieces.build(Pieces.NAMES[i])
		node.position = spots[i]
		node.scale = Vector3.ONE * 0.95
		node.rotation.y = atan2(spots[i].x, spots[i].z)
		root.add_child(node)
	if count >= Pieces.NAMES.size():
		var top := Pieces.build("spitze")
		top.position = Vector3(0, shape["height"] * 0.9 + 0.25, 0)
		root.add_child(top)
	if lights:
		_add_lights(root, shape)
	return root


func _add_lights(root: Node3D, shape: Dictionary) -> void:
	var colors: Array[Color] = [Color("ffd98a"), Color("ff6b5e"), Color("8fe0a0"), Color("8fc4ff")]
	for i in 54:
		var t := i / 54.0
		var turn := t * TAU * 5.0
		var height: float = lerpf(shape["trunk"] + 0.15, shape["height"] - 0.5, t) * 0.9
		var reach: float = lerpf(shape["radius"] * 1.02, 0.18, pow(t, 0.85))
		var bulb := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.055
		ball.height = 0.11
		ball.radial_segments = 6
		ball.rings = 3
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = colors[i % colors.size()].lightened(0.25)
		ball.material = glow
		bulb.mesh = ball
		bulb.position = Vector3(cos(turn) * reach, height, sin(turn) * reach)
		root.add_child(bulb)
	for spot: Array in [[Vector3(0.4, 1.6, 2.2), 2.6, 7.0], [Vector3(0, 5.0, 0.6), 1.6, 5.0]]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffc36b")
		lamp.light_energy = spot[1] * 0.45
		lamp.omni_range = spot[2]
		lamp.position = spot[0]
		root.add_child(lamp)


## Ein Schaukasten mit zwölf Fächern.
func _show_case(count: int) -> Node3D:
	var wood := Color("7a4f2c")
	var root := Node3D.new()
	root.position = Vector3(5.6, 0, 3.6)
	_main.add_child(root)
	var blocks := Blocks.new()
	for x: float in [-1.75, 1.75]:
		blocks.box(Vector3(0.14, 3.0, 0.14), Vector3(x, 1.5, -0.1), wood)
	blocks.box(Vector3(3.5, 2.35, 0.06), Vector3(0, 1.75, -0.3), wood.darkened(0.45))
	for i in 4:
		blocks.box(Vector3(3.6, 0.08, 0.62), Vector3(0, 0.6 + i * 0.76, 0), wood)
	for i in 5:
		blocks.box(Vector3(0.07, 2.35, 0.6), Vector3(-1.76 + i * 0.88, 1.74, 0), wood.darkened(0.12))
	blocks.box(Vector3(4.0, 0.1, 1.0), Vector3(0, 3.02, 0.02), wood.darkened(0.2))
	blocks.box(Vector3(4.05, 0.14, 1.05), Vector3(0, 3.13, 0.02), LowPoly.SNOW)
	blocks.add_to(root)
	for i in Pieces.NAMES.size():
		var node := Pieces.build(Pieces.NAMES[i])
		node.position = Vector3(-1.32 + (i % 4) * 0.88, 0.99 + (2 - i / 4) * 0.76, 0.0)
		node.scale = Vector3.ONE * 0.86
		if i >= count:
			var dark := StandardMaterial3D.new()
			dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			dark.albedo_color = Color("241a14")
			node.material_override = dark
		root.add_child(node)
	return root


func _hint_board() -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(5.6, 0, 3.6)
	_main.add_child(root)
	var blocks := Blocks.new()
	for x: float in [-1.0, 1.0]:
		blocks.box(Vector3(0.12, 2.5, 0.12), Vector3(x, 1.25, -0.05), OrderBoard.WOOD)
	blocks.box(Vector3(2.4, 1.6, 0.08), Vector3(0, 1.75, 0.02), OrderBoard.WOOD.darkened(0.2))
	blocks.box(Vector3(2.15, 1.38, 0.02), Vector3(0, 1.75, 0.07), OrderBoard.PAPER)
	blocks.add_to(root)
	for line: Array in [["Gesucht", 2.2, 44], ["Nussknacker", 1.88, 82], ["hängt bei den Birken", 1.52, 54], ["ganz im Westen", 1.26, 54]]:
		var label := Label3D.new()
		label.text = line[0]
		label.position = Vector3(0, line[1], 0.09)
		label.font_size = line[2]
		label.outline_size = 0
		label.pixel_size = 0.0038
		label.modulate = OrderBoard.INK
		root.add_child(label)
	return root


# --- Helfer ---

## Eine Tanne ohne Gold am Rand der Lichtung, vor der kein anderer Baum steht. Die Sonne soll im Rücken sein.
func _pick_tree() -> Node3D:
	var trees := get_tree().get_nodes_in_group("tree")
	var best: Node3D = null
	var best_room := 0.0
	for node: Node3D in trees:
		var at := Vector2(node.global_position.x, node.global_position.z)
		if node.kind != "fir" or node.golden or at.length() > 24.0 or at.y > 0.0 or absf(at.x) < 8.0:
			continue
		var room := 99.0
		for other: Node3D in trees:
			var spot := Vector2(other.global_position.x, other.global_position.z)
			if other != node:
				room = minf(room, Geometry2D.get_closest_point_to_segment(spot, Vector2.ZERO, at).distance_to(spot))
		if room > best_room:
			best = node
			best_room = room
	return best


func _player() -> Player:
	return get_tree().get_first_node_in_group("player")


## Aus den Augen des Spielers, mit dem Werkzeug in der Hand.
func _eyes(at: Vector3, to: Vector3) -> void:
	var player := _player()
	player.global_position = at
	var eye := at + Vector3.UP * 1.65
	var flat := Vector2(to.x - eye.x, to.z - eye.z)
	player.rotation.y = atan2(-flat.x, -flat.y)
	player.camera.rotation.x = atan2(to.y - eye.y, flat.length())
	player.tool_view.visible = true
	player.camera.make_current()


func _look(from: Vector3, to: Vector3, fov: float) -> void:
	_player().global_position = Vector3(from.x, 0.1, from.z)
	_player().tool_view.visible = false
	_camera.fov = fov
	_camera.look_at_from_position(from, to)
	_camera.make_current()


func _save(shot: String) -> void:
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out.path_join(shot + ".jpg"), 0.86)
	print("Bild ", shot)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout
