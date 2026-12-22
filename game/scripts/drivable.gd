class_name Drivable
extends CharacterBody3D
## Was alle Fahrzeuge gemeinsam haben, die der Spieler selbst fährt: einsteigen, Gas und Lenkung, Kamera, Motor,
## Schnee hinter den Rädern und der Hinweis unten im Bild. Modell und Arbeit kommen aus vehicle.gd (Rückewagen),
## harvester.gd und skidder.gd. Vorn ist -Z.

const GREEN := Color(0.2, 0.45, 0.25)
const DARK := Color(0.13, 0.14, 0.16)
const YELLOW := Color(0.93, 0.74, 0.31)
const STEEL := Color(0.6, 0.64, 0.68)
const GLASS := Color(0.6, 0.8, 0.95, 0.22)
const GRAVITY := 20.0
## So weit darf das Fahrzeug neben der Blickrichtung liegen (Kosinus des Winkels).
const FACING := 0.35

## Das Fahrzeug, dem E gerade gilt, weil der Spieler davorsteht, und das, in dem er sitzt.
static var near: Drivable
static var driven: Drivable

var speed := 0.0

var _player: Player
var _camera: Camera3D
var _engine: AudioStreamPlayer
var _snow: CPUParticles3D


func _ready() -> void:
	add_to_group("drivable")
	_player = get_tree().get_first_node_in_group("player")
	_build_model()
	var size := _size()
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)

	_camera = Camera3D.new()
	_camera.position = _seat()
	_camera.fov = 75.0
	add_child(_camera)

	_engine = AudioStreamPlayer.new()
	_engine.stream = Sfx.engine_loop()
	_engine.volume_db = -18.0
	add_child(_engine)
	_build_snow_trail(size.z / 2.0 - 0.15)


func _exit_tree() -> void:
	if driven == self:
		driven = null
		GameState.driving = false
	if near == self:
		near = null
		GameState.near_vehicle = false


# --- Was jedes Fahrzeug selbst festlegt ---

## Fahrwerte: "speed", "reverse_speed", "acceleration", "brake" und "turn".
func _numbers() -> Dictionary:
	return {}


## Breite, Höhe und Länge für die Kollision.
func _size() -> Vector3:
	return Vector3.ONE


func _seat() -> Vector3:
	return Vector3.UP


func _exit_offset() -> Vector3:
	return Vector3(-2.1, 0.1, -1.0)


## So nah muss der Spieler stehen und dabei hinschauen.
func _reach() -> float:
	return 4.2


## So weit kann der Fahrer den Kopf zur Seite drehen.
func _look_limit() -> float:
	return 2.2


func _build_model() -> void:
	pass


## Arbeitet einen Schritt weiter: Kran, Greifer, Elf am Steuer.
func _work(_delta: float) -> void:
	pass


## Solange das wahr ist, bleibt das Fahrzeug stehen.
func _is_busy() -> bool:
	return false


## Ob gerade ein Elf fährt. Dann bewegt _work() das Fahrzeug.
func _drives_itself() -> bool:
	return false


## Hinweis unten im Bild, solange der Spieler davorsteht oder fährt: Textschlüssel oder fertiger Text.
func hint() -> String:
	return "HUD_HINT_DRIVE" if is_driven() else "HUD_HINT_ENTER"


# --- Bedienung ---

func is_driven() -> bool:
	return driven == self and GameState.driving


func _unhandled_input(event: InputEvent) -> void:
	if GameState.menu_open:
		return
	# Steht unten der Hinweis eines Gebäudes, gehört E dem Gebäude (building.gd).
	if event.is_action_pressed("interact") and (is_driven() or _is_meant()):
		interact()
		get_viewport().set_input_as_handled()
	elif is_driven() and event is InputEventMouseMotion \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := Player.MOUSE_SENSITIVITY * Settings.mouse_sensitivity
		_camera.rotation.y = clampf(_camera.rotation.y - event.relative.x * sensitivity, -_look_limit(), _look_limit())
		_camera.rotation.x = clampf(_camera.rotation.x - event.relative.y * sensitivity, -0.7, 0.6)


## Ob Tasten gerade diesem Fahrzeug gelten, während der Spieler davorsteht.
func _is_meant() -> bool:
	return near == self and GameState.near_vehicle and GameState.building_hint == ""


## Was E am Fahrzeug tut.
func interact() -> void:
	if is_driven():
		leave()
	else:
		enter()


func enter() -> void:
	driven = self
	GameState.driving = true
	GameState.near_vehicle = false
	near = null
	_player.set_driving(true)
	_camera.rotation = Vector3.ZERO
	_camera.make_current()
	_engine.play()
	GameState.changed.emit()


func leave() -> void:
	driven = null
	GameState.driving = false
	_engine.stop()
	speed = 0.0
	velocity = Vector3.ZERO
	_player.global_position = global_transform * _exit_offset()
	_player.rotation.y = rotation.y
	_player.set_driving(false)
	GameState.changed.emit()


