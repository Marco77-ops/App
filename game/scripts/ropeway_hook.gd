class_name RopewayHook
extends Node3D
## Ein Haken der Seilbahn mit seiner Ware (docs/specs/foerderstrecken.md). An beiden Enden wird sie hochgezogen und wieder
## heruntergelassen, dazwischen hängt sie über allen Köpfen. Schaut in Fahrtrichtung nach +Z.

const STEEL := Color(0.55, 0.58, 0.62)
const YELLOW := Color(0.93, 0.74, 0.31)
const CORD := Color(0.13, 0.14, 0.16)
const ROD := 1.0
## Länge der Schnüre unterwegs und wenn die Ware unten steht.
const CORDS := 0.95
const CORDS_LOW := 4.6
## Auf so vielen Metern Strecke wird die Ware gehoben oder gesenkt.
const LIFT_WAY := 3.5
const LOG_RADIUS := 0.2
const LOG_LENGTH := 2.6
## Drei Stämme liegen als Dreieck.
const LOG_SPOTS: Array[Vector2] = [Vector2(-0.21, 0.0), Vector2(0.21, 0.0), Vector2(0.0, 0.36)]
const BOARDS_PER_LAYER := 4

## Die Ladung aus RopewaySim, die hier hängt.
var item := {}

var _cords: Node3D
var _goods: Node3D
var _logs: Array[MeshInstance3D] = []
var _boards: Array[MeshInstance3D] = []
var _furniture: Array[MultiMeshInstance3D] = []

static var _frame: MultiMesh
static var _strings: MultiMesh
static var _log_mesh: CylinderMesh
static var _board_mesh: BoxMesh


func _ready() -> void:
	_make_meshes()
	Blocks.show_mesh(self, _frame)
	_cords = Blocks.show_mesh(self, _strings)
	_cords.position.y = -ROD
	_goods = Node3D.new()
	add_child(_goods)
	for spot in LOG_SPOTS:
		var piece := _add(_log_mesh, Vector3(spot.x, spot.y - LOG_RADIUS, 0.0))
		piece.rotation.x = PI / 2.0
		_logs.append(piece)
	for i: int in ceili(float(Balance.ROPEWAY["load"]["boards"]) / BOARDS_PER_LAYER):
		_boards.append(_add(_board_mesh, Vector3(0.0, -0.36 + i * 0.13, 0.0)))
	_furniture.append(FurnitureModel.add_place(_goods, Vector3(0.0, -1.1, 0.0), PI / 2.0))


## Zeigt genau das, was an diesem Haken hängt.
func show_item(shown: Dictionary) -> void:
	item = shown
	var kinds := Wood.lineup(item, "count")
	var nothing: Array[String] = []
	LowPoly.show_logs(_logs, kinds if item["good"] == "logs" else nothing)
	LowPoly.show_boards(_boards, Wood.lineup(item, "count", BOARDS_PER_LAYER) if item["good"] == "boards" else nothing)
	FurnitureModel.show_at(_furniture, kinds if item["good"] == "furniture" else nothing, 0.9)


## Lässt die Ware an den Enden der Strecke herunter. "at" sind die Meter seit dem Start, "end" ist die ganze Länge.
func lower(at: float, end: float) -> void:
	var up := smoothstep(0.0, LIFT_WAY, minf(at, end - at))
	var long := lerpf(CORDS_LOW, CORDS, up)
	_cords.scale.y = long
	_goods.position.y = -ROD - long


func _add(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	_goods.add_child(piece)
	return piece


static func _make_meshes() -> void:
	if _frame != null:
		return
	var frame := Blocks.new()
	frame.box(Vector3(0.08, ROD, 0.08), Vector3(0.0, -ROD / 2.0, 0.0), STEEL)
	frame.box(Vector3(0.1, 0.1, 1.5), Vector3(0.0, -ROD, 0.0), YELLOW)
	_frame = frame.mesh()
	var strings := Blocks.new()
	for z: float in [-0.65, 0.65]:
		strings.box(Vector3(0.04, 1.0, 0.04), Vector3(0.0, -0.5, z), CORD)
	_strings = strings.mesh()
	_log_mesh = CylinderMesh.new()
	_log_mesh.top_radius = LOG_RADIUS
	_log_mesh.bottom_radius = LOG_RADIUS
	_log_mesh.height = LOG_LENGTH
	_log_mesh.radial_segments = 8
	_log_mesh.rings = 1
	_board_mesh = BoxMesh.new()
	_board_mesh.size = Vector3(0.95, 0.11, 2.4)
