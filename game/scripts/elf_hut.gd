class_name ElfHut
extends Building
## Unterkunft für Elfen (P4-02, docs/specs/elfenhuette.md): kleine Blockhütte mit Schild und einem Baumstamm
## als Bank davor. E stellt einen Elf ein. Ist die Hütte voll, versetzt E die Fahne (elf_flag.gd). Die Elfen
## selbst bewegt elf_crew.gd. Wer nichts zu tun hat, steht vor der Hütte und sitzt in der Pause auf dem Stamm.

const LOG_WOOD := Color(0.6, 0.42, 0.23)
const DOOR := Color(0.36, 0.24, 0.12)
const DARK := Color(0.24, 0.17, 0.12)
const SNOW := Color(0.96, 0.97, 0.99)
const STONE := Color(0.5, 0.52, 0.56)
const WARM := Color(1.0, 0.8, 0.42)
const PANEL := Color(0.09, 0.13, 0.17)
const TEXT := Color(0.95, 0.95, 0.92)
const PAUSE_TEXT := Color(1.0, 0.55, 0.45)

## Größe der Hütte ohne Dach.
const CABIN := Vector3(4.0, 2.1, 3.2)
const WALL_LOGS := 6
const OUTLINE := Vector3(6.4, 3.8, 5.6)
const OUTLINE_CENTER := Vector3(0.6, 1.9, 0.9)
const BENCH_AT := Vector3(-0.3, 0.2, 2.5)
const BENCH_LENGTH := 3.6
const BENCH_RADIUS := 0.2
## Stehplätze liegen vor der Bank, Sitzplätze darauf.
const STAND_Z := 3.2
const PLACE_GAP := 0.85
const SIGN_AT := Vector3(2.9, 1.9, 2.3)
const SIGN_SIZE := Vector3(1.8, 0.9, 0.1)

var _counts: Array[Label3D] = []
var _notes: Array[Label3D] = []


func _build() -> void:
	_build_cabin()
	build_front(self)
	_build_bench_collision()
	for turn: float in [0.0, PI]:
		_build_sign_face(turn)
	_add_lamp(SIGN_AT + Vector3.UP * 0.45)
	var flag := ElfFlag.new()
	flag.index = index
	add_child(flag)
	var crew := ElfCrew.new()
	crew.hut = self
	add_child(crew)


## Das Haus selbst. Ein aufgestelltes Fertighaus (elf_house.gd) überschreibt das.
func _build_cabin() -> void:
	build_cabin(self)
	_add_collision(CABIN)


func interact() -> void:
	if Crew.free_places(GameState.buildings[index]) <= 0:
		GameState.build_requested.emit(Territory.build_type(index))
	elif not GameState.hire_elf(index):
		GameState.toast.emit(tr("TOAST_NO_MONEY"))


## Die Blockhütte, die Bank und der Pfosten des Schilds.
func footprint() -> Array[Vector3]:
	return [
		Vector3(-1.1, 0.0, 1.9), Vector3(1.1, 0.0, 1.9), Vector3(SIGN_AT.x, SIGN_AT.z, 0.3),
		Vector3(BENCH_AT.x - 1.5, BENCH_AT.z, 0.3), Vector3(BENCH_AT.x, BENCH_AT.z, 0.3),
		Vector3(BENCH_AT.x + 1.5, BENCH_AT.z, 0.3),
	]


## Wo der soundsovielte Elf steht, wenn er nichts zu tun hat. Leicht versetzt und verdreht, sonst stünden sie
## da wie beim Appell.
func stand_place(place: int) -> Transform3D:
	var spot := Vector3(_place_x(place), 0.0, STAND_Z + (0.18 if place % 2 == 0 else -0.12))
	return global_transform * Transform3D(Basis(Vector3.UP, (1.5 - place) * 0.22), spot)


## Wo er in der Pause auf dem Stamm sitzt.
func sit_place(place: int) -> Transform3D:
	var height := BENCH_AT.y + BENCH_RADIUS - ElfView.HIP + 0.06
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(_place_x(place), height, BENCH_AT.z))


static func _place_x(place: int) -> float:
	return BENCH_AT.x + (place - (Balance.BUILDINGS["elf_hut"]["places"] - 1) / 2.0) * PLACE_GAP


func _hint() -> String:
	if Crew.free_places(GameState.buildings[index]) <= 0:
		return "HUD_HINT_MOVE_FLAG"
	return tr("HUD_HINT_HIRE") % ShopModel.thousands(Balance.ELF["cost"])


func _lamp_state() -> FlowStatus.State:
	if not _is_current():
		return FlowStatus.State.WAITS
	return FlowStatus.hut_state(GameState.buildings[index], GameState.elves_paused,
			GameState.elf_status.get(index, {}))


