class_name Harvester
extends Drivable
## Der Harvester (P5-02, docs/specs/maschinen.md): Baum ansehen, ein Klick, den Rest macht der Kran. Mit einem Elf am
## Steuer fährt und fällt er allein im Revier der Fahne. Was wann passiert, rechnet HarvesterSim. Hier wird es
## ausgeführt und gezeigt. Wer fährt, steht in GameState.machines["harvester"]["hut"].

const LOG_SCENE := preload("res://scenes/log.tscn")
## Fuß des Krans, von der Maschine aus gesehen, und wo der Kopf in Ruhe hängt.
const CRANE_AT := Vector3(0.9, 1.75, -2.3)
const HEAD_REST := Vector3(1.7, 1.2, -5.2)
## Länge der beiden Arme. Zusammen reichen sie etwas weiter als die Reichweite des Krans.
const ARM := 5.9
## Wohin die Arme knicken: in Ruhe flach zur Seite, damit der Fahrer nach vorn sieht, bei der Arbeit hoch über die Kabine.
const BEND_REST := Vector3(1.0, 0.25, 0.0)
const BEND_WORK := 3.6
## In dieser Höhe packt der Kopf den Baum, und so hoch hält er ihn beim Entasten.
const GRIP_HEIGHT := 0.95
const HOLD_HEIGHT := 1.75
## Der Ring liegt dicht über dem Schnee. Höher verdecken ihn die Zweige der Tannen.
const RING_HEIGHT := 0.25
## So schnell fährt der Kopf in seine Ruhelage zurück.
const HEAD_SPEED := 6.0
## Alle so viele Sekunden fliegen beim Sägen Späne.
const CHIP_SECONDS := 0.09
const TURN_SPEED := 1.6
const THINK_SECONDS := 1.0

## Der Baum, den der nächste Klick fällt, oder null.
var target: Node3D

var _job := {}
var _tree: Node3D
## Wohin der Stamm beim Kippen zeigt, und wo er vorher stand.
var _out := Vector3.RIGHT
var _stood := Vector3.ZERO
var _pile := {}
var _pile_logs: Array[RigidBody3D] = []
var _click := false
var _chips := 0.0
## Mit einem Elf am Steuer: Strecke, Baum, Zeit bis zur nächsten Aufgabe und wie lange schon jemand im Weg steht.
var _route: Array[Vector2] = []
var _wanted: Node3D
var _pause := 0.0
var _blocked := 0.0

var _head: Node3D
var _inner: Node3D
var _outer: Node3D
var _joint: Node3D
var _bend := BEND_REST
var _ring: MeshInstance3D
var _elf: ElfView


func _ready() -> void:
	super()
	add_to_group("harvester")
	var state: Dictionary = GameState.machines["harvester"]
	global_position = state["position"]
	rotation.y = state["rotation"]
	_head.position = HEAD_REST
	_pose_crane(Vector3.UP, global_basis.z)


func _numbers() -> Dictionary:
	return Balance.HARVESTER


func _size() -> Vector3:
	return Vector3(2.4, 3.0, 6.2)


func _seat() -> Vector3:
	return Vector3(-0.1, 2.75, -0.45)


func _exit_offset() -> Vector3:
	return Vector3(-2.4, 0.1, -0.4)


func _reach() -> float:
	return 5.2


func _is_busy() -> bool:
	return not _job.is_empty()


func _drives_itself() -> bool:
	return Machines.driver_hut(GameState.machines) != Machines.NOBODY


## Welchen Baum die Maschine gerade haben will. Elfen zu Fuß lassen ihn stehen.
func target_id() -> int:
	for tree: Node3D in [_tree, _wanted]:
		if is_instance_valid(tree):
			return tree.get_instance_id()
	return 0


func hint() -> String:
	if is_driven():
		if target == null:
			return "HUD_HINT_HARVEST_NONE"
		return tr("HUD_HINT_HARVEST") % tr(Balance.TREE_KINDS[target.kind]["name"])
	if _drives_itself():
		return "HUD_HINT_DRIVER_OFF"
	return "HUD_HINT_DRIVER_ON" if Crew.places(GameState.buildings) > 0 else super()


func enter() -> void:
	# Wer einsteigt, löst den Elf ab.
	GameState.release_driver()
	speed = 0.0
	super()


