class_name Sawmill
extends StaticBody3D
## Die rote Sägehütte: Stämme links rein, Bretter rechts raus. Zeigt nur an und nimmt E entgegen.
## Was drin liegt und wie gesägt wird, steht in GameState.buildings und FactorySim.

const RED := Color(0.62, 0.16, 0.15)
const WOOD := Color(0.6, 0.42, 0.23)
const PLANK := Color(0.85, 0.68, 0.42)
const STEEL := Color(0.55, 0.58, 0.62)
const DARK := Color(0.15, 0.16, 0.18)
const SNOW := Color(0.96, 0.97, 0.99)
const REACH := 7.0
## So nah muss der Rückewagen parken, damit E von ihm ab- und auf ihn auflädt.
const VEHICLE_REACH := 11.0
const PILE_LOGS := 9
const PILE_BOARDS := 8

## Nummer dieses Gebäudes in GameState.buildings.
var index := -1

var _player: Player
var _near := false
var _logs: Array[MeshInstance3D] = []
var _boards: Array[MeshInstance3D] = []
var _belt_log: MeshInstance3D
## Zusätzliche Schornsteine, einer je Ausbaustufe. So sieht man dem Sägewerk die Stufe an.
var _chimneys: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group("building")
	_player = get_tree().get_first_node_in_group("player")
	build_model(self)
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.0, 3.2, 4.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.6, 0.0)
	add_child(collision)
	_build_piles()
	GameState.changed.connect(_refresh)
	GameState.building_worked.connect(_on_worked)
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


## Was E am Sägewerk tut: erst Stämme abgeben, sonst fertige Bretter mitnehmen.
## Parkt der Rückewagen daneben, wird auch von ihm ab- und auf ihn aufgeladen.
func interact() -> void:
	var with_vehicle := _vehicle_parked()
	var moved := GameState.deliver_logs(index)
	if with_vehicle:
		moved += GameState.deliver_logs(index, true)
	if moved == 0:
		moved = GameState.take_boards(index, with_vehicle)
	if moved > 0:
		Sfx.play(&"thud", -12.0, 0.2)


func _hint() -> String:
	var building := GameState.buildings[index]
	if GameState.carrying > 0 or (_vehicle_parked() and GameState.vehicle_load > 0):
		return "HUD_HINT_DELIVER"
	if building["output"] > 0:
		return "HUD_HINT_TAKE"
	return "HUD_HINT_SAWMILL_WORKING" if building["input"] > 0 else "HUD_HINT_SAWMILL_EMPTY"


func _player_in_reach() -> bool:
	if _player == null or GameState.menu_open or GameState.driving or GameState.build_mode:
		return false
	var offset := global_position - _player.global_position
	offset.y = 0.0
	return offset.length() < REACH and (-_player.global_basis.z).dot(offset.normalized()) > 0.35


func _vehicle_parked() -> bool:
	var vehicle: Node3D = get_tree().get_first_node_in_group("vehicle")
	return vehicle != null and not GameState.driving \
			and vehicle.global_position.distance_to(global_position) < VEHICLE_REACH


func _refresh() -> void:
	if index < 0 or index >= GameState.buildings.size():
		return
	var building := GameState.buildings[index]
	var recipe: Dictionary = Balance.BUILDINGS[building["type"]]
	_show_share(_logs, building["input"], recipe["input_storage"])
	_show_share(_boards, building["output"], recipe["output_storage"])
	_belt_log.visible = building["input"] > 0
	for i in _chimneys.size():
		_chimneys[i].visible = i < building["level"]


## Zeigt so viele Teile eines Stapels, wie dem Füllstand entspricht. Ab dem ersten Stück eines.
func _show_share(pile: Array[MeshInstance3D], amount: int, storage: int) -> void:
	var shown := ceili(float(amount) / storage * pile.size())
	for i in pile.size():
		pile[i].visible = i < shown


func _on_worked() -> void:
	Fx.burst(global_transform * Vector3(2.9, 1.1, 0.0), Fx.CHIP_COLOR, 6, 2.0)
	if _player != null and _player.global_position.distance_to(global_position) < 25.0:
		Sfx.play(&"hit_saw", -16.0, 0.15)


func _build_piles() -> void:
	_belt_log = _cylinder(self, 0.22, 2.4, Vector3(-4.4, 1.05, 0.0), WOOD)
	for i in PILE_LOGS:
		var row := 0 if i < 4 else (1 if i < 7 else 2)
		var column := i if i < 4 else (i - 4 if i < 7 else i - 7)
		var width := 4 - row
		_logs.append(_cylinder(self, 0.22, 2.6,
				Vector3(-4.4, 0.22 + row * 0.4, 2.6 + (column - (width - 1) / 2.0) * 0.46), WOOD))
	for x: float in [0.4, -0.8]:
		_chimneys.append(_box(self, Vector3(0.5, 1.6, 0.5), Vector3(x, 5.3, 0.0), DARK))
	for i in PILE_BOARDS:
		_boards.append(_box(self, Vector3(2.4, 0.12, 1.2), Vector3(4.4, 0.1 + i * 0.16, 2.6),
				PLANK if i % 2 == 0 else PLANK.darkened(0.12)))


## Baut die Hütte in den gegebenen Knoten. Der Bau-Umriss benutzt dasselbe Modell.
static func build_model(parent: Node3D) -> void:
	_box(parent, Vector3(5.0, 3.2, 4.0), Vector3(0.0, 1.6, 0.0), RED)
	var roof := PrismMesh.new()
	roof.size = Vector3(5.8, 1.8, 4.8)
	roof.material = _material(SNOW)
	var roof_node := MeshInstance3D.new()
	roof_node.mesh = roof
	roof_node.position = Vector3(0.0, 4.1, 0.0)
	parent.add_child(roof_node)
	_box(parent, Vector3(0.5, 1.6, 0.5), Vector3(1.6, 5.3, 0.0), DARK)
	# Öffnungen und Förderbänder: links kommen Stämme an, rechts fallen Bretter heraus.
	for side: float in [-1.0, 1.0]:
		_box(parent, Vector3(0.1, 1.5, 1.6), Vector3(side * 2.52, 1.0, 0.0), DARK)
		_box(parent, Vector3(3.4, 0.25, 1.1), Vector3(side * 4.2, 0.7, 0.0), STEEL)
		for x: float in [2.9, 5.6]:
			_box(parent, Vector3(0.18, 0.7, 0.9), Vector3(side * x, 0.35, 0.0), DARK)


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


## Ein liegender Stamm quer zur Hütte.
static func _cylinder(parent: Node3D, radius: float, length: float, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation.z = PI / 2.0
	parent.add_child(node)
	return node