func _refresh() -> void:
	if not _is_current():
		return
	var elves: int = GameState.buildings[index]["elves"]
	var paused := GameState.elves_paused and elves > 0
	for label in _counts:
		label.text = tr("BUILDING_ELF_HUT_SIGN") % [elves, Balance.BUILDINGS[GameState.buildings[index]["type"]]["places"]]
	for label in _notes:
		label.modulate = PAUSE_TEXT if paused else TEXT
		if paused:
			label.text = tr("BUILDING_ELF_HUT_PAUSE")
		elif elves == 0:
			label.text = tr("BUILDING_ELF_HUT_EMPTY")
		else:
			label.text = tr("BUILDING_ELF_HUT_WAGE") % roundi(Crew.wages(elves) * 60.0 / Balance.ELF["payday"])


func _build_bench_collision() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(BENCH_LENGTH, BENCH_RADIUS * 2.0, BENCH_RADIUS * 2.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = BENCH_AT
	add_child(collision)


## Das Schild ist von beiden Seiten lesbar, weil man die Hütte frei drehen kann.
func _build_sign_face(turn: float) -> void:
	var face := Node3D.new()
	face.position = SIGN_AT
	face.rotation.y = turn
	add_child(face)
	_counts.append(_label(face, 0.17, 64))
	_notes.append(_label(face, -0.2, 52))


static func _label(face: Node3D, height: float, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.font_size = font_size
	label.outline_size = 0
	label.pixel_size = 0.0036
	label.modulate = TEXT
	label.position = Vector3(0.0, height, 0.07)
	face.add_child(label)
	return label


## Baut Hütte, Bank und Schild in den gegebenen Knoten. Der Bau-Umriss benutzt dasselbe Modell.
static func build_model(parent: Node3D) -> void:
	build_cabin(parent)
	build_front(parent)


static func build_cabin(parent: Node3D) -> void:
	_box(parent, CABIN - Vector3(0.2, 0.0, 0.2), Vector3(0.0, CABIN.y / 2.0, 0.0), LOG_WOOD.darkened(0.35))
	var thick := CABIN.y / WALL_LOGS
	for i in WALL_LOGS:
		var height := (i + 0.5) * thick
		var color := LOG_WOOD if i % 2 == 0 else LOG_WOOD.darkened(0.1)
		for side: float in [-1.0, 1.0]:
			# Die Balken stehen an den Ecken über, wie bei einem echten Blockhaus.
			_lying(parent, thick / 2.0, CABIN.x + 0.5, Vector3(0.0, height, side * (CABIN.z / 2.0 - 0.1)), color, true)
			_lying(parent, thick / 2.0, CABIN.z + 0.5, Vector3(side * (CABIN.x / 2.0 - 0.1), height, 0.0), color, false)
	var roof := PrismMesh.new()
	roof.size = Vector3(CABIN.x + 1.0, 1.5, CABIN.z + 1.0)
	roof.material = _material(SNOW)
	var roof_node := MeshInstance3D.new()
	roof_node.mesh = roof
	roof_node.position = Vector3(0.0, CABIN.y + 0.75, 0.0)
	parent.add_child(roof_node)
	_box(parent, Vector3(0.5, 1.3, 0.5), Vector3(-1.1, CABIN.y + 1.0, -0.6), STONE)

	var front := CABIN.z / 2.0 + 0.1
	# Die Tür ist so groß wie ein Elf, daran sieht man, für wen die Hütte ist.
	_box(parent, Vector3(1.05, 1.5, 0.1), Vector3(-0.8, 0.75, front), DARK)
	_box(parent, Vector3(0.85, 1.38, 0.1), Vector3(-0.8, 0.69, front + 0.04), DOOR)
	_box(parent, Vector3(0.08, 0.08, 0.06), Vector3(-0.5, 0.7, front + 0.11), WARM)
	_box(parent, Vector3(1.05, 0.85, 0.1), Vector3(0.85, 1.2, front), DARK)
	var glass := _box(parent, Vector3(0.85, 0.65, 0.1), Vector3(0.85, 1.2, front + 0.04), WARM)
	(glass.mesh.surface_get_material(0) as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_box(parent, Vector3(0.06, 0.65, 0.04), Vector3(0.85, 1.2, front + 0.1), DARK)
	_box(parent, Vector3(0.85, 0.06, 0.04), Vector3(0.85, 1.2, front + 0.1), DARK)


## Die Bank und das Schild davor.
static func build_front(parent: Node3D) -> void:
	_lying(parent, BENCH_RADIUS, BENCH_LENGTH, BENCH_AT, LOG_WOOD.darkened(0.2), true)
	# Der Pfosten endet unter der Tafel, sonst verdeckt er die Schrift.
	var post := SIGN_AT.y - SIGN_SIZE.y / 2.0
	_box(parent, Vector3(0.14, post, 0.14), Vector3(SIGN_AT.x, post / 2.0, SIGN_AT.z), DARK)
	_box(parent, SIGN_SIZE, SIGN_AT, PANEL)


## Ein liegender Balken, entlang X oder entlang Z.
static func _lying(parent: Node3D, radius: float, length: float, at: Vector3, color: Color, along_x: bool) -> void:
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
	if along_x:
		node.rotation.z = PI / 2.0
	else:
		node.rotation.x = PI / 2.0
	parent.add_child(node)
