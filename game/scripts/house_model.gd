class_name HouseModel
extends Node3D
## Das kleine Fertighaus: Boden, Wände, Dach und zuletzt Tür, Fenster, Schornstein und Schnee. Jedes Brett und jedes
## Möbelstück aus HouseSim macht es ein Stück fertiger. Vorn ist +Z.

const SIZE := Vector3(4.8, 4.3, 3.8)
const FLOOR := 0.3
const WALL_HEIGHT := 2.35
const WALL_LAYERS := 7
const PLANKS_PER_SIDE := 12
## Traufe und First des Dachs, von der Mitte aus gesehen.
const EAVE := Vector2(2.75, 2.5)
const RIDGE := 4.1
const POST := Color(0.63, 0.48, 0.32)
const PLANK := Color(0.86, 0.75, 0.56)
const ROOF := Color(0.71, 0.25, 0.18)
const TRIM := Color(0.94, 0.9, 0.84)
const LIGHT := Color(0.98, 0.84, 0.48)
const CHIMNEY := Color(0.55, 0.33, 0.28)
const SNOW := Color(0.96, 0.97, 0.99)
## Wand und Tür je Aussehen, damit nicht alle eigenen Häuser gleich sind.
const LOOKS: Array[Dictionary] = [
	{"wall": Color("dcc193"), "door": Color("2f6b4a")},
	{"wall": Color("c29a6c"), "door": Color("9e2926")},
	{"wall": Color("ead9b8"), "door": Color("2d5f94")},
]

## Welches Aussehen aus LOOKS. Muss vor dem Einhängen feststehen.
var look := 0
var blocks: MultiMeshInstance3D

var _gable: MeshInstance3D
var _glass: MeshInstance3D

## So viele Klötze sind nach dem soundsovielten Stück zu sehen, für alle Häuser gleich.
static var _steps: Array[int] = []