func leave() -> void:
	target = null
	_click = false
	super()


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if GameState.menu_open:
		return
	if event.is_action_pressed("driver") and _is_meant():
		GameState.machines["harvester"]["position"] = global_position
		GameState.toggle_driver()
		get_viewport().set_input_as_handled()
	elif is_driven() and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			# Gemerkt, damit auch ein kurzer Klick während der Arbeit zählt.
			_click = true
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _work(delta: float) -> void:
	_elf.visible = _drives_itself()
	_ring.visible = false
	if GameState.in_main_menu:
		return
	if is_driven():
		_aim()
	if _is_busy():
		_cut(delta)
		return
	_rest_crane(delta)
	if is_driven():
		var held := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
				and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not GameState.menu_open
		if _click or held:
			cut_target()
		_click = false
	elif _drives_itself():
		_work_alone(delta)


## Sucht den Baum, zu dem der Spieler schaut, und legt den gelben Ring darum.
func _aim() -> void:
	var look := -_camera.global_basis.z
	var trees: Array[Node3D] = []
	var spots: Array[Vector2] = []
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree != _tree and HarvesterSim.in_reach(global_position, tree.global_position):
			trees.append(tree)
			spots.append(TruckSim.flat(tree.global_position))
	var found := HarvesterSim.aim(TruckSim.flat(global_position), TruckSim.flat(look), spots)
	target = trees[found] if found >= 0 else null
	_ring.visible = target != null
	if target != null:
		_ring.global_position = target.global_position + Vector3.UP * RING_HEIGHT


## Fällt den anvisierten Baum. Gibt false zurück, wenn keiner da ist oder der Kran noch arbeitet.
func cut_target() -> bool:
	if target == null or _is_busy():
		return false
	_begin(target)
	target = null
	return true


func _begin(tree: Node3D) -> void:
	_tree = tree
	_stood = tree.global_position
	_job = HarvesterSim.begin(tree.kind)
	_chips = 0.0
	var at := TruckSim.flat(global_position)
	_pile_logs.assign(_pile_logs.filter(func(piece: Variant) -> bool:
		return is_instance_valid(piece) and piece.is_in_group("log")))
	if not HarvesterSim.keeps_pile(_pile, at, _pile_logs.size()):
		_pile_logs.clear()
		_pile = HarvesterSim.new_pile(at, TruckSim.flat(-global_basis.z), TruckSim.flat(_stood),
				WalkMap.obstacles(get_tree(), self))
	_out = Vector3(_pile["out"].x, 0.0, _pile["out"].y)


func _cut(delta: float) -> void:
	if not is_instance_valid(_tree) or (not _job["sawn"] and not _tree.is_in_group("tree")):
		# Jemand anders war schneller.
		_finish()
		return
	for event in HarvesterSim.step(_job, delta):
		match event:
			HarvesterSim.Event.SAWN:
				_tree.cut_by_machine()
			HarvesterSim.Event.LOG:
				_lay_log()
			HarvesterSim.Event.DONE:
				_tree.queue_free()
				_finish()
				return
	_show_cut(delta)


func _finish() -> void:
	_job = {}
	_tree = null
	_wanted = null
	_pause = Balance.HARVESTER["elf_pause"]


## Der Baum hängt am Kran: Er kippt über das Bündel und wird mit jedem Stamm kürzer.
func _show_cut(delta: float) -> void:
	_bend = _bend.lerp(Vector3.UP * BEND_WORK, minf(delta * HEAD_SPEED, 1.0))
	var now := HarvesterSim.progress(_job)
	var share: float = now["share"]
	var to_machine := global_position - _stood
	to_machine.y = 0.0
	to_machine = to_machine.normalized()
	var hold := Vector3(_pile["spot"].x, HOLD_HEIGHT, _pile["spot"].y) - _out * 1.0
	var grip := _stood + Vector3.UP * GRIP_HEIGHT
	match now["phase"]:
		HarvesterSim.Phase.GRAB:
			_head.global_position = _head.global_position.lerp(grip, ease(share, -2.0))
			_pose_crane(Vector3.UP, to_machine)
		HarvesterSim.Phase.SAW:
			_head.global_position = grip
			_pose_crane(Vector3.UP, to_machine)
			_chips -= delta
			if _chips <= 0.0:
				_chips = CHIP_SECONDS
				Fx.burst(_stood + Vector3.UP * 0.35, Fx.CHIP_COLOR, 6, 3.0)
				Sfx.play_at(&"hit_chainsaw", _stood, -12.0)
		HarvesterSim.Phase.TIP:
			var soft := smoothstep(0.0, 1.0, share)
			var axis := Vector3.UP.slerp(_out, soft)
			var foot := _stood.lerp(hold, soft) + Vector3.UP * sin(share * PI) * 0.6
			_hold_tree(foot, axis)
			_head.global_position = foot + axis * GRIP_HEIGHT * (1.0 - soft)
			_pose_crane(axis, Vector3.UP.lerp(to_machine, 1.0 - soft))
		HarvesterSim.Phase.LIMB:
			_hold_tree(hold, _out)
			_tree.shorten(1.0 - share)
			_head.global_position = hold
			_pose_crane(_out, Vector3.UP)


