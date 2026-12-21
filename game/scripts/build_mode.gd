class_name BuildMode
extends Node3D
## Bauplatz aussuchen: Ein Umriss des Gebäudes schwebt vor dem Spieler. Grün heißt, hier
## darf gebaut werden. Linksklick baut, Mausrad dreht, Rechtsklick oder Esc bricht ab.
## Bezahlt wird erst beim Bauen.

const DISTANCE := 10.0
const TURN_STEP := PI / 12.0
const FREE_COLOR := Color(0.3, 0.9, 0.4, 0.3)
const BLOCKED_COLOR := Color(0.95, 0.25, 0.2, 0.35)

## Was gebaut wird: ein Schlüssel aus Balance.BUILDINGS oder TruckSim.BUILD_TYPE für den Ladeplatz.
var type := "sawmill"
var spot_free := false

var _player: Player
var _marker: StandardMaterial3D
## Zweite Zeile auf dem Schild des Ladeplatzes: ob ein Polter in Reichweite ist.
var _sign_lines: Array[Label3D] = []


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	GameState.build_mode = true
	var outline := Sawmill.OUTLINE
	var center := Vector3(0.0, outline.y / 2.0, 0.0)
	match type:
		"storage":
			outline = Storage.OUTLINE
			center.y = outline.y / 2.0
			Storage.build_model(self)
		"elf_hut":
			outline = ElfHut.OUTLINE
			center = ElfHut.OUTLINE_CENTER
			ElfHut.build_model(self)
		TruckSim.BUILD_TYPE:
			outline = LoadingSpot.OUTLINE
			center = LoadingSpot.OUTLINE_CENTER
			_sign_lines = LoadingSpot.build_model(self)
		_:
			Sawmill.build_model(self)
	_marker = StandardMaterial3D.new()
	_marker.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := BoxMesh.new()
	mesh.size = outline
	mesh.material = _marker
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.position = center
	add_child(box)
	_follow_player()


func _exit_tree() -> void:
	GameState.build_mode = false


func _process(_delta: float) -> void:
	if GameState.driving or GameState.in_main_menu:
		cancel()
		return
	_follow_player()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.menu_open:
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				confirm()
			MOUSE_BUTTON_RIGHT:
				cancel()
			MOUSE_BUTTON_WHEEL_UP:
				rotation.y += TURN_STEP
			MOUSE_BUTTON_WHEEL_DOWN:
				rotation.y -= TURN_STEP
			_:
				return
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		cancel()
		get_viewport().set_input_as_handled()


func _follow_player() -> void:
	var forward := -_player.global_basis.z
	forward.y = 0.0
	var spot := _player.global_position + forward.normalized() * DISTANCE
	global_position = Vector3(spot.x, 0.0, spot.z)
	spot_free = _check_spot()
	_marker.albedo_color = FREE_COLOR if spot_free else BLOCKED_COLOR
	if not _sign_lines.is_empty():
		var bay := TruckSim.bay(global_position, rotation.y)
		var near := not TruckSim.storage_in_reach(bay, GameState.buildings).is_empty()
		for line in _sign_lines:
			line.text = tr("BUILDING_LOADING_NEAR" if near else "BUILDING_LOADING_FAR")


func _check_spot() -> bool:
	var trees: Array[Vector2] = []
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		trees.append(Vector2(tree.global_position.x, tree.global_position.z))
	var others: Array[Vector2] = []
	for i in GameState.buildings.size():
		var at := GameState.building_position(i)
		others.append(Vector2(at.x, at.z))
	if type == TruckSim.BUILD_TYPE:
		return TruckSim.spot_is_free(global_position, rotation.y, trees, others)
	if GameState.has_truck():
		others.append(TruckSim.flat(TruckSim.bay(GameState.truck["sign"], GameState.truck["turn"])))
	return FactorySim.spot_is_free(Vector2(global_position.x, global_position.z), trees, others)


## Baut an der gezeigten Stelle, wenn sie frei ist und das Geld reicht.
func confirm() -> void:
	if not spot_free:
		GameState.toast.emit(tr("TOAST_NO_SPACE"))
		return
	var built := GameState.place_loading_spot(global_position, rotation.y) if type == TruckSim.BUILD_TYPE \
			else GameState.place_building(type, global_position, rotation.y)
	if not built:
		GameState.toast.emit(tr("TOAST_NO_MONEY"))
		return
	queue_free()


func cancel() -> void:
	queue_free()
