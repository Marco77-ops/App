class_name HouseWorks
extends Building
## Das Fertighaus-Werk (P5-01, docs/specs/schreinerei.md): hinten die Halle, davor der Hof unter dem Portalkran, auf dem
## das Haus wächst. Eine Tafel zeigt, was noch fehlt. Zeigt nur an und nimmt E entgegen. Was E tut, steht in GoodsModel,
## wie gebaut wird, in HouseSim.

const RED := Color(0.62, 0.16, 0.15)
const TRIM := Color(0.94, 0.9, 0.84)
const DARK := Color(0.15, 0.16, 0.18)
const SNOW := Color(0.96, 0.97, 0.99)
const YELLOW := Color(0.93, 0.74, 0.31)
const STEEL := Color(0.55, 0.58, 0.62)
const PANEL := Color(0.09, 0.13, 0.17)
const TEXT := Color(0.95, 0.95, 0.92)
const KEPT_TEXT := Color(1.0, 0.82, 0.4)
const OUTLINE := Vector3(12.4, 7.2, 16.0)
const OUTLINE_CENTER := Vector3(0.0, 3.6, 1.0)
## Mitte der Halle und des Hofs, vom Gebäude aus gesehen.
const HALL := Vector3(0.0, 0.0, -3.4)
const YARD := Vector3(0.0, 0.0, 3.8)
const HALL_SIZE := Vector3(11.0, 4.8, 5.8)
const GABLE := 2.3
const CRANE_HEIGHT := 6.3
const HOOK_HEIGHT := 4.9
const SIGN_AT := Vector3(4.9, 1.75, 7.0)
const SIGN_SIZE := Vector3(1.9, 1.75, 0.1)
const PILE_AT := Vector3(-6.0, 0.0, 4.2)
const PILE_BOARDS := 20
const FURNITURE_AT := Vector3(5.9, 0.0, 1.2)
const ELF_AT := Vector3(-3.3, 0.0, 6.4)
const HAMMER_SECONDS := 0.9

var _house: HouseModel
var _loader: LowLoader
var _hook: Node3D
var _boards: Array[MeshInstance3D] = []
var _furniture: Array[MultiMeshInstance3D] = []
var _bars := {}
var _note: Label3D
var _elf: ElfView
var _yard_shape: CollisionShape3D
var _hook_time := 0.0
## Der gezeigte Stand der Abholung, von 0 bis 1. Er läuft zwischen zwei Takten weiter, sonst ruckelte der Tieflader.
var _time := 0.0


func _build() -> void:
	build_model(self)
	_add_collision(HALL_SIZE + Vector3(0.0, 1.0, 0.2), HALL)
	for x: float in [-4.6, 4.6]:
		_add_collision(Vector3(0.5, 5.0, 3.6), YARD + Vector3(x, 0.0, 0.0))
	_yard_shape = _add_collision(Vector3(HouseModel.SIZE.x, 3.0, HouseModel.SIZE.z), YARD)
	_yard_shape.disabled = true
	_house = HouseModel.new()
	_house.position = YARD
	add_child(_house)
	_loader = LowLoader.new()
	_loader.visible = false
	add_child(_loader)
	_hook = Node3D.new()
	_hook.position = YARD + Vector3(0.0, HOOK_HEIGHT, 0.0)
	add_child(_hook)
	_box(_hook, Vector3(0.05, CRANE_HEIGHT - HOOK_HEIGHT, 0.05), Vector3(0.0, (CRANE_HEIGHT - HOOK_HEIGHT) / 2.0, 0.0), STEEL)
	_box(_hook, Vector3(0.3, 0.3, 0.3), Vector3.ZERO, DARK)
	for i in PILE_BOARDS:
		@warning_ignore("integer_division")
		var at := PILE_AT + Vector3(-0.6 if i % 2 == 0 else 0.6, 0.08 + i / 2 * 0.14, 0.0)
		_boards.append(_box(self, Vector3(1.1, 0.12, 2.4), at, SNOW))
	for i: int in Balance.BUILDINGS[HouseSim.WORKS]["furniture_storage"]:
		@warning_ignore("integer_division")
		var at := FURNITURE_AT + Vector3(i % 2 * 1.3, 0.0, i / 2 * 1.2)
		_furniture.append(FurnitureModel.add_place(self, at, -0.2))
	_build_sign()
	_elf = ElfView.new()
	_elf.position = ELF_AT
	_elf.rotation.y = atan2(YARD.x - ELF_AT.x, YARD.z - ELF_AT.z)
	add_child(_elf)
	_add_lamp(HALL + Vector3(0.0, HALL_SIZE.y + GABLE + 0.2, HALL_SIZE.z / 2.0), 1.8)
	GameState.building_worked.connect(_on_worked)
	GameState.house_sold.connect(_on_sold)


func interact() -> void:
	if GoodsModel.run(index, _vehicle_parked()) > 0:
		Sfx.play(&"thud", -12.0, 0.2)


