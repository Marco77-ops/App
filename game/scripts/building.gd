class_name Building
extends StaticBody3D
## Was alle Gebäude gemeinsam haben: Nähe des Spielers, Hinweis unten im Bild, Taste E und der
## Rückewagen, der daneben parkt. Modell, Hinweis und Wirkung von E kommen aus sawmill.gd, storage.gd,
## elf_hut.gd, elf_flag.gd oder loading_spot.gd.
## Der Zustand steht in GameState.buildings, hier wird nur angezeigt.

const REACH := 7.0
## So nah muss der Rückewagen parken, damit E von ihm ab- und auf ihn auflädt.
const VEHICLE_REACH := 11.0
## So weit darf das Gebäude neben der Blickrichtung liegen (Kosinus des Winkels).
const FACING := 0.35

## Nummer dieses Gebäudes in GameState.buildings.
var index := -1

var _player: Player
var _near := false


func _ready() -> void:
	add_to_group("building")
	_player = get_tree().get_first_node_in_group("player")
	_build()
	GameState.changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	if _near:
		GameState.building_hint = ""


func _physics_process(_delta: float) -> void:
	var near := _player_in_reach()
	if near:
		GameState.building_hint = _hint()
	elif _near:
		GameState.building_hint = ""
	_near = near


func _unhandled_input(event: InputEvent) -> void:
	if _near and not GameState.menu_open and event.is_action_pressed("interact"):
		interact()
		get_viewport().set_input_as_handled()


## Baut Modell und Kollision auf. Überschreibt jedes Gebäude.
func _build() -> void:
	pass


## Zeigt den Zustand aus GameState an. Überschreibt jedes Gebäude.
func _refresh() -> void:
	pass


## Wo man nicht durchkommt, als Kreise vom Gebäude aus gesehen: x, z und Radius. Danach suchen die Elfen
## ihren Weg. Überschreibt jedes Gebäude.
func footprint() -> Array[Vector3]:
	return []


## Was E am Gebäude tut. Überschreibt jedes Gebäude.
func interact() -> void:
	pass


## Textschlüssel des Hinweises, solange der Spieler davorsteht. Überschreibt jedes Gebäude.
func _hint() -> String:
	return ""


## So nah muss der Spieler stehen. Kleine Dinge wie ein Schild überschreiben das.
func _reach() -> float:
	return REACH


## Ob E gerade diesem Gebäude gilt. Stehen mehrere in Reichweite, ist es das nächste. Parkt der
## Rückewagen daneben, gilt E dem, was der Spieler genauer ansieht. Sonst käme man nach dem
## Beladen nicht mehr hinein, weil das Gebäude die Taste immer zuerst bekäme.
func _player_in_reach() -> bool:
	if not is_reachable():
		return false
	for other: Building in get_tree().get_nodes_in_group("building"):
		if other != self and other.is_reachable() and other._distance() < _distance():
			return false
	var vehicle := _vehicle()
	return vehicle == null or not GameState.near_vehicle \
			or _facing(global_position) >= _facing(vehicle.global_position)


func is_reachable() -> bool:
	if _player == null or GameState.menu_open or GameState.driving or GameState.build_mode:
		return false
	return _distance() < _reach() and _facing(global_position) > FACING


func _distance() -> float:
	var offset := global_position - _player.global_position
	offset.y = 0.0
	return offset.length()


## 1 heißt, der Spieler schaut genau hin, 0 heißt, der Punkt liegt seitlich.
func _facing(at: Vector3) -> float:
	var offset := at - _player.global_position
	offset.y = 0.0
	return (-_player.global_basis.z).dot(offset.normalized())


func _vehicle() -> Node3D:
	return get_tree().get_first_node_in_group("vehicle")


func _vehicle_parked() -> bool:
	var vehicle := _vehicle()
	return vehicle != null and not GameState.driving \
			and vehicle.global_position.distance_to(global_position) < VEHICLE_REACH


## Signalsäule, die zeigt, ob es hier läuft, wartet oder steht (docs/specs/uebersicht.md).
func _add_lamp(at: Vector3, size := 1.0) -> void:
	var lamp := SignalLamp.new()
	lamp.position = at
	lamp.scale = Vector3.ONE * size
	lamp.state_of = _lamp_state
	add_child(lamp)


func _lamp_state() -> FlowStatus.State:
	if index < 0 or index >= GameState.buildings.size():
		return FlowStatus.State.WAITS
	return FlowStatus.building_state(GameState.buildings[index], GameState.has_truck())


func _add_collision(size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, size.y / 2.0, 0.0)
	add_child(collision)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


static func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node
