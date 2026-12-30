extends Node3D
## Zeigt, was der Spieler trägt: mit bloßen Händen ein Stapel im Arm,
## mit Schlitten ein Schlitten, den er wie an einem Seil hinter sich herzieht.
## Der Schlitten lässt sich abstellen und wieder nehmen (docs/specs/schlitten.md).

const SLED_RED := Color(0.7, 0.13, 0.16)
const SLED_WOOD := Color(0.48, 0.32, 0.19)
## Mehr Stämme als das werden nicht einzeln gezeichnet.
const MAX_VISIBLE_ON_SLED := 15
const LOGS_PER_ROW := 3
const LOG_ROW_HEIGHT := 0.4
## Auf dem Schlitten ist Platz für drei gezeigte Möbel, jedes steht für bis zu fünf.
const FURNITURE_ON_SLED := 3
const FURNITURE_PER_PIECE := 5
const FURNITURE_SIZE := 0.7
## Abstand, in dem der Schlitten hinter dem Spieler herläuft.
const ROPE_LENGTH := 2.2
const MIN_DISTANCE := 1.3
## Ist der Schlitten weiter weg als das, springt er hinter den Spieler (zum Beispiel nach dem Laden).
const SNAP_DISTANCE := 7.0
## So nah muss man am abgestellten Schlitten stehen, um ihn wieder zu nehmen. Etwas mehr als
## das Seil, damit das direkt nach dem Abstellen geht.
const SLED_REACH := 3.0

var _hands: Node3D
var _hand_logs: Node3D
var _sled: Node3D
var _sled_logs: Node3D
var _log_mesh: CylinderMesh
## Das Möbelstück im Arm und die auf dem Schlitten.
var _hand_furniture: Array[MultiMeshInstance3D] = []
var _sled_furniture: Array[MultiMeshInstance3D] = []
## Was zuletzt gezeigt wurde. Nur wenn sich daran etwas ändert, wird neu aufgebaut.
var _shown: Array = []


func _ready() -> void:
	_log_mesh = CylinderMesh.new()
	_log_mesh.top_radius = 0.2
	_log_mesh.bottom_radius = 0.22
	_log_mesh.height = 1.5
	_log_mesh.radial_segments = 6
	_log_mesh.rings = 1

	# Der Stapel im Arm hängt an der Kamera, damit er im Bild bleibt.
	_hands = Node3D.new()
	_hands.position = Vector3(-0.38, -0.42, -0.75)
	_hands.rotation.y = 0.5
	_hands.scale = Vector3.ONE * 0.4
	_hand_logs = Node3D.new()
	_hands.add_child(_hand_logs)
	_hand_furniture.append(FurnitureModel.add_place(_hands, Vector3(0.0, -0.45, 0.0), -0.35))
	get_parent().get_node("Camera").add_child.call_deferred(_hands)

	# Der Schlitten bewegt sich unabhängig vom Spieler und folgt ihm in _physics_process.
	_sled = Node3D.new()
	_sled.top_level = true
	add_child(_sled)
	_sled.add_child(_box(Vector3(0.06, 0.1, 1.9), Vector3(-0.4, 0.05, 0.0), SLED_RED))
	_sled.add_child(_box(Vector3(0.06, 0.1, 1.9), Vector3(0.4, 0.05, 0.0), SLED_RED))
	_sled.add_child(_box(Vector3(0.95, 0.05, 1.6), Vector3(0.0, 0.2, 0.0), SLED_WOOD))
	_sled_logs = Node3D.new()
	_sled_logs.position.y = 0.44
	_sled.add_child(_sled_logs)
	for i in FURNITURE_ON_SLED:
		_sled_furniture.append(FurnitureModel.add_place(_sled, Vector3(0.0, 0.0, -0.55 + i * 0.55)))

	GameState.changed.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sled") and not GameState.menu_open and not GameState.driving:
		toggle_sled()


## Was die Schlitten-Taste tut: abstellen oder, wenn man danebensteht, wieder nehmen.
func toggle_sled() -> void:
	if not GameState.has_sled():
		return
	if not GameState.sled_parked:
		if GameState.park_sled(_sled.global_position, _sled.rotation.y):
			Sfx.play(&"thud", -14.0, 0.2)
	elif not GameState.near_sled:
		GameState.toast.emit(tr("TOAST_SLED_FAR"))
	elif GameState.take_sled():
		Sfx.play(&"thud", -14.0, 0.2)