## Halle, Hof, die Beine des Krans, der Bretterstapel, die Möbel, die Tafel und der Elf.
func footprint() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for x: float in [-4.0, -1.3, 1.3, 4.0]:
		found.append(Vector3(x, HALL.z, 3.1))
	for x: float in [-1.2, 1.2]:
		found.append(Vector3(x, YARD.z, 2.1))
	for x: float in [-4.6, 4.6]:
		for z: float in [-1.4, 0.0, 1.4]:
			found.append(Vector3(x, YARD.z + z, 0.5))
	for z: float in [-0.7, 0.7]:
		found.append(Vector3(PILE_AT.x, PILE_AT.z + z, 1.4))
	for z: float in [0.0, 1.8, 3.6]:
		found.append(Vector3(FURNITURE_AT.x + 0.65, FURNITURE_AT.z + z, 1.3))
	found.append(Vector3(SIGN_AT.x, SIGN_AT.z, 0.5))
	found.append(Vector3(ELF_AT.x, ELF_AT.z, 0.4))
	return found


func bulk() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for x: float in [-4.0, 0.0, 4.0]:
		found.append(Vector3(x, HALL.z, 3.2))
		found.append(Vector3(x, YARD.z, 3.2))
	return found


## Halle, Hof und die Spur des Tiefladers.
func ground() -> Rect2:
	return Rect2(-8.0, -7.0, 16.0, 26.0)


func _reach() -> float:
	return 11.0


func _hint() -> String:
	return GoodsModel.hint(index, _vehicle_parked())


func _process(delta: float) -> void:
	if not _is_current():
		return
	var works := GameState.buildings[index]
	var busy := not GameState.in_main_menu and HouseSim.can_work(works)
	_elf.pose = ElfView.Pose.CHOP if busy else ElfView.Pose.STAND
	_elf.swing = fposmod(_elf.swing + delta / HAMMER_SECONDS, 1.0) if busy else 0.0
	_hook.position.x = sin(_hook_time * 0.8) * 1.6 if busy else lerpf(_hook.position.x, 0.0, minf(delta * 3.0, 1.0))
	if busy:
		_hook_time += delta
	_pick_up(works, delta)


func _physics_process(delta: float) -> void:
	super(delta)
	if not _is_current():
		return
	# Steht der Spieler gerade auf dem Boden des Hauses, wird es erst fest, wenn er draußen ist. Sonst steckte er darin.
	var solid: bool = GameState.buildings[index]["used"] > 0
	if _yard_shape.disabled == solid and not (solid and _player_on_yard()):
		_yard_shape.disabled = not solid


func _player_on_yard() -> bool:
	if _player == null:
		return false
	var spot := to_local(_player.global_position) - YARD
	return absf(spot.x) < HouseModel.SIZE.x / 2.0 + 0.6 and absf(spot.z) < HouseModel.SIZE.z / 2.0 + 0.6


## Ein fertiges Haus zum Verkauf: Der Kran hebt es an, der Tieflader fährt darunter und nimmt es mit.
func _pick_up(works: Dictionary, delta: float) -> void:
	var wait: float = Balance.BUILDINGS[HouseSim.WORKS]["sell_seconds"]
	var goal: float = works["waited"] / wait
	var before := _time
	_time = 0.0 if goal <= 0.0 else minf(move_toward(_time, goal, delta * 1.5 / wait), 1.0)
	var there := LowLoader.is_there(_time)
	if there != _loader.visible:
		_loader.visible = there
		_snow_cloud(LowLoader.shift(_time if there else before))
	var shift := LowLoader.shift(_time)
	var up := LowLoader.lift(_time)
	_loader.position = YARD + Vector3(0.0, 0.0, shift)
	_house.position = YARD + Vector3(0.0, up, shift if _time >= LowLoader.LOADED else 0.0)
	_hook.position.y = HOOK_HEIGHT + (up if _time < LowLoader.LOADED else 0.0)


func _snow_cloud(shift: float) -> void:
	for z: float in [0.0, 2.5, 5.0]:
		Fx.burst(global_transform * (YARD + Vector3(0.0, 0.8, shift + z)), Fx.SNOW_COLOR, 26, 5.0, 0.22)


func _refresh() -> void:
	if not _is_current():
		return
	var works := GameState.buildings[index]
	var recipe: Dictionary = Balance.BUILDINGS[HouseSim.WORKS]
	_house.show_progress(works["used"], works["fitted"])
	@warning_ignore("integer_division")
	LowPoly.show_boards(_boards, Wood.lineup(works, "input", recipe["input_storage"] / PILE_BOARDS))
	FurnitureModel.show_at(_furniture, Wood.lineup(works, "furniture"))
	for good: String in _bars:
		var have := HouseSim.shown(works, good)
		var text := tr("BUILDING_HOUSE_WORKS_BOARDS" if good == "boards" else "BUILDING_HOUSE_WORKS_FURNITURE")
		_bars[good].show_share(text % [have, HouseSim.total(good)], float(have) / HouseSim.total(good))
	_note.text = tr("BUILDING_HOUSE_WORKS_KEPT" if works["kept"] else "BUILDING_HOUSE_WORKS_SALE")
	_note.modulate = KEPT_TEXT if works["kept"] else TEXT