func _hold_tree(foot: Vector3, axis: Vector3) -> void:
	_tree.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), foot)


## Legt den nächsten Stamm an seinen Platz im Bündel.
func _lay_log() -> void:
	var slot := HarvesterSim.pile_slot(_pile["count"])
	_pile["count"] += 1
	var piece: RigidBody3D = LOG_SCENE.instantiate()
	piece.kind = _job["kind"]
	var across := _out.cross(Vector3.UP)
	var spot := Vector3(_pile["spot"].x, slot.y + 0.05, _pile["spot"].y) + across * slot.x
	piece.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, _out)), spot)
	# Gebremst, damit das Bündel ein Bündel bleibt und nicht auseinanderrollt.
	piece.linear_damp = 2.0
	piece.angular_damp = 8.0
	get_parent().add_child(piece)
	_pile_logs.append(piece)
	Fx.burst(_head.global_position + _out * 0.8, Fx.SNOW_COLOR, 6, 2.5)
	Sfx.play_at(&"thud", spot, -14.0, 0.2)


func _rest_crane(delta: float) -> void:
	_head.position = _head.position.lerp(HEAD_REST, minf(delta * HEAD_SPEED, 1.0))
	_bend = _bend.lerp(BEND_REST, minf(delta * HEAD_SPEED, 1.0))
	_pose_crane(Vector3.UP, global_basis.z)


## Stellt den Kopf an den Stamm ("axis" zeigt am Stamm entlang, "back" zum Kran) und spannt die Arme dorthin.
func _pose_crane(axis: Vector3, back: Vector3) -> void:
	var z := (back - axis * back.dot(axis)).normalized()
	_head.global_basis = Basis(axis.cross(z), axis, z)
	var top := _head.position + _head.basis * Vector3(0.0, 0.2, 0.5)
	var way := top - CRANE_AT
	var rise := sqrt(maxf(ARM * ARM - way.length_squared() / 4.0, 0.2))
	var knee := CRANE_AT + way / 2.0 + _bend.limit_length(rise)
	_span(_inner, CRANE_AT, knee)
	_span(_outer, knee, top)
	_joint.position = knee


# --- Elf am Steuer ---

func _work_alone(delta: float) -> void:
	var state: Dictionary = GameState.machines["harvester"]
	speed = 0.0
	if GameState.elves_paused:
		return
	_pause -= delta
	if _wanted != null and (not is_instance_valid(_wanted) or not _wanted.is_in_group("tree")):
		_wanted = null
		_pause = minf(_pause, 0.0)
	if _wanted == null:
		_route.clear()
		if _pause > 0.0:
			return
		_wanted = _next_tree(state["hut"])
		state["idle"] = _wanted == null
		if _wanted == null:
			_pause = THINK_SECONDS
			return
	if HarvesterSim.in_reach(global_position, _wanted.global_position):
		_route.clear()
		if _pause <= 0.0:
			_begin(_wanted)
		return
	var at := TruckSim.flat(global_position)
	if _route.is_empty():
		_route = WalkMap.wide_route(get_tree(), at, HarvesterSim.stand_for(at, TruckSim.flat(_wanted.global_position)), self)
		if _route.is_empty() or at.distance_to(_route[-1]) < 0.5:
			# Näher kommt er um die Hindernisse herum nicht, also geradeaus.
			_route = [HarvesterSim.stand_for(at, TruckSim.flat(_wanted.global_position))]
	_drive_route(at, delta)


