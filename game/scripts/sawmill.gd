class_name Sawmill
extends Building
## Die rote Sägehütte: Stämme links rein, Bretter rechts raus. Zeigt nur an und nimmt E entgegen.
## Was drin liegt und wie gesägt wird, steht in GameState.buildings und FactorySim.

const RED := Color(0.62, 0.16, 0.15)
const WOOD := Color(0.6, 0.42, 0.23)
const PLANK := Color(0.85, 0.68, 0.42)
const STEEL := Color(0.55, 0.58, 0.62)
const DARK := Color(0.15, 0.16, 0.18)
const SNOW := Color(0.96, 0.97, 0.99)
## Größe des Bau-Umrisses.
const OUTLINE := Vector3(12.0, 5.2, 5.4)
const PILE_LOGS := 9
const PILE_BOARDS := 8

var _logs: Array[MeshInstance3D] = []
var _boards: Array[MeshInstance3D] = []
var _belt_log: MeshInstance3D
## Zusätzliche Schornsteine, einer je Ausbaustufe. So sieht man dem Sägewerk die Stufe an.
var _chimneys: Array[MeshInstance3D] = []


func _build() -> void:
	build_model(self)
	_add_collision(Vector3(5.0, 3.2, 4.0))
	_build_piles()
	# Vorn auf dem First, größer als an den anderen, weil sie am weitesten weg ist.
	_add_lamp(Vector3(0.0, 4.95, 1.9), 1.5)
	GameState.building_worked.connect(_on_worked)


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


## Die Hütte mit ihren Förderbändern, davor die Stapel mit Stämmen und Brettern.
func footprint() -> Array[Vector3]:
	return [
		Vector3(-4.2, 0.0, 1.9), Vector3(0.0, 0.0, 2.9), Vector3(4.2, 0.0, 1.9),
		Vector3(-4.4, 2.6, 1.4), Vector3(4.4, 2.6, 1.4),
	]


func _hint() -> String:
	var building := GameState.buildings[index]
	if GameState.carrying > 0 or (_vehicle_parked() and GameState.vehicle_load > 0):
		return "HUD_HINT_DELIVER"
	if building["output"] > 0:
		return "HUD_HINT_TAKE"
	return "HUD_HINT_SAWMILL_WORKING" if building["input"] > 0 else "HUD_HINT_SAWMILL_EMPTY"


func _refresh() -> void:
	if not _is_current():
		return
	var building := GameState.buildings[index]
	var recipe: Dictionary = Balance.BUILDINGS[building["type"]]
	var shown := ceili(float(building["input"]) / recipe["input_storage"] * _logs.size())
	var kinds: Array[String] = []
	if shown > 0:
		kinds = Wood.lineup(building, "input", ceili(float(building["input"]) / shown))
		# Auf dem Band liegt, was als Nächstes gesägt wird.
		_belt_log.material_override = LowPoly.bark_material(Wood.lineup(building, "input")[-1])
	LowPoly.show_logs(_logs, kinds)
	_show_share(_boards, building["output"], recipe["output_storage"])
	_belt_log.visible = building["input"] > 0
	for i in _chimneys.size():
		_chimneys[i].visible = i < building["level"]


## Zeigt so viele Teile eines Stapels, wie dem Füllstand entspricht. Ab dem ersten Stück eines.
func _show_share(pile: Array[MeshInstance3D], amount: int, storage: int) -> void:
	var shown := ceili(float(amount) / storage * pile.size())
	for i in pile.size():
		pile[i].visible = i < shown


func _on_worked(worked: int) -> void:
	if worked != index:
		return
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
	for x: float in [0.4, -0.8, -2.0]:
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