func _physics_process(delta: float) -> void:
	var mine := is_driven()
	if not _drives_itself():
		var gas := 0.0
		var steer := 0.0
		if mine and not GameState.menu_open and not _is_busy():
			gas = Input.get_axis("move_back", "move_forward")
			steer = Input.get_axis("move_right", "move_left")
		_drive(gas, steer, delta)
	_engine.pitch_scale = 0.7 + absf(speed) / float(_numbers()["speed"]) * 0.9
	_snow.emitting = absf(speed) > 2.0
	_work(delta)

	if mine:
		# Der Spieler fährt unsichtbar mit, damit Schnee und Spielstand seinen Ort kennen.
		_player.global_position = global_position + Vector3.UP * 0.1
		if not _camera.current and not GameState.in_main_menu:
			_camera.make_current()
	_update_near()


func _drive(gas: float, steer: float, delta: float) -> void:
	var numbers := _numbers()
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


## Stehen mehrere Fahrzeuge beieinander, gilt E dem, das der Spieler am genauesten ansieht.
func _update_near() -> void:
	var facing := _facing()
	var mine := facing > FACING
	if mine:
		for other: Drivable in get_tree().get_nodes_in_group("drivable"):
			if other != self and other._facing() > facing:
				mine = false
				break
	if mine:
		near = self
		GameState.near_vehicle = true
	elif near == self:
		near = null
		GameState.near_vehicle = false


## Wie genau der Spieler das Fahrzeug ansieht: 1 heißt genau, 0 seitlich. Außer Reichweite ist es immer -1.
func _facing() -> float:
	if _player == null or GameState.menu_open or GameState.driving:
		return -1.0
	var offset := global_position - _player.global_position
	offset.y = 0.0
	if offset.length() > _reach():
		return -1.0
	return (-_player.global_basis.z).dot(offset.normalized())


# --- Bauteile ---

## Schnee, der hinter den Rädern aufstiebt und in der Welt liegen bleibt, während man weiterfährt.
func _build_snow_trail(back: float) -> void:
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
	_snow.position = Vector3(0.0, 0.25, back)
	_snow.emitting = false
	add_child(_snow)


static func _material(color: Color) -> StandardMaterial3D:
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


## Ein Balken zwischen zwei Punkten.
func _beam(from: Vector3, to: Vector3, thick: float, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var node := _box(Vector3(thick, thick, 1.0), Vector3.ZERO, color, parent)
	_span(node, from, to)
	return node


## Spannt einen einen Meter langen Balken zwischen zwei Punkte, für den Kran in jedem Bild neu.
static func _span(node: Node3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	if way.length() < 0.01:
		return
	var up := Vector3.UP if absf(way.normalized().y) < 0.99 else Vector3.RIGHT
	node.transform = Transform3D(Basis.looking_at(way, up).scaled_local(Vector3(1.0, 1.0, way.length())), (from + to) / 2.0)


## axis: 0 liegt quer (Rad), 2 liegt längs.
func _cylinder(radius: float, length: float, at: Vector3, color: Color, axis: int, parent: Node3D = null) -> MeshInstance3D:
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
	elif axis == 2:
		node.rotation.x = PI / 2.0
	(parent if parent != null else self).add_child(node)
	return node


## Ein Rad mit gelber Felge außen.
func _wheel(radius: float, width: float, at: Vector3) -> void:
	_cylinder(radius, width, at, DARK, 0)
	_cylinder(radius * 0.5, 0.06, at + Vector3(signf(at.x) * width / 2.0, 0.0, 0.0), YELLOW, 0)


## Kabine mit Scheiben ringsum, Pfosten und Dach. "at" ist die Mitte des Bodens.
func _cab(at: Vector3, size: Vector3) -> void:
	var low := size.y * 0.36
	_box(Vector3(size.x, low, size.z), at + Vector3(0.0, low / 2.0, 0.0), GREEN)
	var glass := size.y - low
	var middle := low + glass / 2.0
	for side: float in [-1.0, 1.0]:
		_box(Vector3(size.x - 0.1, glass, 0.04), at + Vector3(0.0, middle, side * size.z / 2.0), GLASS)
		_box(Vector3(0.04, glass, size.z - 0.1), at + Vector3(side * size.x / 2.0, middle, 0.0), GLASS)
		for end: float in [-1.0, 1.0]:
			_box(Vector3(0.09, glass, 0.09), at + Vector3(side * (size.x / 2.0 - 0.03), middle, end * (size.z / 2.0 - 0.03)), DARK)
	_box(Vector3(size.x + 0.16, 0.12, size.z + 0.16), at + Vector3(0.0, size.y + 0.05, 0.0), DARK)
	for side: float in [-1.0, 1.0]:
		var lamp := _box(Vector3(0.26, 0.14, 0.08), at + Vector3(side * 0.45, size.y + 0.06, -size.z / 2.0 - 0.1), Color(1.0, 0.94, 0.75))
		((lamp.mesh as BoxMesh).material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
