class_name Skidder
extends Drivable
## Der Skidder (P5-02, docs/specs/maschinen.md): greift mit einem Klick, was am Heck liegt, und zieht es ins Polter.
## Die Ladung steht in GameState.machines["skidder"], die Zahlen in Balance.SKIDDER, die Regeln in Machines.

const LOG_SCENE := preload("res://scenes/log.tscn")
## Greifer am Heck, vom Skidder aus gesehen. Von hier aus wird gegriffen.
const GRAPPLE := Vector3(0.0, 0.0, 3.5)
## Das Bündel hängt vorn am Greifer und schleift hinten am Boden.
const LOAD_ROWS: Array[int] = [6, 6, 5, 3]
const LOAD_FRONT := Vector3(0.0, 0.95, 3.1)
const LOAD_TILT := 0.2
const LOG_RADIUS := 0.15
const LOG_LENGTH := 2.6
const FLIGHT_LIFT := 0.9

## Stämme am Greifer und das Polter daneben (-1 heißt: keins), zuletzt nachgesehen.
var _lying: Array[RigidBody3D] = []
var _storage := -1
var _busy := 0.0
var _click := false
var _load_logs: Array[MeshInstance3D] = []
var _claws: Array[Node3D] = []


func _ready() -> void:
	super()
	_build_load()
	var state: Dictionary = GameState.machines["skidder"]
	global_position = state["position"]
	rotation.y = state["rotation"]
	GameState.changed.connect(_show_load)
	_show_load()


## Beladen ist er langsamer.
func _numbers() -> Dictionary:
	if _logs() == 0:
		return Balance.SKIDDER
	var numbers := Balance.SKIDDER.duplicate()
	numbers["speed"] = numbers["loaded_speed"]
	return numbers


func _size() -> Vector3:
	return Vector3(2.6, 3.0, 5.6)


func _seat() -> Vector3:
	return Vector3(0.0, 2.65, -0.1)


func _look_limit() -> float:
	return PI


func _exit_offset() -> Vector3:
	return Vector3(-2.5, 0.1, -0.2)


func _reach() -> float:
	return 5.0


func _is_busy() -> bool:
	return _busy > 0.0


func _logs() -> int:
	return GameState.machines["skidder"]["logs"] if GameState.has_machine("skidder") else 0


func hint() -> String:
	if not is_driven():
		return super()
	match _action():
		Machines.SkidderAction.STORE:
			return "HUD_HINT_SKIDDER_STORE"
		Machines.SkidderAction.GRAB:
			return tr("HUD_HINT_SKIDDER_GRAB") % _lying.size()
	return "HUD_HINT_SKIDDER_LOADED" if _logs() > 0 else "HUD_HINT_SKIDDER"


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if GameState.menu_open or not is_driven():
		return
	if event.is_action_pressed("drop"):
		drop()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_click = true
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _work(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	var open := 1.0 if _logs() == 0 else 0.0
	for claw in _claws:
		claw.rotation.z = lerpf(claw.rotation.z, open * 0.5 * signf(claw.position.x), minf(delta * 5.0, 1.0))
	if not is_driven() or _is_busy():
		return
	_look_around()
	if _click:
		use()
	_click = false


## Merkt sich, was am Greifer liegt und welches Polter daneben steht.
func _look_around() -> void:
	_storage = Machines.storage_near(global_position, GameState.buildings)
	var bodies: Array[RigidBody3D] = []
	var spots: Array[Vector2] = []
	for piece: RigidBody3D in get_tree().get_nodes_in_group("log"):
		if not piece.is_queued_for_deletion():
			bodies.append(piece)
			spots.append(TruckSim.flat(piece.global_position))
	_lying.clear()
	for i in Machines.nearest(TruckSim.flat(to_global(GRAPPLE)), spots, Balance.SKIDDER["grab_reach"],
			Balance.SKIDDER["capacity"] - _logs()):
		_lying.append(bodies[i])


func _action() -> Machines.SkidderAction:
	var free := 0
	if _storage >= 0 and _storage < GameState.buildings.size():
		var storage := GameState.buildings[_storage]
		free = FactorySim.input_capacity(storage) - storage["input"]
	return Machines.skidder_action(GameState.machines["skidder"], _lying.size(), free)


## Ein Klick: ins Polter ziehen oder greifen, was am Heck liegt. Gibt zurück, was es war.
func use() -> Machines.SkidderAction:
	if _is_busy():
		return Machines.SkidderAction.NONE
	_look_around()
	var action := _action()
	match action:
		Machines.SkidderAction.STORE:
			_store()
		Machines.SkidderAction.GRAB:
			_grab()
	return action


## Gezählt sind die Stämme sofort, zum Greifer fliegen nur ihre Bilder. So nimmt sie niemand gleichzeitig.
func _grab() -> void:
	_busy = Balance.SKIDDER["grab_seconds"]
	var before := _logs()
	var kinds: Array[String] = []
	for piece in _lying:
		kinds.append(piece.kind)
	var count := GameState.skidder_grab(kinds)
	for i in count:
		var piece := _lying[i]
		var goal := _load_logs[mini(before + i, _load_logs.size() - 1)]
		_fly(piece.global_transform * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), goal.global_transform,
				piece.kind, _busy * (0.35 + 0.6 * i / count))
		piece.remove_from_group("log")
		piece.queue_free()
	_lying.clear()
	Sfx.play_at(&"crack", to_global(GRAPPLE), -16.0)
	# Bis die Bilder da sind, zeigt der Greifer nur, was vorher schon daran hing.
	_show_load()
	for i in range(before, _load_logs.size()):
		_load_logs[i].visible = false
	get_tree().create_timer(_busy, false).timeout.connect(_landed)