func _on_worked(worked: int) -> void:
	if worked != index or _player == null or _player.global_position.distance_to(global_position) > 30.0:
		return
	Fx.burst(global_transform * (YARD + Vector3(_hook.position.x, 1.5, 1.8)), Fx.CHIP_COLOR, 6, 2.0)
	Sfx.play_at(&"thud", global_transform * YARD, -18.0, 0.25)


func _on_sold(sold: int, _amount: int) -> void:
	if sold == index:
		_snow_cloud(LowLoader.WAY)
		_loader.visible = false


## Die Tafel vorn am Hof: Bretter und Möbel als Balken, darunter, was mit dem Haus passiert.
func _build_sign() -> void:
	var face := Node3D.new()
	face.position = SIGN_AT + Vector3(0.0, 0.0, SIGN_SIZE.z / 2.0)
	add_child(face)
	for entry: Array in [["boards", 0.3], ["furniture", -0.3]]:
		var bar := SignBar.new()
		bar.position.y = entry[1]
		face.add_child(bar)
		_bars[entry[0]] = bar
	_note = Label3D.new()
	_note.font_size = 52
	_note.outline_size = 0
	_note.pixel_size = 0.0036
	_note.position = Vector3(0.0, -0.62, 0.02)
	face.add_child(_note)


## Baut Halle, Kran und Tafel in den gegebenen Knoten. Der Bau-Umriss benutzt dasselbe Modell.
static func build_model(parent: Node3D) -> void:
	var front := HALL.z + HALL_SIZE.z / 2.0
	var blocks := Blocks.new()
	blocks.box(HALL_SIZE, HALL + Vector3(0.0, HALL_SIZE.y / 2.0, 0.0), RED)
	blocks.box(Vector3(6.1, 4.1, 0.1), Vector3(0.0, 2.05, front + 0.01), DARK)
	for side: float in [-1.0, 1.0]:
		blocks.box(Vector3(0.26, 4.2, 0.16), Vector3(side * 3.15, 2.1, front + 0.06), TRIM)
	blocks.box(Vector3(6.58, 0.28, 0.16), Vector3(0.0, 4.25, front + 0.08), TRIM)
	# Verschneites Dach auf dem roten Giebel.
	var tilt := atan2(GABLE, HALL_SIZE.x / 2.0)
	for side: float in [-1.0, 1.0]:
		blocks.box(Vector3(6.4, 0.28, HALL_SIZE.z + 0.9), HALL + Vector3(side * 2.95, HALL_SIZE.y + GABLE / 2.0 + 0.1, 0.0), SNOW,
				Vector3(0.0, 0.0, -side * tilt))
	# Das Schild mit dem Haus.
	blocks.box(Vector3(1.7, 1.3, 0.1), Vector3(0.0, 5.65, front + 0.05), TRIM)
	blocks.box(Vector3(0.75, 0.5, 0.05), Vector3(0.0, 5.4, front + 0.12), DARK)
	for side: float in [-1.0, 1.0]:
		blocks.box(Vector3(0.8, 0.12, 0.05), Vector3(side * 0.32, 5.82, front + 0.12), DARK, Vector3(0.0, 0.0, -side * 0.6))
	# Der Portalkran steht breitbeinig über dem Hof.
	for x: float in [-4.6, 4.6]:
		for z: float in [-1.5, 1.5]:
			blocks.beam(YARD + Vector3(x, 0.1, z), YARD + Vector3(x * 0.97, CRANE_HEIGHT - 0.1, z * 0.25), 0.24, YELLOW)
		blocks.box(Vector3(0.4, 0.3, 3.7), YARD + Vector3(x, 0.15, 0.0), DARK)
	blocks.box(Vector3(10.2, 0.5, 0.5), YARD + Vector3(0.0, CRANE_HEIGHT, 0.0), YELLOW)
	# Die Pfosten enden unter der Tafel, sonst verdecken sie die Schrift.
	for side: float in [-1.0, 1.0]:
		var post := SIGN_AT.y - SIGN_SIZE.y / 2.0
		blocks.box(Vector3(0.12, post, 0.12), Vector3(SIGN_AT.x + side * 0.75, post / 2.0, SIGN_AT.z), DARK)
	blocks.box(SIGN_SIZE, SIGN_AT, PANEL)
	blocks.add_to(parent)
	var gable := PrismMesh.new()
	gable.size = Vector3(HALL_SIZE.x, GABLE, HALL_SIZE.z)
	gable.material = _material(RED)
	var gable_node := MeshInstance3D.new()
	gable_node.mesh = gable
	gable_node.position = HALL + Vector3(0.0, HALL_SIZE.y + GABLE / 2.0, 0.0)
	parent.add_child(gable_node)
