class_name Vehicle
extends CharacterBody3D
## Der Rückewagen: einsteigen, fahren, beladen (von Hand oder mit dem Kran), im gelben Ring verkaufen.
## Besitz und Ladung stehen in GameState, die Zahlen in Balance.VEHICLE. Dieses Skript
## fährt und zeigt nur an. Das Modell entsteht im Code, wie die übrigen Formen im MVP.

const GREEN := Color(0.2, 0.45, 0.25)
const DARK := Color(0.13, 0.14, 0.16)
const YELLOW := Color(0.93, 0.74, 0.31)
const WOOD := Color(0.6, 0.42, 0.23)
const GLASS := Color(0.6, 0.8, 0.95, 0.22)
const GRAVITY := 20.0
## So nah muss der Spieler stehen und dabei zum Fahrzeug schauen, um mit E etwas zu tun.
const REACH := 4.2
## Sitzplatz des Fahrers und Platz zum Aussteigen, vom Fahrzeug aus gesehen.
const SEAT := Vector3(0.0, 1.95, -1.85)
const EXIT_OFFSET := Vector3(-2.1, 0.1, -1.0)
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

var speed := 0.0

var _player: CharacterBody3D
var _camera: Camera3D
var _load_logs: Array[MeshInstance3D] = []
var _engine: AudioStreamPlayer
var _snow: CPUParticles3D
## Ausleger samt Greifer, drehbar um die Säule.
var _crane: Node3D
## Der Stamm, der gerade zur Ladefläche schwebt. Gezählt ist er schon, zu sehen nur als Bild.
var _flying_log: MeshInstance3D
var _flight_from := Vector3.ZERO
var _flight_turn := Quaternion.IDENTITY
var _flight_time := 0.0
var _crane_pause := 0.0


func _ready() -> void:
	add_to_group("vehicle")
	_player = get_tree().get_first_node_in_group("player")
	_build_model()
	_build_load()

	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.9, 4.9)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 0.95, 0.0)
	add_child(collision)

	_camera = Camera3D.new()
	_camera.position = SEAT
	_camera.fov = 75.0
	add_child(_camera)

	_engine = AudioStreamPlayer.new()
	_engine.stream = Sfx.engine_loop()
	_engine.volume_db = -18.0
	add_child(_engine)
	_build_snow_trail()

	GameState.changed.connect(_show_load)
	_show_load()


func _exit_tree() -> void:
	GameState.driving = false
	GameState.near_vehicle = false


func _unhandled_input(event: InputEvent) -> void:
	if GameState.menu_open:
		return
	# Steht unten der Hinweis eines Gebäudes, gehört E dem Gebäude (building.gd).
	var reachable := GameState.near_vehicle and GameState.building_hint == ""
	if event.is_action_pressed("interact") and (GameState.driving or reachable):
		interact()
		get_viewport().set_input_as_handled()
	elif GameState.driving and event is InputEventMouseMotion \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := Player.MOUSE_SENSITIVITY * Settings.mouse_sensitivity
		_camera.rotation.y = clampf(_camera.rotation.y - event.relative.x * sensitivity, -2.2, 2.2)
		_camera.rotation.x = clampf(_camera.rotation.x - event.relative.y * sensitivity, -0.7, 0.6)


## Was E am Fahrzeug tut: aussteigen, getragene Stämme aufladen oder einsteigen.
func interact() -> void:
	if GameState.driving:
		leave()
	elif GameState.carry_used() > 0 and GameState.vehicle_used() < Balance.VEHICLE["capacity"]:
		if GameState.load_vehicle() > 0:
			Sfx.play(&"thud", -12.0, 0.2)
	else:
		enter()


func enter() -> void:
	GameState.driving = true
	GameState.near_vehicle = false
	_player.set_driving(true)
	_camera.rotation = Vector3.ZERO
	_camera.make_current()
	_engine.play()
	GameState.changed.emit()


func leave() -> void:
	GameState.driving = false
	_engine.stop()
	speed = 0.0
	velocity = Vector3.ZERO
	_player.global_position = global_transform * EXIT_OFFSET
	_player.rotation.y = rotation.y
	_player.set_driving(false)
	GameState.changed.emit()


