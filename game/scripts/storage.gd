class_name Storage
extends Building
## Das Polter: ein Holzstapel mit festen Plätzen als Puffer zwischen Fällen und Abfahren
## (docs/specs/lager.md). Zeigt nur an und nimmt E entgegen. Was E tut, steht in StorageModel.

const WOOD_DARK := Color(0.24, 0.17, 0.12)
const PANEL := Color(0.09, 0.13, 0.17)

## Größe des Bau-Umrisses.
const OUTLINE := Vector3(8.2, 3.2, 3.4)
## Ein gezeigter Stamm steht für so viele echte. Mit einem Stamm je Platz wären es 480 Stück.
const LOGS_PER_PIECE := 5
const PIECE_RADIUS := 0.2
const PIECE_LENGTH := 2.6
## Stämme in der unteren Lage. In der nächsten liegt einer weniger, in den Lücken der ersten.
const PIECES_PER_ROW := 13
const ROW_HEIGHT := 0.35
const STACK_WIDTH := PIECES_PER_ROW * PIECE_RADIUS * 2.0
const GROUND := 0.2
const SIGN_AT := Vector3(3.6, 2.0, 0.9)

## Ein Stapel je Baumart, alle teilen sich dieselben Plätze.
var _stacks := {}
var _shown: Array[String] = []
var _posts: Array[MeshInstance3D] = []
var _bars: Array[SignBar] = []


func _build() -> void:
	_posts = build_model(self)
	_add_collision(Vector3(STACK_WIDTH + 0.5, 3.4, PIECE_LENGTH))
	_build_stack()
	# Das Schild ist von beiden Seiten lesbar, weil man das Polter frei drehen kann.
	for turn: float in [0.0, PI]:
		var face := Node3D.new()
		face.position = SIGN_AT
		face.rotation.y = turn
		add_child(face)
		var bar := SignBar.new()
		bar.position = Vector3(0.0, -0.2, 0.05)
		face.add_child(bar)
		_bars.append(bar)
	_add_lamp(SIGN_AT + Vector3.UP * 0.4)


func interact() -> void:
	if StorageModel.run(index, _vehicle_parked()) > 0:
		Sfx.play(&"thud", -12.0, 0.2)


func footprint() -> Array[Vector3]:
	return [
		Vector3(-2.2, 0.0, 1.4), Vector3(-0.75, 0.0, 1.4), Vector3(0.75, 0.0, 1.4), Vector3(2.2, 0.0, 1.4),
		Vector3(SIGN_AT.x, SIGN_AT.z, 0.3),
	]


## Ein volles Polter steht nur dann still, wenn der LKW es nicht leert.
func _lamp_state() -> FlowStatus.State:
	if not _is_current():
		return FlowStatus.State.WAITS
	var building := GameState.buildings[index]
	return FlowStatus.building_state(building, FlowStatus.truck_empties(building, GameState.truck))


func _hint() -> String:
	return StorageModel.hint(index, _vehicle_parked())


func _refresh() -> void:
	if not _is_current():
		return
	var building := GameState.buildings[index]
	var amount: int = building["input"]
	var places := FactorySim.input_capacity(building)
	_show_stack(Wood.lineup(building, "input", LOGS_PER_PIECE))
	for post in _posts:
		_set_post_height(post, _height_for(places))
	var full := FactorySim.is_full(building)
	var text := tr("BUILDING_STORAGE_SIGN_FULL" if full else "BUILDING_STORAGE_SIGN") % [amount, places]
	for bar in _bars:
		bar.show_share(text, float(amount) / places, full)


## Höhe des Stapels in Metern, wenn alle Plätze belegt sind.
static func _height_for(places: int) -> float:
	return GROUND + _spot(ceili(float(places) / LOGS_PER_PIECE) - 1).y + PIECE_RADIUS


## Wo der soundsovielte gezeigte Stamm liegt: von unten nach oben, Lage für Lage versetzt.
static func _spot(piece: int) -> Vector2:
	var row := 0
	var width := PIECES_PER_ROW
	while piece >= width:
		piece -= width
		row += 1
		width = PIECES_PER_ROW - row % 2
	return Vector2((piece - (width - 1) / 2.0) * PIECE_RADIUS * 2.0, PIECE_RADIUS + row * ROW_HEIGHT)


func _build_stack() -> void:
	var levels: Array = Balance.BUILDINGS["storage"]["levels"]
	var most: int = levels[levels.size() - 1]["input_storage"]
	for kind: String in Balance.TREE_KINDS:
		var stack := MultiMesh.new()
		stack.transform_format = MultiMesh.TRANSFORM_3D
		stack.mesh = LowPoly.stacked_log(kind)
		stack.instance_count = ceili(float(most) / LOGS_PER_PIECE)
		stack.visible_instance_count = 0
		_stacks[kind] = stack
		var node := MultiMeshInstance3D.new()
		node.multimesh = stack
		add_child(node)


## Verteilt die gezeigten Stämme auf die Plätze, von unten nach oben.
func _show_stack(kinds: Array[String]) -> void:
	if kinds == _shown:
		return
	_shown = kinds
	var lying := Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3(PIECE_RADIUS, PIECE_RADIUS, PIECE_LENGTH))
	var used := {}
	for i in kinds.size():
		var spot := _spot(i)
		# Echte Stapel schließen nicht bündig ab. Der Versatz hängt nur an der Nummer.
		var uneven := (i * 7 % 5 - 2) * 0.05
		var number: int = used.get(kinds[i], 0)
		_stacks[kinds[i]].set_instance_transform(number, Transform3D(lying,
				Vector3(spot.x, GROUND + spot.y, -PIECE_LENGTH / 2.0 + uneven)))
		used[kinds[i]] = number + 1
	for kind: String in _stacks:
		_stacks[kind].visible_instance_count = used.get(kind, 0)


## Baut Unterlage, Stützen und Schild in den gegebenen Knoten und gibt die Stützen zurück.
## Der Bau-Umriss benutzt dasselbe Modell.
static func build_model(parent: Node3D) -> Array[MeshInstance3D]:
	var posts: Array[MeshInstance3D] = []
	var first: int = Balance.BUILDINGS["storage"]["input_storage"]
	for z: float in [-0.8, 0.8]:
		_box(parent, Vector3(STACK_WIDTH + 0.5, GROUND, 0.25), Vector3(0.0, GROUND / 2.0, z), WOOD_DARK)
		for side: float in [-1.0, 1.0]:
			var post := _box(parent, Vector3(0.18, 1.0, 0.18),
					Vector3(side * (STACK_WIDTH / 2.0 + 0.12), 0.0, z), WOOD_DARK)
			_set_post_height(post, _height_for(first))
			posts.append(post)
	_box(parent, Vector3(0.14, SIGN_AT.y, 0.14), Vector3(SIGN_AT.x, SIGN_AT.y / 2.0, SIGN_AT.z), WOOD_DARK)
	_box(parent, Vector3(1.8, 0.8, 0.1), SIGN_AT, PANEL)
	return posts


static func _set_post_height(post: MeshInstance3D, height: float) -> void:
	post.scale.y = height
	post.position.y = height / 2.0
