class_name Vehicle
extends Drivable
## Der Rückewagen: einsteigen, fahren, beladen (von Hand oder mit dem Kran), im gelben Ring verkaufen.
## Besitz und Ladung stehen in GameState, die Zahlen in Balance.VEHICLE. Fahren und Einsteigen kommen aus
## drivable.gd, hier sind Kran, Ladung und Modell. Es entsteht im Code, wie die übrigen Formen im MVP.

## Sichtbare Ladung: Stämme quer, hoch und hintereinander. Zusammen die volle Kapazität.
const LOAD_GRID := Vector3i(5, 4, 3)
## Kran: Drehpunkt oben auf der Säule, Ziel über der Ladefläche und wie hoch der Stamm im Bogen fliegt.
const CRANE_PIVOT := Vector3(0.0, 2.55, -0.78)
const CRANE_DROP := Vector3(0.0, 2.1, 0.8)
const CRANE_LIFT := 1.4
## So lange wartet der Kran, bevor er wieder nach Stämmen sucht, wenn keiner in Reichweite lag.
const CRANE_SEARCH_PAUSE := 0.25
## Ein Stamm am Boden ist größer als einer im Stapel. Im Flug schrumpft er auf dieses Maß.
const CRANE_LOG_SHRINK := 0.7

## Möbel stehen auf dem, was sonst geladen ist. Ein gezeigtes steht für so viele echte.
const FURNITURE_PER_PIECE := 3
const FURNITURE_SIZE := 0.62

var _load_logs: Array[MeshInstance3D] = []
var _furniture: Array[MultiMeshInstance3D] = []
var _furniture_floor: Node3D
## Ausleger samt Greifer, drehbar um die Säule.
var _crane: Node3D
## Der Stamm, der gerade zur Ladefläche schwebt. Gezählt ist er schon, zu sehen nur als Bild.
var _flying_log: MeshInstance3D
var _flight_from := Vector3.ZERO
var _flight_turn := Quaternion.IDENTITY
var _flight_time := 0.0
var _crane_pause := 0.0


func _ready() -> void:
	super()
	add_to_group("vehicle")
	_build_load()
	GameState.changed.connect(_show_load)
	_show_load()


func _numbers() -> Dictionary:
	return Balance.VEHICLE


func _size() -> Vector3:
	return Vector3(1.9, 1.9, 4.9)


func _seat() -> Vector3:
	return Vector3(0.0, 1.95, -1.85)


## Was E am Fahrzeug tut: aussteigen, getragene Stämme aufladen oder einsteigen.
func interact() -> void:
	if not is_driven() and _can_load():
		if GameState.load_vehicle() > 0:
			Sfx.play(&"thud", -12.0, 0.2)
	else:
		super()


func hint() -> String:
	return "HUD_HINT_LOAD" if not is_driven() and _can_load() else super()


func _can_load() -> bool:
	return GameState.carry_used() > 0 and GameState.vehicle_used() < Balance.VEHICLE["capacity"]


## Der Kran sammelt von selbst ein, was in Reichweite am Boden liegt, solange der Wagen steht.
## Regeln und Zahlen: docs/specs/kran.md.
func _work(delta: float) -> void:
	if _flying_log != null:
		_fly_log(delta)
	elif not GameState.in_main_menu and GameState.crane_can_work(speed):
		_crane_pause -= delta
		if _crane_pause <= 0.0:
			var log_body := _nearest_log()
			if log_body == null:
				_crane_pause = CRANE_SEARCH_PAUSE
			else:
				_grab(log_body)
	# Der Ausleger zeigt auf den Stamm in der Luft und kehrt sonst über die Ladung zurück.
	var wanted := 0.0
	if _flying_log != null:
		var offset := _flying_log.position - CRANE_PIVOT
		wanted = atan2(offset.x, offset.z)
	_crane.rotation.y = lerp_angle(_crane.rotation.y, wanted, minf(delta * 9.0, 1.0))


func _nearest_log() -> RigidBody3D:
	var reach: float = Balance.VEHICLE["crane_reach"]
	var best: RigidBody3D = null
	var best_distance := reach
	for log_body: RigidBody3D in get_tree().get_nodes_in_group("log"):
		if log_body.is_queued_for_deletion():
			continue
		var offset := log_body.global_position - global_position
		offset.y = 0.0
		if offset.length() <= best_distance:
			best_distance = offset.length()
			best = log_body
	return best


## Zählt den Stamm sofort und lässt nur ein Bild von ihm fliegen. So kann ihn niemand
## gleichzeitig aufheben, und beim Speichern mitten im Flug geht nichts verloren.
func _grab(log_body: RigidBody3D) -> void:
	if not GameState.crane_load(log_body.kind):
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.22
	mesh.height = 1.5
	mesh.radial_segments = 6
	mesh.rings = 1
	mesh.material = LowPoly.bark_material(log_body.kind)
	_flying_log = MeshInstance3D.new()
	_flying_log.mesh = mesh
	_flight_from = to_local(log_body.global_position)
	# Der Stamm liegt in seiner Szene entlang der X-Achse, der Zylinder hier steht entlang Y.
	var along := (global_basis.inverse() * log_body.global_basis.x).normalized()
	if along.z < 0.0:
		along = -along
	_flight_turn = Quaternion(Vector3.UP, along) if absf(along.y) < 0.99 else Quaternion.IDENTITY
	_flight_time = 0.0
	_flying_log.position = _flight_from
	_flying_log.quaternion = _flight_turn
	add_child(_flying_log)
	log_body.remove_from_group("log")
	log_body.queue_free()
	_show_load()


