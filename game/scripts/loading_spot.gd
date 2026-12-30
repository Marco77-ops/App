class_name LoadingSpot
extends Building
## Der Ladeplatz des Holz-LKW: ein gelbes Schild und davor eine Fläche aus festgefahrenem Schnee
## (docs/specs/holz-lkw.md). E am Schild versetzt ihn. Ort und Ladung stehen in GameState.truck.

const YELLOW := Color(0.88, 0.66, 0.18)
const POST := Color(0.24, 0.17, 0.12)
const TEXT := Color(0.11, 0.11, 0.11)
const PACKED_SNOW := Color(0.74, 0.72, 0.7)
## Größe des Bau-Umrisses, in der Mitte zwischen Schild und Ladeplatz. Er liegt flach am Boden, damit
## das Schild beim Aussuchen lesbar bleibt.
const OUTLINE := Vector3(8.2, 0.2, 9.4)
const OUTLINE_CENTER := Vector3(0.0, 0.1, 4.0)
const BAY_RADIUS := 4.0
const PANEL_SIZE := Vector3(2.5, 0.95, 0.1)
const PANEL_HEIGHT := 2.1
## Näher als bei Gebäuden, damit E dem Polter daneben nicht in die Quere kommt.
const SIGN_REACH := 4.0

var _status: Array[Label3D] = []


func _build() -> void:
	_status = build_model(self)
	_add_collision(Vector3(0.3, 2.6, 0.3))


func footprint() -> Array[Vector3]:
	return [Vector3(0.0, 0.0, 1.0)]


## Das Schild gehört zum LKW und steht nicht in GameState.buildings.
func _is_current() -> bool:
	return GameState.has_truck()


func _reach() -> float:
	return SIGN_REACH


func interact() -> void:
	GameState.build_requested.emit(TruckSim.BUILD_TYPE)


func _hint() -> String:
	return "HUD_HINT_MOVE_LOADING"


func _refresh() -> void:
	if not GameState.has_truck():
		return
	position = GameState.truck["sign"]
	rotation.y = GameState.truck["turn"]
	for label in _status:
		label.text = status_text()


## Was der LKW gerade tut, in höchstens drei Wörtern.
static func status_text() -> String:
	var truck := GameState.truck
	if truck["driving"] or truck["stop"] != TruckSim.Stop.SIGN:
		return GameState.tr("BUILDING_LOADING_AWAY")
	if truck["logs"] == 0:
		return GameState.tr("BUILDING_LOADING_WAITING")
	return GameState.tr("BUILDING_LOADING_LOAD") % [truck["logs"], Balance.TRUCK["logs"]]


## Baut Schild und Fläche in den gegebenen Knoten. Gibt die zweite Zeile des Schilds zurück, von
## beiden Seiten je eine. Der Bau-Umriss benutzt dasselbe Modell.
static func build_model(parent: Node3D) -> Array[Label3D]:
	var ground := CylinderMesh.new()
	ground.top_radius = BAY_RADIUS
	ground.bottom_radius = BAY_RADIUS + 0.2
	ground.height = 0.04
	ground.radial_segments = 14
	ground.rings = 1
	ground.material = _material(PACKED_SNOW)
	var ground_node := MeshInstance3D.new()
	ground_node.mesh = ground
	ground_node.position = TruckSim.BAY_OFFSET + Vector3.UP * 0.02
	parent.add_child(ground_node)
	# Die Pfosten enden unter der Tafel, sonst verdecken sie die Schrift.
	var post_height := PANEL_HEIGHT - PANEL_SIZE.y / 2.0
	for side: float in [-0.85, 0.85]:
		_box(parent, Vector3(0.14, post_height, 0.14), Vector3(side, post_height / 2.0, 0.0), POST)
	_box(parent, PANEL_SIZE, Vector3(0.0, PANEL_HEIGHT, 0.0), YELLOW)
	var lines: Array[Label3D] = []
	for turn: float in [0.0, PI]:
		var face := Node3D.new()
		face.position = Vector3(0.0, PANEL_HEIGHT, 0.0)
		face.rotation.y = turn
		parent.add_child(face)
		_label(face, 0.2, 96).text = GameState.tr("BUILDING_LOADING")
		lines.append(_label(face, -0.22, 72))
	return lines


static func _label(face: Node3D, height: float, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.font_size = font_size
	label.outline_size = 0
	label.pixel_size = 0.0036
	label.modulate = TEXT
	label.position = Vector3(0.0, height, PANEL_SIZE.z / 2.0 + 0.02)
	face.add_child(label)
	return label
