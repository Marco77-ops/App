extends Node
## Rendert die Entwurfsbilder für P5-03 mit den echten Gebäuden des Spiels.
## Aufruf: siehe docs/entwuerfe/foerderstrecken/quelle/LIESMICH.md

const MAIN_SCENE := preload("res://scenes/main.tscn")
const SIZE := Vector2i(1440, 810)
const YELLOW := Color(0.93, 0.74, 0.31)
const STEEL := Color(0.55, 0.58, 0.62)
const RUBBER := Color(0.13, 0.14, 0.16)
const TIMBER := Color(0.45, 0.31, 0.19)
const SNOW := Color(0.96, 0.97, 0.99)
const PLANK := Color(0.86, 0.72, 0.5)
const GHOST := Color(0.15, 0.8, 0.35, 0.6)

const PILE := Vector3(-46.0, 0.0, -14.0)
const MILL := Vector3(-22.0, 0.0, -20.0)
const CARP := Vector3(4.0, 0.0, -24.0)
const WORKS := Vector3(31.0, 0.0, -20.0)
const DECK := 4.3

var out := ""
var only: Array[String] = []
var _main: Node3D
var _camera: Camera3D
var _extra: Node3D
var _truck: Truck


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	only.assign(args.slice(1))
	GameState.save_path = "user://bilder_p503.json"
	Settings.save_path = "user://bilder_p503_settings.json"
	AudioServer.set_bus_mute(0, true)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = SIZE
	GameState.new_game()
	GameState.world_seed = 20261216
	GameMenu.skip_main_menu = true
	# Klarer Wintertag statt Abendsonne: So sieht man auf den kleinen Bildern mehr.
	Atmosphere.current = &"klar"
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _wait(0.5)
	(_main.get_node("WorldEnvironment") as WorldEnvironment).environment.fog_density = 0.0015
	var player: Node3D = get_tree().get_first_node_in_group("player")
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector3(0.0, 0.0, 60.0)
	_clear(Rect2(-64.0, -40.0, 124.0, 100.0))
	GameState.money = 1_000_000
	for entry: Array in [["storage", PILE, 0.0], ["sawmill", MILL, 0.0], ["carpentry", CARP, 0.0], ["house_works", WORKS, 0.0]]:
		GameState.place_building(entry[0], entry[1], entry[2])
	_fill()
	# So blendet sich die Anzeige aus.
	GameState.in_main_menu = true
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_camera.make_current()
	for shot: Array in [
		["was_a", _was.bind(1)], ["was_b", _was.bind(3)], ["was_c", _was.bind(4)],
		["bau_klick_1", _bau.bind(1)], ["bau_klick_2", _bau.bind(2)], ["bau_klick_3", _bau.bind(3)],
		["bau_stueck", _stueck], ["bau_auto", _auto],
		["lkw_a", _lkw.bind(0)], ["lkw_b", _lkw.bind(1)], ["lkw_c", _lkw.bind(2)],
		["aussehen_a", _look.bind("a")], ["aussehen_b", _look.bind("b")], ["aussehen_c", _look.bind("c")],
	]:
		if not only.is_empty() and not only.has(shot[0]):
			continue
		if _extra != null:
			_extra.queue_free()
		_extra = Node3D.new()
		add_child(_extra)
		_fill()
		(shot[1] as Callable).call()
		await _wait(0.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join(shot[0] + ".jpg"), 0.86)
		print("Bild ", shot[0])
	for file: String in [GameState.save_path, Settings.save_path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _clear(area: Rect2) -> void:
	for group: String in ["tree", "stump", "rock"]:
		for thing: Node3D in get_tree().get_nodes_in_group(group):
			if area.has_point(Vector2(thing.global_position.x, thing.global_position.z)):
				thing.visible = false


func _fill() -> void:
	var b := GameState.buildings
	b[0]["input"] = 95
	b[0]["input_kinds"] = {"birch": 20, "oak": 15}
	b[1]["input"] = 40
	b[1]["output"] = 120
	b[2]["input"] = 40
	b[2]["output"] = 6
	b[2]["output_kinds"] = {"oak": 2, "birch": 2}
	b[3]["used"] = 40
	b[3]["input"] = 50
	b[3]["furniture"] = 4
	b[3]["furniture_kinds"] = {"oak": 2}
	GameState.changed.emit()


func _view(from: Vector3, to: Vector3, fov := 50.0) -> void:
	_camera.fov = fov
	_camera.look_at_from_position(from, to)


func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _bar(from: Vector3, to: Vector3, wide: float, high: float, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(wide, high, from.distance_to(to))
	mesh.material = _mat(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	_extra.add_child(node)
	var up := Vector3.RIGHT if absf((to - from).normalized().y) > 0.99 else Vector3.UP
	node.look_at_from_position((from + to) / 2.0, to, up)


func _round(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	_extra.add_child(node)
	var along := (to - from).normalized()
	node.look_at_from_position((from + to) / 2.0, to, Vector3.RIGHT if absf(along.y) > 0.99 else Vector3.UP)
	node.rotate_object_local(Vector3.RIGHT, PI / 2.0)


## Ein Stück Ware auf dem Band. "at" ist die Oberkante des Bands.
func _good(good: String, kind: String, at: Vector3, along: Vector3) -> void:
	var side := along.cross(Vector3.UP).normalized()
	match good:
		"logs":
			_round(at - along * 1.2 + Vector3.UP * 0.2, at + along * 1.2 + Vector3.UP * 0.2, 0.2, LowPoly.bark_material(kind))
		"boards":
			for i in 3:
				_bar(at - along * 1.0 + Vector3.UP * (0.08 + i * 0.13), at + along * 1.0 + Vector3.UP * (0.08 + i * 0.13), 0.8, 0.11,
						PLANK if i % 2 == 0 else PLANK.darkened(0.14))
		"furniture":
			var place := FurnitureModel.add_place(_extra, at, atan2(side.x, side.z))
			var one: Array[MultiMeshInstance3D] = [place]
			FurnitureModel.show_at(one, [kind] as Array[String], 0.85)


func _goods_on(points: Array[Vector3], good: String, every: float, kinds: Array) -> void:
	var length := 0.0
	for i in points.size() - 1:
		length += points[i].distance_to(points[i + 1])
	var at := 1.6
	var number := 0
	while at < length - 1.2:
		var left := at
		for i in points.size() - 1:
			var part := points[i].distance_to(points[i + 1])
			if left <= part:
				var along := (points[i + 1] - points[i]).normalized()
				var what := good
				if good == "mix":
					what = "furniture" if number % 2 == 0 else "boards"
				_good(what, kinds[number % kinds.size()], points[i] + along * left, along)
				break
			left -= part
		at += every
		number += 1


## A: Hochband auf gelben Stützen. Steigt am Anfang hoch und kommt am Ende wieder herunter.
func _high(from: Vector3, to: Vector3, good: String, ghost := false, kinds := ["fir", "birch", "fir", "oak"]) -> void:
	var flat := (to - from).normalized()
	var a := Vector3(from.x, 1.0, from.z)
	var d := Vector3(to.x, 1.3, to.z)
	var b := from + flat * 5.0 + Vector3.UP * DECK
	var c := to - flat * 5.0 + Vector3.UP * DECK
	var points: Array[Vector3] = [a, b, c, d]
	var side := flat.cross(Vector3.UP)
	var color := func(plain: Color) -> Color: return GHOST if ghost else plain
	for i in 3:
		_bar(points[i], points[i + 1], 1.15, 0.22, color.call(STEEL))
		if not ghost:
			_bar(points[i] + Vector3.UP * 0.13, points[i + 1] + Vector3.UP * 0.13, 0.95, 0.06, RUBBER)
			for s: float in [-1.0, 1.0]:
				_bar(points[i] + side * s * 0.6 + Vector3.UP * 0.16, points[i + 1] + side * s * 0.6 + Vector3.UP * 0.16, 0.08, 0.3, YELLOW)
	var count := maxi(2, roundi(b.distance_to(c) / 7.0) + 1)
	for i in count:
		var top := b.lerp(c, float(i) / (count - 1)) - Vector3.UP * 0.1
		for s: float in [-1.0, 1.0]:
			var foot := Vector3(top.x, 0.0, top.z) + side * s * 1.3
			_bar(foot, top + side * s * 0.45, 0.2, 0.2, color.call(YELLOW))
			if not ghost:
				_bar(foot + flat * 0.35 + Vector3.UP * 0.1, foot - flat * 0.35 + Vector3.UP * 0.1, 0.4, 0.2, RUBBER)
		_bar(top + side * 0.95 - Vector3.UP * 2.2, top - side * 0.95 - Vector3.UP * 2.2, 0.14, 0.14, color.call(YELLOW))
	if not ghost:
		var raised: Array[Vector3] = []
		for point in points:
			raised.append(point + Vector3.UP * 0.16)
		_goods_on(raised, good, 3.4, kinds)


## B: Rollenbahn am Boden mit einer Treppe zum Drübersteigen.
func _low(from: Vector3, to: Vector3, good: String, kinds := ["fir", "birch", "fir", "oak"]) -> void:
	var flat := (to - from).normalized()
	var side := flat.cross(Vector3.UP)
	var up := Vector3.UP * 0.75
	for s: float in [-1.0, 1.0]:
		_bar(from + up + side * s * 0.6, to + up + side * s * 0.6, 0.12, 0.26, STEEL)
	var length := from.distance_to(to)
	for i in int(length / 0.5):
		var at := from + flat * (i * 0.5 + 0.25) + up + Vector3.UP * 0.05
		_round(at - side * 0.55, at + side * 0.55, 0.07, _mat(RUBBER))
	for i in int(length / 3.0) + 1:
		for s: float in [-1.0, 1.0]:
			var leg := from + flat * minf(i * 3.0, length) + side * s * 0.6
			_bar(leg, leg + up, 0.14, 0.14, RUBBER)
	var points: Array[Vector3] = [from + up + Vector3.UP * 0.12, to + up + Vector3.UP * 0.12]
	_goods_on(points, good, 3.0, kinds)
	var mid := from.lerp(to, 0.55)
	for s: float in [-1.0, 1.0]:
		for step in 5:
			var at := mid + side * s * (2.6 - step * 0.35) + Vector3.UP * (0.15 + step * 0.3)
			_bar(at - flat * 0.7, at + flat * 0.7, 0.4, 0.1, TIMBER)
		_bar(mid + side * s * 2.75 - flat * 0.7, mid + side * s * 1.1 + Vector3.UP * 1.45 - flat * 0.7, 0.1, 0.16, TIMBER)
		_bar(mid + side * s * 2.75 + flat * 0.7, mid + side * s * 1.1 + Vector3.UP * 1.45 + flat * 0.7, 0.1, 0.16, TIMBER)
	_bar(mid - side * 1.3 + Vector3.UP * 1.5, mid + side * 1.3 + Vector3.UP * 1.5, 1.5, 0.1, TIMBER)


## C: Seilbahn, die Ware hängt an Haken.
func _rope(from: Vector3, to: Vector3, good: String, kinds := ["fir", "birch", "fir", "oak"]) -> void:
	var flat := (to - from).normalized()
	var side := flat.cross(Vector3.UP)
	var length := from.distance_to(to)
	var spans := maxi(1, roundi(length / 13.0))
	var tops: Array[Vector3] = []
	for i in spans + 1:
		var foot := from + flat * (length * i / spans)
		var top := foot + Vector3.UP * 7.0
		tops.append(top)
		for s: float in [-1.0, 1.0]:
			_bar(foot + side * s * 1.7, top + side * s * 0.12, 0.28, 0.28, TIMBER)
		_bar(foot + side * 1.15 + Vector3.UP * 2.4, foot - side * 1.15 + Vector3.UP * 2.4, 0.18, 0.18, TIMBER)
		_bar(top - side * 1.0, top + side * 1.0, 0.3, 0.26, TIMBER)
		_bar(top - side * 1.05 + Vector3.UP * 0.17, top + side * 1.05 + Vector3.UP * 0.17, 0.42, 0.1, SNOW)
	for i in spans:
		var parts := 10
		var last := tops[i]
		for p in range(1, parts + 1):
			var t := float(p) / parts
			var next := tops[i].lerp(tops[i + 1], t) - Vector3.UP * (1.0 - pow(2.0 * t - 1.0, 2.0)) * 0.6
			for s: float in [-0.8, 0.8]:
				_bar(last + side * s, next + side * s, 0.06, 0.06, RUBBER)
			last = next
	var number := 0
	var at := 3.0
	while at < length - 2.0:
		var t := fposmod(at / length * spans, 1.0)
		var hook := from + flat * at + side * 0.8 + Vector3.UP * (7.0 - (1.0 - pow(2.0 * t - 1.0, 2.0)) * 0.6)
		_bar(hook, hook - Vector3.UP * 1.0, 0.08, 0.08, STEEL)
		_bar(hook - Vector3.UP * 1.0 - flat * 0.7, hook - Vector3.UP * 1.0 + flat * 0.7, 0.1, 0.1, YELLOW)
		for s: float in [-0.65, 0.65]:
			_bar(hook - Vector3.UP * 1.0 + flat * s, hook - Vector3.UP * 1.95 + flat * s, 0.04, 0.04, RUBBER)
		var what := good
		if good == "mix":
			what = "furniture" if number % 2 == 0 else "boards"
		if what == "logs":
			for off: Vector2 in [Vector2(-0.22, 0.0), Vector2(0.22, 0.0), Vector2(0.0, 0.36)]:
				_good("logs", kinds[number % kinds.size()], hook - Vector3.UP * (2.3 - off.y) + side * off.x, flat)
		else:
			_good(what, kinds[number % kinds.size()], hook - Vector3.UP * (2.35 if what == "boards" else 2.7), flat)
		at += 5.2
		number += 1


func _ports(step: int) -> Array:
	match step:
		0:
			return [PILE + Vector3(4.6, 0.0, 0.0), MILL + Vector3(-5.0, 0.0, 0.0), "logs"]
		1:
			return [MILL + Vector3(5.0, 0.0, 0.0), CARP + Vector3(-5.6, 0.0, 1.0), "boards"]
		2:
			return [CARP + Vector3(6.4, 0.0, 0.6), WORKS + Vector3(-7.4, 0.0, 2.6), "mix"]
	return [CARP + Vector3(3.0, 0.0, 5.0), Vector3(5.4, 0.0, -2.0), "mix"]


func _air() -> void:
	_view(Vector3(-5.0, 26.0, 29.0), Vector3(-5.0, 0.0, -11.5), 58.0)


func _was(count: int) -> void:
	_air()
	for i in count:
		var p := _ports(i)
		_high(p[0], p[1], p[2])


func _outline(at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at + Vector3.UP * size.y / 2.0
	_extra.add_child(node)


func _bau(step: int) -> void:
	var p := _ports(0)
	if step == 1:
		_view(PILE + Vector3(5.0, 1.75, 11.0), PILE + Vector3(3.0, 2.8, 0.0), 65.0)
		_outline(PILE, Vector3(7.4, 3.6, 3.6), GHOST)
		return
	_view(MILL + Vector3(-11.0, 2.0, 17.0), MILL + Vector3(-9.5, 4.0, 0.0), 66.0)
	if step == 2:
		_high(p[0], p[1], p[2], true)
		_outline(MILL, Vector3(5.8, 5.6, 5.0), GHOST)
	else:
		_high(p[0], p[1], p[2])


func _stueck() -> void:
	_view(MILL + Vector3(-11.0, 2.0, 17.0), MILL + Vector3(-9.5, 4.0, 0.0), 66.0)
	var p := _ports(0)
	var flat: Vector3 = (p[1] - p[0]).normalized()
	var side := flat.cross(Vector3.UP)
	# Drei fertige Stücke und eins in der Hand.
	for i in 4:
		var a: Vector3 = p[0] + flat * (5.0 + i * 4.0) + Vector3.UP * DECK
		var b := a + flat * 3.9
		if i == 3:
			b += side * 1.2
			a += side * 0.5
		var ghost := i == 3
		_bar(a, b, 1.15, 0.22, GHOST if ghost else STEEL)
		for s: float in [-1.0, 1.0]:
			if not ghost:
				_bar(a + side * s * 0.6 + Vector3.UP * 0.16, b + side * s * 0.6 + Vector3.UP * 0.16, 0.08, 0.3, YELLOW)
			_bar(Vector3(a.x, 0.0, a.z) + side * s * 1.3, a + side * s * 0.45, 0.2, 0.2, GHOST if ghost else YELLOW)


## Zwei Gebäude nebeneinander: Das kurze Band ist einfach da.
func _auto() -> void:
	var node: Node3D = null
	for building: Building in get_tree().get_nodes_in_group("building"):
		if building is Storage:
			node = building
	node.position = MILL + Vector3(-17.0, 0.0, 0.0)
	var a := node.position + Vector3(4.4, 0.0, 0.0)
	var b := MILL + Vector3(-5.6, 0.0, 0.0)
	_view(MILL + Vector3(-9.0, 2.6, 15.0), MILL + Vector3(-8.0, 3.2, 0.0), 64.0)
	var up := Vector3.UP * 0.75
	_bar(a + up, b + up, 1.15, 0.22, STEEL)
	_bar(a + up + Vector3.UP * 0.13, b + up + Vector3.UP * 0.13, 0.95, 0.06, RUBBER)
	for i in 3:
		for s: float in [-0.5, 0.5]:
			var leg := a.lerp(b, i / 2.0) + Vector3(0.0, 0.0, s)
			_bar(leg, leg + up, 0.14, 0.14, RUBBER)
	_goods_on([a + up + Vector3.UP * 0.16, b + up + Vector3.UP * 0.16] as Array[Vector3], "logs", 2.7, ["fir", "birch", "oak"])
	_extra.tree_exited.connect(func() -> void: node.position = PILE)


func _way(points: Array, color: Color) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i] + Vector3.UP * 0.12
		var b: Vector3 = points[i + 1] + Vector3.UP * 0.12
		_bar(a, b, 0.9, 0.05, color)


## LKW und seine Strecke, orange auf dem Schnee.
func _lkw(role: int) -> void:
	_air()
	for i in 3:
		var p := _ports(i)
		_high(p[0], p[1], p[2])
	var hut := Vector3(11.0, 0.0, 2.0)
	var orange := Color(0.95, 0.42, 0.1)
	var mill := MILL + Vector3(0.0, 0.0, 7.5)
	var carp := CARP + Vector3(0.0, 0.0, 7.5)
	var works := WORKS + Vector3(0.0, 0.0, 11.5)
	var far := Vector3(-44.0, 0.0, 6.0)
	match role:
		0:
			# Zweites, abgelegenes Polter ohne Band.
			_way([far, mill, carp, hut, Vector3(4.0, 0.0, 9.0), far], orange)
			_pile_model(far + Vector3(0.0, 0.0, -5.5))
			_truck_model(mill.lerp(far, 0.45), atan2(-(mill - far).x, -(mill - far).z))
		1:
			_way([mill, carp, hut, Vector3(5.0, 0.0, 9.5), Vector3(-6.0, 0.0, 8.0), mill], orange)
			_truck_model(mill.lerp(carp, 0.55), atan2(-(carp - mill).x, -(carp - mill).z))
		2:
			var bay := PILE + Vector3(0.0, 0.0, 7.0)
			_way([bay, mill, carp, works, hut, Vector3(-4.0, 0.0, 9.0), bay], orange)
			_truck_model(mill + Vector3(0.6, 0.0, 0.2), -PI / 2.0)


func _pile_model(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	_extra.add_child(node)
	Storage.build_model(node)
	for row in 5:
		for i in 13 - row % 2:
			var x := (i - (12 - row % 2) / 2.0) * 0.4
			_round(at + Vector3(x, 0.4 + row * 0.35, -1.3), at + Vector3(x, 0.4 + row * 0.35, 1.3), 0.2,
					LowPoly.bark_material(["fir", "pine", "birch"][(i + row) % 3]))


## Ein LKW-Modell, ohne dass er fährt.
func _truck_model(at: Vector3, turn: float) -> void:
	GameState.truck = TruckSim.create(at, 0.0)
	GameState.truck["position"] = at
	GameState.truck["heading"] = turn
	GameState.truck["logs"] = 0
	GameState.truck["boards"] = 180
	GameState.truck["furniture"] = 4
	var truck := Truck.new()
	_extra.add_child(truck)
	truck.process_mode = Node.PROCESS_MODE_DISABLED
	_extra.tree_exiting.connect(func() -> void: GameState.truck = {})


func _look(look: String) -> void:
	var p := _ports(0)
	_view(MILL + Vector3(-15.0, 1.75, 16.5), MILL + Vector3(-9.0, 4.3, 0.0), 66.0)
	match look:
		"a":
			_high(p[0], p[1], p[2])
		"b":
			_low(p[0], p[1], p[2])
		"c":
			_rope(p[0], p[1], p[2])
	# Ein Elf als Maßstab.
	var elf := ElfView.new()
	elf.position = MILL + Vector3(-12.5, 0.0, 4.5)
	elf.rotation.y = 0.6
	_extra.add_child(elf)