func _fly_log(delta: float) -> void:
	_flight_time += delta
	var progress := minf(_flight_time / float(Balance.VEHICLE["crane_seconds"]), 1.0)
	_flying_log.position = _flight_from.lerp(CRANE_DROP, progress) \
			+ Vector3.UP * sin(progress * PI) * CRANE_LIFT
	# Am Ende liegt er längs wie die Stämme im Stapel.
	_flying_log.quaternion = _flight_turn.slerp(Quaternion(Vector3.UP, Vector3.BACK), progress)
	_flying_log.scale = Vector3.ONE * lerpf(1.0, CRANE_LOG_SHRINK, progress)
	if progress >= 1.0:
		_flying_log.queue_free()
		_flying_log = null
		_show_load()
		Sfx.play(&"thud", -16.0, 0.2)


func _show_load() -> void:
	# Der Stamm in der Luft ist schon gezählt, liegt aber noch nicht im Stapel.
	var landed := Wood.lineup(GameState, "vehicle_load")
	if _flying_log != null:
		landed.pop_back()
	LowPoly.show_logs(_load_logs, landed)
	var rows := ceili(float(landed.size()) / (LOAD_GRID.x * LOAD_GRID.z))
	_furniture_floor.position.y = 1.1 + rows * 0.28
	FurnitureModel.show_at(_furniture, Wood.lineup(GameState, "vehicle_furniture", FURNITURE_PER_PIECE), FURNITURE_SIZE)


func _build_load() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.14
	mesh.bottom_radius = 0.15
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 1
	# Erst die unterste Lage füllen, dann die nächste. So wächst der Stapel sichtbar.
	for row in LOAD_GRID.y:
		for depth in LOAD_GRID.z:
			for column in LOAD_GRID.x:
				var log_mesh := MeshInstance3D.new()
				log_mesh.mesh = mesh
				log_mesh.rotation.x = PI / 2.0
				log_mesh.position = Vector3(
						(column - (LOAD_GRID.x - 1) / 2.0) * 0.3,
						1.24 + row * 0.28,
						-0.25 + depth * 1.05)
				log_mesh.visible = false
				add_child(log_mesh)
				_load_logs.append(log_mesh)
	_furniture_floor = Node3D.new()
	add_child(_furniture_floor)
	@warning_ignore("integer_division")
	for i in Balance.VEHICLE["capacity"] / Balance.SLOTS_PER_FURNITURE / FURNITURE_PER_PIECE:
		_furniture.append(FurnitureModel.add_place(_furniture_floor, Vector3(0.0, 0.0, -0.25 + i * 0.6), PI / 2.0 if i % 2 == 0 else -PI / 2.0))


func _build_model() -> void:
	# Rahmen, Kabine mit Scheiben und Dach.
	_box(Vector3(1.5, 0.45, 4.6), Vector3(0.0, 0.85, 0.0), GREEN)
	_box(Vector3(1.5, 1.25, 1.3), Vector3(0.0, 1.7, -1.55), GREEN)
	_box(Vector3(1.3, 0.6, 0.06), Vector3(0.0, 1.9, -2.22), GLASS)
	_box(Vector3(0.06, 0.6, 0.9), Vector3(0.76, 1.9, -1.55), GLASS)
	_box(Vector3(0.06, 0.6, 0.9), Vector3(-0.76, 1.9, -1.55), GLASS)
	_box(Vector3(1.6, 0.1, 1.4), Vector3(0.0, 2.38, -1.55), DARK)
	# Ein flaches Armaturenbrett, damit man aus der Kabine etwas vom Fahrzeug sieht.
	_box(Vector3(1.3, 0.2, 0.25), Vector3(0.0, 1.3, -2.05), DARK)
	# Sechs Räder.
	for z: float in [-1.6, 0.3, 1.6]:
		for side: float in [-1.0, 1.0]:
			_cylinder(0.55, 0.38, Vector3(side * 0.92, 0.55, z), DARK, 0)
	# Rungen, die die Ladung halten.
	for z: float in [-0.55, 0.8, 2.15]:
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0.1, 1.3, 0.1), Vector3(side * 0.8, 1.7, z), YELLOW)
	# Kran: Säule hinter der Kabine. Ausleger und Greifer hängen an einem Drehpunkt oben auf der
	# Säule, damit sie zum Stamm schwenken können.
	_box(Vector3(0.22, 1.5, 0.22), Vector3(0.0, 1.8, -0.78), YELLOW)
	_crane = Node3D.new()
	_crane.position = CRANE_PIVOT
	add_child(_crane)
	var boom := _box(Vector3(0.16, 0.16, 2.6), Vector3(0.0, 0.2, 1.23), YELLOW, _crane)
	boom.rotation.x = deg_to_rad(-8.0)
	_box(Vector3(0.08, 0.5, 0.08), Vector3(0.0, 0.17, 2.48), DARK, _crane)
	_box(Vector3(0.5, 0.3, 0.3), Vector3(0.0, -0.13, 2.48), DARK, _crane)