func _init(wanted_look := 0) -> void:
	look = wanted_look % LOOKS.size()
	blocks = _collect(look).add_to(self)
	var gable := PrismMesh.new()
	gable.size = Vector3(4.4, 1.35, 3.4)
	gable.material = Building._material(LOOKS[look]["wall"])
	_gable = MeshInstance3D.new()
	_gable.mesh = gable
	_gable.position.y = FLOOR + WALL_HEIGHT + gable.size.y / 2.0
	add_child(_gable)
	_glass = Building._box(self, Vector3(1.35, 0.95, 0.08), Vector3(1.0, 1.81, 1.72), LIGHT)
	(_glass.mesh.surface_get_material(0) as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	show_progress(HouseSim.total("boards"), HouseSim.total("furniture"))


func show_progress(boards: int, furniture: int) -> void:
	blocks.multimesh.visible_instance_count = pieces(boards, furniture)
	_gable.visible = boards >= HouseSim.total("boards")
	_glass.visible = furniture >= HouseSim.total("furniture")


## Wie viele Klötze mit so vielen Brettern und Möbeln zu sehen sind.
static func pieces(boards: int, furniture: int) -> int:
	if _steps.is_empty():
		_collect(0)
	return _steps[clampi(boards + furniture, 0, _steps.size() - 1)]


## Alle Klötze in der Reihenfolge, in der sie dazukommen.
static func _collect(wanted_look: int) -> Blocks:
	var all := Blocks.new()
	var steps: Array[int] = [0]
	var parts: Array = Balance.BUILDINGS[HouseSim.WORKS]["stages"]
	var builders: Array[Callable] = [_floor, _wall.bind(LOOKS[wanted_look]["wall"]), _roof, _finish.bind(LOOKS[wanted_look]["door"])]
	for i in parts.size():
		for piece: int in parts[i]["count"]:
			# bind hängt seine Werte hinten an.
			builders[i].call(all, piece, parts[i]["count"])
			steps.append(all.count())
	_steps = steps
	return all


static func _floor(all: Blocks, piece: int, count: int) -> void:
	if piece == 0:
		for z: float in [-1.77, 0.0, 1.77]:
			all.box(Vector3(SIZE.x, 0.24, 0.25), Vector3(0.0, 0.12, z), POST)
		for side: float in [-1.0, 1.0]:
			all.box(Vector3(0.25, 0.24, SIZE.z - 0.1), Vector3(side * 2.27, 0.12, 0.0), POST)
	var width := SIZE.x / count
	all.box(Vector3(width - 0.03, 0.07, SIZE.z - 0.06), Vector3((piece + 0.5) * width - SIZE.x / 2.0, 0.27, 0.0),
			PLANK if piece % 2 == 0 else PLANK.darkened(0.08))


## Lage für Lage: erst hinten, dann beide Seiten, dann vorn mit den Lücken für Tür und Fenster.
static func _wall(all: Blocks, piece: int, _count: int, color: Color) -> void:
	if piece == 0:
		for x: float in [-2.2, 2.2]:
			for z: float in [-1.7, 1.7]:
				all.box(Vector3(0.22, WALL_HEIGHT, 0.22), Vector3(x, FLOOR + WALL_HEIGHT / 2.0, z), POST)
	@warning_ignore("integer_division")
	var layer := piece / 3
	var height := WALL_HEIGHT / WALL_LAYERS
	var y := FLOOR + (layer + 0.5) * height
	var shade := color if layer % 2 == 0 else color.darkened(0.06)
	match piece % 3:
		0:
			all.box(Vector3(4.3, height, 0.14), Vector3(0.0, y, -1.7), shade)
		1:
			for side: float in [-1.0, 1.0]:
				all.box(Vector3(0.14, height, 3.3), Vector3(side * 2.2, y, 0.0), shade)
		_:
			var parts: Array[Vector2] = [Vector2(-2.15, -1.8), Vector2(-0.8, 2.15)]
			if layer >= WALL_LAYERS - 1:
				parts = [Vector2(-2.15, 2.15)]
			elif layer >= 3:
				parts = [Vector2(-2.15, -1.8), Vector2(-0.8, 0.3), Vector2(1.7, 2.15)]
			for part in parts:
				all.box(Vector3(part.y - part.x, height, 0.14), Vector3((part.x + part.y) / 2.0, y, 1.7), shade)


## Erst die Sparren, dann die rechte Seite von unten nach oben, dann die linke.
static func _roof(all: Blocks, piece: int, _count: int) -> void:
	if piece == 0:
		for i in 6:
			var z := -1.75 + i * 0.7
			for side: float in [-1.0, 1.0]:
				all.beam(Vector3(side * EAVE.x * 0.95, EAVE.y, z), Vector3(0.0, RIDGE - 0.06, z), 0.13, POST)
		all.box(Vector3(0.14, 0.14, 3.9), Vector3(0.0, RIDGE - 0.06, 0.0), POST)
	var side := 1.0 if piece < PLANKS_PER_SIDE else -1.0
	var share := (piece % PLANKS_PER_SIDE + 0.5) / PLANKS_PER_SIDE
	_on_roof(all, side, share, Vector3(3.2 / PLANKS_PER_SIDE + 0.01, 0.1, 4.2), 0.1,
			ROOF if piece % 2 == 0 else ROOF.darkened(0.08))


## Was mit den vier Möbeln dazukommt: Tür, Fenster, Schornstein und am Schluss der Schnee.
static func _finish(all: Blocks, piece: int, _count: int, door: Color) -> void:
	match piece:
		0:
			all.box(Vector3(1.0, 1.98, 0.1), Vector3(-1.3, 1.29, 1.7), door)
			all.box(Vector3(0.08, 0.08, 0.08), Vector3(-0.95, 1.25, 1.78), LIGHT)
		1:
			for x: float in [0.28, 1.0, 1.72]:
				all.box(Vector3(0.08, 1.1, 0.1), Vector3(x, 1.81, 1.77), TRIM)
			for y: float in [1.28, 1.81, 2.34]:
				all.box(Vector3(1.52, 0.08, 0.1), Vector3(1.0, y, 1.77), TRIM)
		2:
			all.box(Vector3(0.45, 1.3, 0.45), Vector3(1.1, 3.95, -0.8), CHIMNEY)
		_:
			for side: float in [-1.0, 1.0]:
				_on_roof(all, side, 0.53, Vector3(2.8, 0.12, 4.05), 0.2, SNOW)
			all.box(Vector3(0.55, 0.1, 0.55), Vector3(1.1, 4.64, -0.8), SNOW)


## Etwas auf der Dachschräge: "share" ist der Weg von der Traufe zum First, "above" der Abstand zu den Sparren.
static func _on_roof(all: Blocks, side: float, share: float, size: Vector3, above: float, color: Color) -> void:
	var tilt := atan2(RIDGE - EAVE.y, EAVE.x)
	var at := EAVE.lerp(Vector2(0.0, RIDGE), share) + Vector2(sin(tilt), cos(tilt)) * above
	all.box(size, Vector3(side * at.x, at.y, 0.0), color, Vector3(0.0, 0.0, -side * tilt))