func _physics_process(delta: float) -> void:
	var gas := 0.0
	var steer := 0.0
	if GameState.driving and not GameState.menu_open:
		gas = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_right", "move_left")
	_drive(gas, steer, delta)
	var pace := absf(speed) / float(Balance.VEHICLE["speed"])
	_engine.pitch_scale = 0.7 + pace * 0.9
	_snow.emitting = absf(speed) > 2.0 and is_on_floor()
	_work_crane(delta)

	if GameState.driving:
		# Der Spieler fährt unsichtbar mit, damit Schnee und Spielstand seinen Ort kennen.
		_player.global_position = global_position + Vector3.UP * 0.1
		if not _camera.current and not GameState.in_main_menu:
			_camera.make_current()
	else:
		GameState.near_vehicle = _player_in_reach()


func _drive(gas: float, steer: float, delta: float) -> void:
	var numbers: Dictionary = Balance.VEHICLE
	var wanted: float = gas * (numbers["speed"] if gas > 0.0 else numbers["reverse_speed"])
	# Gegen die Fahrtrichtung und ohne Gas wird gebremst, sonst beschleunigt.
	var braking := is_zero_approx(gas) or signf(wanted) != signf(speed)
	var rate: float = numbers["brake"] if braking else numbers["acceleration"]
	speed = move_toward(speed, wanted, rate * delta)
	# Im Stand lenkt nichts. Rückwärts lenkt es andersherum, wie bei einem echten Fahrzeug.
	var grip := clampf(speed / 5.0, -1.0, 1.0)
	rotate_y(deg_to_rad(numbers["turn"]) * steer * grip * delta)

	var forward := -global_basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()
	# Wer gegen einen Baum fährt, steht. Sonst schiebt der Motor endlos weiter.
	if get_slide_collision_count() > 0:
		var real := forward.dot(get_real_velocity())
		if absf(real) < absf(speed):
			speed = real


## Der Kran sammelt von selbst ein, was in Reichweite am Boden liegt, solange der Wagen steht.
## Regeln und Zahlen: docs/specs/kran.md.
func _work_crane(delta: float) -> void:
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
	if not GameState.crane_load():
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.22
	mesh.height = 1.5
	mesh.radial_segments = 6
	mesh.rings = 1
	mesh.material = _material(WOOD)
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


## Schnee, der hinter den Rädern aufstiebt und in der Welt liegen bleibt, während man weiterfährt.
func _build_snow_trail() -> void:
	var piece := BoxMesh.new()
	piece.size = Vector3.ONE * 0.09
	var material := StandardMaterial3D.new()
	material.albedo_color = Fx.SNOW_COLOR
	piece.material = material
	_snow = CPUParticles3D.new()
	_snow.mesh = piece
	_snow.amount = 60
	_snow.lifetime = 0.8
	_snow.local_coords = false
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(1.0, 0.1, 0.4)
	_snow.direction = Vector3(0.0, 1.0, 0.6)
	_snow.spread = 35.0
	_snow.initial_velocity_min = 1.5
	_snow.initial_velocity_max = 4.0
	_snow.gravity = Vector3(0.0, -9.8, 0.0)
	_snow.position = Vector3(0.0, 0.25, 2.3)
	_snow.emitting = false
	add_child(_snow)


func _player_in_reach() -> bool:
	if _player == null or GameState.menu_open:
		return false
	var offset := global_position + Vector3.UP - _player.global_position
	offset.y = 0.0
	if offset.length() > REACH:
		return false
	return (-_player.global_basis.z).dot(offset.normalized()) > 0.35


func _show_load() -> void:
	# Der Stamm in der Luft ist schon gezählt, liegt aber noch nicht im Stapel.
	var landed := GameState.vehicle_load - (1 if _flying_log != null else 0)
	for i in _load_logs.size():
		_load_logs[i].visible = i < landed


func _build_load() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.14
	mesh.bottom_radius = 0.15
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 1
	mesh.material = _material(WOOD)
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


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _box(size: Vector3, at: Vector3, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	(parent if parent != null else self).add_child(node)
	return node


## axis: 0 liegt quer (Rad), 2 liegt längs.
func _cylinder(radius: float, length: float, at: Vector3, color: Color, axis: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 1
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	if axis == 0:
		node.rotation.z = PI / 2.0
	else:
		node.rotation.x = PI / 2.0
	add_child(node)