func _refresh() -> void:
	var level := GameState.carry_level
	var has_sled := GameState.has_sled()
	var parked := has_sled and GameState.sled_parked
	var carried := Wood.lineup(GameState, "carrying")
	var on_sled: Array[String] = []
	if has_sled:
		on_sled = Wood.lineup(GameState, "sled_load") if parked else carried
	var in_hands: Array[String] = []
	if not has_sled or parked:
		in_hands = carried
	# Im Rückewagen ist der gezogene Schlitten weg, ein abgestellter bleibt in der Welt stehen.
	var show_sled := has_sled and (parked or not GameState.driving)
	var in_arm := Wood.lineup(GameState, "carrying_furniture")
	var furniture_on_sled: Array[String] = []
	if has_sled:
		furniture_on_sled = Wood.lineup(GameState, "sled_furniture" if parked else "carrying_furniture", FURNITURE_PER_PIECE)
		if not parked:
			in_arm.clear()
	var state: Array = [level, on_sled, in_hands, in_arm, furniture_on_sled, parked, show_sled, GameState.sled_position, GameState.sled_rotation]
	if state == _shown:
		return
	_shown = state

	if parked:
		_sled.global_position = GameState.sled_position
		_sled.rotation.y = GameState.sled_rotation
	elif show_sled and not _sled.visible:
		_place_sled(global_basis.z * ROPE_LENGTH)
	_sled.visible = show_sled
	_sled.scale = Vector3.ONE * (1.0 if level <= 1 else 1.4)
	_fill(_hand_logs, in_hands, true)
	_fill(_sled_logs, on_sled.slice(-MAX_VISIBLE_ON_SLED), false)
	FurnitureModel.show_at(_hand_furniture, in_arm)
	FurnitureModel.show_at(_sled_furniture, furniture_on_sled, FURNITURE_SIZE)
	var rows := ceili(float(mini(on_sled.size(), MAX_VISIBLE_ON_SLED)) / LOGS_PER_ROW)
	for place in _sled_furniture:
		place.position.y = 0.23 + rows * LOG_ROW_HEIGHT


func _physics_process(_delta: float) -> void:
	if not _sled.visible:
		GameState.near_sled = false
		return
	var offset := _sled.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if GameState.sled_parked:
		GameState.near_sled = distance <= SLED_REACH and not GameState.driving and not GameState.menu_open
	elif distance > SNAP_DISTANCE or distance < 0.01:
		_place_sled(global_basis.z * ROPE_LENGTH)
	elif distance > ROPE_LENGTH:
		_place_sled(offset / distance * ROPE_LENGTH)
	elif distance < MIN_DISTANCE:
		_place_sled(offset / distance * MIN_DISTANCE)


## Stellt den Schlitten im Abstand offset zum Spieler auf den Boden, die Kufen zum Spieler gerichtet.
func _place_sled(offset: Vector3) -> void:
	_sled.global_position = Vector3(global_position.x + offset.x, 0.0, global_position.z + offset.z)
	_sled.rotation.y = atan2(offset.x, offset.z)


## Legt je Eintrag einen Stamm dieser Art als Stapel in den Halter. across: quer zur Blickrichtung (im Arm)
## oder längs (auf dem Schlitten).
func _fill(holder: Node3D, kinds: Array[String], across: bool) -> void:
	for child in holder.get_children():
		child.queue_free()
	for i in kinds.size():
		var log_mesh := MeshInstance3D.new()
		log_mesh.mesh = _log_mesh
		log_mesh.material_override = LowPoly.bark_material(kinds[i])
		if across:
			log_mesh.rotation.z = PI / 2.0
			log_mesh.position = Vector3(0.0, i * 0.42, 0.0)
		else:
			log_mesh.rotation.x = PI / 2.0
			var row := i / LOGS_PER_ROW
			var column := i % LOGS_PER_ROW
			log_mesh.position = Vector3((column - 1) * 0.3, row * LOG_ROW_HEIGHT, 0.0)
		holder.add_child(log_mesh)


func _box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	return instance


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