func _drive_route(at: Vector2, delta: float) -> void:
	if not GameState.driving and HarvesterSim.is_blocked(at, _route, TruckSim.flat(_player.global_position)):
		_blocked += delta
		if _blocked >= Balance.HARVESTER["elf_patience"]:
			_blocked = 0.0
			_route = WalkMap.wide_route(get_tree(), at, _route[-1], self)
		return
	_blocked = 0.0
	while not _route.is_empty() and at.distance_to(_route[0]) < 0.05:
		_route.pop_front()
	if _route.is_empty():
		return
	var way := _route[0] - at
	var heading := atan2(-way.x, -way.y)
	rotation.y = rotate_toward(rotation.y, heading, TURN_SPEED * delta)
	# Erst drehen, dann fahren. Sonst rutscht er seitwärts um die Ecke.
	var straight := clampf(cos(angle_difference(rotation.y, heading)), 0.0, 1.0)
	speed = Balance.HARVESTER["elf_speed"] * straight * straight
	var next := HarvesterSim.drive(at, _route, speed * delta)
	global_position = Vector3(next.x, 0.0, next.y)


func _next_tree(hut: int) -> Node3D:
	var taken: Array[int] = []
	for crew: ElfCrew in get_tree().get_nodes_in_group("elf_crew"):
		taken.append_array(crew.targets())
	var trees: Array[Dictionary] = []
	var flag := GameState.flag_position(hut)
	for tree in ElfFlag.trees_in_reach(get_tree(), flag):
		trees.append({"id": tree.get_instance_id(), "at": tree.global_position})
	var found := HarvesterSim.choose(global_position, flag, trees, taken)
	return null if found.is_empty() else instance_from_id(found["id"]) as Node3D


# --- Modell ---

func _build_model() -> void:
	# Motor hinten, schmaler Rahmen vorn, dazwischen das Gelenk.
	_box(Vector3(1.9, 1.3, 2.4), Vector3(0.0, 1.55, 1.95), GREEN)
	_box(Vector3(1.5, 0.9, 0.12), Vector3(0.0, 1.5, 3.12), DARK)
	_box(Vector3(1.94, 0.16, 2.0), Vector3(0.0, 1.95, 1.95), YELLOW)
	_box(Vector3(1.3, 0.5, 3.4), Vector3(0.0, 1.15, -1.4), GREEN)
	_box(Vector3(0.9, 0.5, 0.9), Vector3(0.0, 1.0, 0.6), DARK)
	for side: float in [-1.0, 1.0]:
		_wheel(0.85, 0.6, Vector3(side * 0.98, 0.85, 2.0))
		_wheel(0.62, 0.55, Vector3(side * 0.98, 0.62, -0.95))
		_wheel(0.62, 0.55, Vector3(side * 0.98, 0.62, -2.4))
		_box(Vector3(0.56, 0.1, 2.7), Vector3(side * 0.96, 1.36, -1.65), GREEN)
	_cab(Vector3(-0.1, 1.4, -0.45), Vector3(1.6, 1.85, 1.6))
	_elf = ElfView.new()
	_elf.pose = ElfView.Pose.SIT
	_elf.position = Vector3(-0.1, 2.0, -0.35)
	_elf.rotation.y = PI
	_elf.visible = false
	add_child(_elf)

	_cylinder(0.26, 0.6, CRANE_AT - Vector3.UP * 0.3, DARK, 1)
	_inner = _box(Vector3(0.28, 0.28, 1.0), Vector3.ZERO, YELLOW)
	_outer = _box(Vector3(0.22, 0.22, 1.0), Vector3.ZERO, YELLOW)
	_joint = _cylinder(0.2, 0.4, Vector3.ZERO, DARK, 0)
	_build_head()

	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.25
	torus.rings = 20
	torus.ring_segments = 6
	var glow := _material(LowPoly.GOLD)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = glow
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)


## Der Kopf: Rahmen, zwei Walzen und Greifarme. Der Stamm läuft entlang Y durch die Mitte, der Kran hängt bei +Z.
func _build_head() -> void:
	_head = Node3D.new()
	add_child(_head)
	_box(Vector3(0.36, 1.2, 0.3), Vector3(0.0, 0.0, 0.5), YELLOW, _head)
	for side: float in [-1.0, 1.0]:
		_cylinder(0.17, 0.56, Vector3(side * 0.42, 0.0, 0.05), DARK, 1, _head)
		for height: float in [-0.5, 0.5]:
			_beam(Vector3(side * 0.12, height, 0.45), Vector3(side * 0.55, height, 0.05), 0.12, STEEL, _head)
			_beam(Vector3(side * 0.55, height, 0.05), Vector3(side * 0.16, height, -0.42), 0.1, STEEL, _head)
	_box(Vector3(0.7, 0.16, 0.3), Vector3(0.0, -0.68, 0.45), DARK, _head)
