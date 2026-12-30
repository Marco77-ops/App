class_name Building
extends StaticBody3D
## Was alle Gebäude gemeinsam haben: Nähe des Spielers, Hinweis unten im Bild, Taste E und der
## Rückewagen, der daneben parkt. Modell, Hinweis und Wirkung von E kommen aus den Skripten der einzelnen Gebäude,
## zum Beispiel sawmill.gd oder elf_hut.gd.
## Der Zustand steht in GameState.buildings, hier wird nur angezeigt.

const REACH := 7.0
## So viel weiter weg darf der Rückewagen parken, damit E von ihm ab- und auf ihn auflädt.
const VEHICLE_EXTRA := 4.0
## So weit darf das Gebäude neben der Blickrichtung liegen (Kosinus des Winkels).
const FACING := 0.35

## Nummer dieses Gebäudes in GameState.buildings.
var index := -1

var _player: Player
var _near := false
## Was hier steht, wie es in GameState.buildings heißt.
var _type := ""


func _ready() -> void:
	add_to_group("building")
	_player = get_tree().get_first_node_in_group("player")
	if index >= 0 and index < GameState.buildings.size():
		_type = GameState.buildings[index]["type"]
	_build()
	_clear_ground()
	GameState.changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	if _near:
		GameState.building_hint = ""


func _physics_process(_delta: float) -> void:
	var near := _is_current() and _player_in_reach()
	if near:
		GameState.building_hint = _hint()
	elif _near:
		GameState.building_hint = ""
	_near = near


func _unhandled_input(event: InputEvent) -> void:
	if _near and not GameState.menu_open and event.is_action_pressed("interact"):
		interact()
		get_viewport().set_input_as_handled()


## Ob unter dieser Nummer noch dieses Gebäude steht. Wird ein anderer Spielstand geladen, stehen dort schon dessen Gebäude,
## kurz bevor die Welt neu aufgebaut wird.
func _is_current() -> bool:
	return index >= 0 and index < GameState.buildings.size() and GameState.buildings[index]["type"] == _type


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


## Wo der Holz-LKW nicht durchkommt, ebenfalls als Kreise. Er braucht mehr Abstand als ein Elf. Die meisten Gebäude sind
## breiter als tief, deshalb drei Kreise nebeneinander.
func bulk() -> Array[Vector3]:
	return [Vector3(-4.0, 0.0, 3.2), Vector3(0.0, 0.0, 3.2), Vector3(4.0, 0.0, 3.2)]


## Die Fläche (x und z vom Gebäude aus), auf der keine Felsen und Baumstümpfe bleiben. Nur für Gebäude, die offen sind
## oder einen Hof haben, in den übrigen sieht man sie nicht.
func ground() -> Rect2:
	return Rect2()


func _clear_ground() -> void:
	var area := ground()
	if not area.has_area():
		return
	for group: String in ["stump", "rock"]:
		for thing: Node3D in get_tree().get_nodes_in_group(group):
			var spot := to_local(thing.global_position)
			if area.has_point(Vector2(spot.x, spot.z)):
				# Wer gerade einen Weg sucht, soll ihn schon nicht mehr finden.
				thing.remove_from_group(group)
				thing.queue_free()


## Was E am Gebäude tut. Überschreibt jedes Gebäude.
func interact() -> void:
	pass


## Textschlüssel des Hinweises, solange der Spieler davorsteht. Überschreibt jedes Gebäude.
func _hint() -> String:
	return ""


## So nah muss der Spieler stehen. Kleine Dinge wie ein Schild überschreiben das.
func _reach() -> float:
	return REACH


## Ob E gerade diesem Gebäude gilt. Stehen mehrere in Reichweite, ist es das nächste. Parkt ein
## Fahrzeug daneben, gilt E dem, was der Spieler genauer ansieht. Sonst käme man nach dem
## Beladen nicht mehr hinein, weil das Gebäude die Taste immer zuerst bekäme.
func _player_in_reach() -> bool:
	if not is_reachable():
		return false
	for other: Building in get_tree().get_nodes_in_group("building"):
		if other != self and other.is_reachable() and other._distance() < _distance():
			return false
	var vehicle := Drivable.near
	return vehicle == null or _facing(global_position) >= _facing(vehicle.global_position)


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
			and vehicle.global_position.distance_to(global_position) < _reach() + VEHICLE_EXTRA


## Signalsäule, die zeigt, ob es hier läuft, wartet oder steht (docs/specs/uebersicht.md).
func _add_lamp(at: Vector3, size := 1.0) -> void:
	var lamp := SignalLamp.new()
	lamp.position = at
	lamp.scale = Vector3.ONE * size
	lamp.state_of = _lamp_state
	add_child(lamp)


func _lamp_state() -> FlowStatus.State:
	if not _is_current():
		return FlowStatus.State.WAITS
	var building := GameState.buildings[index]
	return FlowStatus.building_state(building, FlowStatus.is_emptied(building, GameState.truck))


func _add_collision(size: Vector3, at := Vector3.ZERO) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at + Vector3(0.0, size.y / 2.0, 0.0)
	add_child(collision)
	return collision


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
