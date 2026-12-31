extends Node
## Rendert die Entwurfsbilder für P5-04 im echten Spiel.
## Aufruf: siehe docs/entwuerfe/story/quelle/LIESMICH.md
##
## Je Aufruf entsteht nur eine Welt ("wald", "mitte", "leer", "tag" oder "neu"), weil häufiges Neuaufbauen manche
## Grafiktreiber zum Absturz bringt.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const WIDE := Vector2i(1440, 810)
## Je Welt eigene Dateien, damit zwei Aufrufe nebeneinander laufen können.
const SAVE := "user://bilder_p504_%s.json"
const SETTINGS := "user://bilder_p504_%s_settings.json"
const HOUR_FIVE := 4
## In dieser Gegend steht der letzte Baum.
const LAST_NEAR := Vector2(34.0, 52.0)

var _out := ""
var _main: Node3D
var _camera: Camera3D
var _last := -1


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var world: String = args[1]
	GameState.save_path = SAVE % world
	Settings.save_path = SETTINGS % world
	DevTools.test_save_path = SAVE % world
	# Nur der letzte Baum fällt am Abend.
	Atmosphere.current = &"klar" if world != "leer" else &"abend"
	AudioServer.set_bus_mute(0, true)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = WIDE
	_set_up(world)
	GameMenu.skip_main_menu = true
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _wait(0.6)
	var player := _player()
	player.set_physics_process(false)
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


func _set_up(world: String) -> void:
	if world == "wald":
		GameState.new_game()
		GameState.world_seed = DevTools.PRESET_SEED
		return
	DevTools.toggle(true)
	DevTools.load_preset(HOUR_FIVE)
	DevTools.reset()
	var plan := ForestPlan.trees(DevTools.PRESET_SEED)
	match world:
		"mitte":
			GameState.felled.assign(ForestPlan.nearest(plan, Vector2.ZERO, 620))
		"leer", "tag":
			_last = _pick_last(plan)
			GameState.felled.clear()
			for i in plan.size():
				if i != _last:
					GameState.felled.append(i)
		"neu":
			GameState.felled.clear()
			for i in plan.size():
				if _is_built(plan[i]["spot"]):
					GameState.felled.append(i)


func _pick_last(plan: Array) -> int:
	var best := -1
	for i in plan.size():
		if plan[i]["kind"] != "fir" or plan[i]["golden"]:
			continue
		if best < 0 or plan[i]["spot"].distance_to(LAST_NEAR) < plan[best]["spot"].distance_to(LAST_NEAR):
			best = i
	return best


func _is_built(spot: Vector2) -> bool:
	if spot.length() < 24.0:
		return true
	for i in GameState.buildings.size():
		var at := GameState.building_position(i)
		if spot.distance_to(Vector2(at.x, at.z)) < 15.0:
			return true
	for type: String in DevTools.ROPEWAY_PATHS:
		var path: Array = DevTools.ROPEWAY_PATHS[type]
		for i in path.size() - 1:
			if Geometry2D.get_closest_point_to_segment(spot, path[i], path[i + 1]).distance_to(spot) < 6.0:
				return true
	return false


func _world_wald() -> void:
	_eyes(Vector3(-4.0, 0.1, 8.0), Vector3(-26.0, 3.4, 26.0))
	await _save("start_sicht")


func _world_mitte() -> void:
	_eyes(Vector3(6.0, 0.1, 9.0), Vector3(19.0, 2.4, -12.0))
	await _save("mitte_sicht")
	_look(Vector3(16.0, 22.0, 26.0), Vector3(-4.0, 0.0, -16.0), 60.0)
	await _save("fabrik")


func _world_leer() -> void:
	var tree: Node3D = null
	for node: Node3D in get_tree().get_nodes_in_group("tree"):
		if node.index == _last:
			tree = node
	var at := tree.global_position
	print("Letzter Baum bei ", at)
	_look(at + Vector3(-7.0, 1.7, 15.0), at + Vector3(-4.2, 3.6, 0.0), 58.0)
	await _save("letzter")
	GameState.tool_level = 0
	GameState.changed.emit()
	_eyes(at + Vector3(-0.5, 0.1, 5.4), at + Vector3(0.6, 3.0, 0.0))
	await _save("letzter_feile")
	tree.visible = false
	var young := MeshInstance3D.new()
	young.mesh = LowPoly.tree("fir", 1)
	young.scale = Vector3.ONE * 0.14
	young.position = Vector3(3.2, 0.0, 9.0)
	_main.add_child(young)
	_look(young.position + Vector3(0.9, 0.9, 3.0), young.position + Vector3(-0.5, 0.75, -2.0), 58.0)
	await _save("gepflanzt")


## Der Tag danach: leere Fläche und Baumschule.
func _world_tag() -> void:
	for node: Node3D in get_tree().get_nodes_in_group("tree"):
		node.visible = false
	_look(Vector3(16.0, 34.0, 62.0), Vector3(-4.0, 0.0, -24.0), 58.0)
	await _save("danach_leer")
	for row in 9:
		for i in 26:
			var small := MeshInstance3D.new()
			small.mesh = LowPoly.tree("fir", (row + i) % LowPoly.variants("fir"))
			small.scale = Vector3.ONE * (0.2 + 0.055 * row)
			small.position = Vector3(-52.0 + i * 4.0, 0.0, 34.0 - row * 3.4)
			if small.position.length() > 20.0 and not _is_built(Vector2(small.position.x, small.position.z)):
				_main.add_child(small)
	await _save("danach_reihen")


func _world_neu() -> void:
	_look(Vector3(16.0, 34.0, 62.0), Vector3(-4.0, 0.0, -24.0), 58.0)
	await _save("danach_neu")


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
	# Von oben verschluckt der Nebel sonst den halben Wald.
	var environment: Environment = (_main.get_node("WorldEnvironment") as WorldEnvironment).environment
	environment.fog_density = Atmosphere.preset()["fog_density"] * (0.3 if from.y > 10.0 else 1.0)
	_camera.fov = fov
	_camera.look_at_from_position(from, to)
	_camera.make_current()


func _save(shot: String) -> void:
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out.path_join(shot + ".jpg"), 0.84)
	print("Bild ", shot)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout
