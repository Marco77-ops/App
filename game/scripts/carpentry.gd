class_name Carpentry
extends Building
## Die Schreinerei (P5-01, docs/specs/schreinerei.md): vorn offen mit Werkbank, links die Bretter, rechts die fertigen
## Möbel. Zeigt nur an und nimmt E entgegen. Was E tut, steht in GoodsModel, wie gebaut wird, in FactorySim.

const RED := Color(0.62, 0.16, 0.15)
const TRIM := Color(0.94, 0.9, 0.84)
const DARK := Color(0.15, 0.16, 0.18)
const SNOW := Color(0.96, 0.97, 0.99)
const FLOOR := Color(0.54, 0.42, 0.28)
const BENCH := Color(0.73, 0.54, 0.32)
const OUTLINE := Vector3(12.4, 5.4, 6.0)
const BENCH_HEIGHT := 0.97
const PILE_BOARDS := 16
const PILE_AT := Vector3(-4.6, 0.0, 1.3)
## Ein gezeigtes Möbelstück steht für zwei fertige.
const FURNITURE_PER_PIECE := 2
const FURNITURE_SIZE := 0.95
const ELF_AT := Vector3(2.5, 0.0, 2.9)
const HAMMER_SECONDS := 0.9

var _boards: Array[MeshInstance3D] = []
var _finished: Array[MultiMeshInstance3D] = []
var _on_bench: Array[MultiMeshInstance3D] = []
var _elf: ElfView


func _build() -> void:
	build_model(self)
	_add_collision(Vector3(6.0, 3.2, 4.0))
	for i in PILE_BOARDS:
		@warning_ignore("integer_division")
		var at := PILE_AT + Vector3(-0.6 if i % 2 == 0 else 0.6, 0.08 + i / 2 * 0.14, 0.0)
		_boards.append(_box(self, Vector3(1.1, 0.12, 2.4), at, SNOW))
	@warning_ignore("integer_division")
	for i in Balance.BUILDINGS["carpentry"]["output_storage"] / FURNITURE_PER_PIECE:
		@warning_ignore("integer_division")
		_finished.append(FurnitureModel.add_place(self, Vector3(4.2 + i % 2 * 1.35, 0.0, 2.5 - i / 2 * 1.35), -0.2))
	_on_bench.append(FurnitureModel.add_place(self, Vector3(0.0, BENCH_HEIGHT, 0.4)))
	_elf = ElfView.new()
	_elf.position = ELF_AT
	add_child(_elf)
	_add_lamp(Vector3(0.0, 4.55, 0.6), 1.5)
	GameState.building_worked.connect(_on_worked)


func interact() -> void:
	if GoodsModel.run(index, _vehicle_parked()) > 0:
		Sfx.play(&"thud", -12.0, 0.2)


## Die Hütte, davor der Bretterstapel, die Möbel und der Elf.
func footprint() -> Array[Vector3]:
	return [
		Vector3(-1.6, 0.0, 2.3), Vector3(1.6, 0.0, 2.3), Vector3(PILE_AT.x, 0.7, 1.4), Vector3(PILE_AT.x, 2.0, 1.4),
		Vector3(4.9, 0.0, 1.5), Vector3(4.9, 2.0, 1.5), Vector3(ELF_AT.x, ELF_AT.z, 0.4),
	]


func ground() -> Rect2:
	return Rect2(-6.4, -2.6, 13.0, 6.4)


func _hint() -> String:
	return GoodsModel.hint(index, _vehicle_parked())


## Solange gearbeitet wird, hämmert der Elf an einem Brett.
func _process(delta: float) -> void:
	if not _is_current():
		return
	var works := not GameState.in_main_menu and FactorySim.can_work(GameState.buildings[index])
	_elf.pose = ElfView.Pose.CHOP if works else ElfView.Pose.STAND
	_elf.swing = fposmod(_elf.swing + delta / HAMMER_SECONDS, 1.0) if works else 0.0


func _refresh() -> void:
	if not _is_current():
		return
	var building := GameState.buildings[index]
	var recipe: Dictionary = Balance.BUILDINGS["carpentry"]
	@warning_ignore("integer_division")
	LowPoly.show_boards(_boards, Wood.lineup(building, "input", recipe["input_storage"] / PILE_BOARDS))
	FurnitureModel.show_at(_finished, Wood.lineup(building, "output", FURNITURE_PER_PIECE), FURNITURE_SIZE)
	var next: Array[String] = []
	if FactorySim.can_work(building):
		next.append(FactorySim.next_kind(building))
	FurnitureModel.show_at(_on_bench, next)


func _on_worked(worked: int) -> void:
	if worked != index:
		return
	Fx.burst(global_transform * Vector3(0.0, 1.4, 1.2), Fx.CHIP_COLOR, 12, 2.5)
	if _player != null and _player.global_position.distance_to(global_position) < 25.0:
		Sfx.play(&"thud", -14.0, 0.2)


## Baut die Schreinerei in den gegebenen Knoten. Der Bau-Umriss benutzt dasselbe Modell.
static func build_model(parent: Node3D) -> void:
	var blocks := Blocks.new()
	blocks.box(Vector3(6.0, 3.0, 0.2), Vector3(0.0, 1.5, -1.9), RED)
	for side: float in [-1.0, 1.0]:
		blocks.box(Vector3(0.2, 3.0, 3.6), Vector3(side * 2.9, 1.5, 0.0), RED)
		blocks.box(Vector3(1.4, 3.0, 0.2), Vector3(side * 2.3, 1.5, 1.9), RED)
		blocks.box(Vector3(0.2, 2.5, 0.14), Vector3(side * 1.65, 1.25, 2.02), TRIM)
	blocks.box(Vector3(3.2, 0.6, 0.2), Vector3(0.0, 2.7, 1.9), RED)
	blocks.box(Vector3(3.52, 0.22, 0.14), Vector3(0.0, 2.5, 2.04), TRIM)
	blocks.box(Vector3(5.8, 0.1, 3.8), Vector3(0.0, 0.05, 0.0), FLOOR)
	blocks.box(Vector3(0.5, 1.7, 0.5), Vector3(1.9, 4.2, -0.9), DARK)
	blocks.box(Vector3(2.6, 0.14, 1.1), Vector3(0.0, BENCH_HEIGHT - 0.07, 0.4), BENCH)
	for x: float in [-1.1, 1.1]:
		blocks.box(Vector3(0.16, 0.9, 0.8), Vector3(x, 0.45, 0.4), BENCH.darkened(0.25))
	# Das Schild mit dem Stuhl.
	blocks.box(Vector3(1.1, 1.1, 0.1), Vector3(-2.3, 2.1, 2.06), TRIM)
	blocks.box(Vector3(0.1, 0.8, 0.05), Vector3(-2.52, 2.12, 2.13), DARK)
	blocks.box(Vector3(0.52, 0.1, 0.05), Vector3(-2.31, 2.02, 2.13), DARK)
	blocks.box(Vector3(0.1, 0.36, 0.05), Vector3(-2.1, 1.88, 2.13), DARK)
	blocks.add_to(parent)
	# Der First liegt quer, damit man von vorn auf die verschneite Dachfläche schaut.
	var roof := PrismMesh.new()
	roof.size = Vector3(5.2, 1.6, 6.8)
	roof.material = _material(SNOW)
	var roof_node := MeshInstance3D.new()
	roof_node.mesh = roof
	roof_node.position = Vector3(0.0, 3.8, 0.0)
	roof_node.rotation.y = PI / 2.0
	parent.add_child(roof_node)