func _landed() -> void:
	if is_inside_tree():
		_show_load()
		Sfx.play_at(&"thud", to_global(GRAPPLE), -8.0)


func _store() -> void:
	_busy = Balance.SKIDDER["drop_seconds"]
	var from: Array[Transform3D] = []
	for piece in _load_logs:
		from.append(piece.global_transform)
	var kinds := Wood.lineup(GameState.machines["skidder"], "logs")
	var count := GameState.skidder_store(_storage)
	var stack := GameState.building_position(_storage) + Vector3.UP * 1.2
	for i in count:
		# Das wertvollste Holz liegt oben im Bündel und geht zuerst.
		var n := kinds.size() - 1 - i
		_fly(from[n], Transform3D(from[n].basis, stack), kinds[n], _busy * (0.5 + 0.5 * i / count))
	Sfx.play_at(&"thud", stack, -6.0)
	if _logs() > 0:
		GameState.toast.emit(tr("TOAST_STORAGE_FULL"))


## Legt das Bündel an Ort und Stelle ab.
func drop() -> void:
	if _is_busy() or _logs() == 0:
		return
	_busy = Balance.SKIDDER["drop_seconds"]
	var places: Array[Transform3D] = []
	for piece in _load_logs:
		places.append(piece.global_transform)
	var kinds := GameState.skidder_drop()
	var along := global_basis.z
	for i in kinds.size():
		var body: RigidBody3D = LOG_SCENE.instantiate()
		body.kind = kinds[i]
		body.linear_damp = 2.0
		body.angular_damp = 8.0
		var slot := HarvesterSim.pile_slot(i)
		var at := to_global(GRAPPLE + Vector3(slot.x, 0.0, 0.8))
		at.y = slot.y + 0.05
		body.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, along)), at)
		get_parent().add_child(body)
	Sfx.play_at(&"thud", to_global(GRAPPLE), -8.0)


## Das Bild eines Stamms auf dem Weg von einem Platz zum anderen, im Bogen.
func _fly(from: Transform3D, to: Transform3D, kind: String, seconds: float) -> void:
	var image := MeshInstance3D.new()
	image.mesh = _load_logs[0].mesh
	image.material_override = LowPoly.bark_material(kind)
	image.top_level = true
	add_child(image)
	var move := func(t: float) -> void:
		image.global_transform = from.interpolate_with(to, t)
		image.global_position += Vector3.UP * sin(t * PI) * FLIGHT_LIFT
	move.call(0.0)
	var tween := image.create_tween()
	tween.tween_method(move, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(image.queue_free)


func _show_load() -> void:
	if GameState.has_machine("skidder"):
		LowPoly.show_logs(_load_logs, Wood.lineup(GameState.machines["skidder"], "logs"))


func _build_load() -> void:
	var holder := Node3D.new()
	holder.position = LOAD_FRONT
	holder.rotation.x = LOAD_TILT
	add_child(holder)
	var mesh := CylinderMesh.new()
	mesh.top_radius = LOG_RADIUS
	mesh.bottom_radius = LOG_RADIUS
	mesh.height = LOG_LENGTH
	mesh.radial_segments = 6
	mesh.rings = 1
	var number := 0
	for row in LOAD_ROWS.size():
		for column in LOAD_ROWS[row]:
			var piece := MeshInstance3D.new()
			piece.mesh = mesh
			piece.rotation.x = PI / 2.0
			# Ungleich weit hinten, wie bei einem echten Bündel.
			piece.position = Vector3((column - (LOAD_ROWS[row] - 1) / 2.0) * 0.29, (row - 1.5) * 0.26,
					LOG_LENGTH / 2.0 - 0.3 + (number * 7 % 5) * 0.09)
			piece.visible = false
			holder.add_child(piece)
			_load_logs.append(piece)
			number += 1


func _build_model() -> void:
	_box(Vector3(1.3, 0.95, 2.2), Vector3(0.0, 1.55, -1.7), GREEN)
	_box(Vector3(1.1, 0.75, 0.1), Vector3(0.0, 1.55, -2.84), DARK)
	_box(Vector3(1.34, 0.14, 1.8), Vector3(0.0, 1.85, -1.75), YELLOW)
	_box(Vector3(1.1, 0.5, 2.2), Vector3(0.0, 1.05, 0.0), DARK)
	_box(Vector3(1.2, 0.8, 1.5), Vector3(0.0, 1.3, 1.5), GREEN)
	for z: float in [-1.6, 1.5]:
		for side: float in [-1.0, 1.0]:
			_wheel(0.92, 0.65, Vector3(side * 1.02, 0.92, z))
	_cab(Vector3(0.0, 1.35, -0.1), Vector3(1.5, 1.8, 1.4))
	# Schild vorn.
	var blade := _box(Vector3(2.5, 0.85, 0.14), Vector3(0.0, 0.7, -3.2), YELLOW)
	blade.rotation.x = 0.2
	# Bogen hinten mit dem Greifer.
	for side: float in [-1.0, 1.0]:
		_beam(Vector3(side * 0.5, 1.1, -2.4), Vector3(side * 0.5, 0.75, -3.15), 0.16, DARK)
		_beam(Vector3(side * 0.5, 1.5, 1.9), Vector3(side * 0.5, 3.0, 2.5), 0.2, YELLOW)
	_beam(Vector3(-0.65, 3.0, 2.5), Vector3(0.65, 3.0, 2.5), 0.22, YELLOW)
	_beam(Vector3(0.0, 3.0, 2.5), Vector3(0.0, 2.7, 3.3), 0.2, YELLOW)
	_beam(Vector3(0.0, 2.7, 3.3), Vector3(0.0, 1.9, 3.3), 0.12, STEEL)
	_box(Vector3(0.6, 0.3, 0.5), Vector3(0.0, 1.85, 3.3), DARK)
	for side: float in [-1.0, 1.0]:
		var claw := Node3D.new()
		claw.position = Vector3(side * 0.22, 1.8, 3.3)
		add_child(claw)
		_beam(Vector3.ZERO, Vector3(side * 0.82, -0.5, 0.0), 0.16, YELLOW, claw)
		_beam(Vector3(side * 0.82, -0.5, 0.0), Vector3(side * 0.6, -1.25, 0.0), 0.14, YELLOW, claw)
		_claws.append(claw)
