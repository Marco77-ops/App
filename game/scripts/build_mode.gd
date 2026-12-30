class_name BuildMode
extends Node3D
## Bauplatz aussuchen: Ein Umriss des Gebäudes schwebt vor dem Spieler. Grün heißt, hier
## darf gebaut werden. Linksklick baut, Mausrad dreht, Rechtsklick oder Esc bricht ab.
## Bezahlt wird erst beim Bauen.

const DISTANCE := 10.0
## Das Werk ist so tief, dass man sonst mitten auf seinem Hof stünde.
const DISTANCE_WORKS := 17.0
const TURN_STEP := PI / 12.0
const FREE_COLOR := Color(0.3, 0.9, 0.4, 0.3)
const BLOCKED_COLOR := Color(0.95, 0.25, 0.2, 0.35)

## Was gebaut wird: ein Schlüssel aus Balance.BUILDINGS, TruckSim.BUILD_TYPE für den Ladeplatz oder
## Territory.build_type für die Fahne einer Elfen-Hütte.
var type := "sawmill"
var spot_free := false

var _player: Player
var _marker := StandardMaterial3D.new()
## Zu welcher Hütte die Fahne gehört, oder -1, wenn etwas anderes gebaut wird.
var _flag_of := -1
## Was sich auf dem Schild mit dem Platz ändert: am Ladeplatz, ob ein Polter in Reichweite ist, an der Fahne,
## wie viele Bäume im Revier stehen.
var _sign_lines: Array[Label3D] = []


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	GameState.build_mode = true
	GameState.build_hint = "HUD_HINT_BUILD"
	_marker.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flag_of = Territory.hut_of(type)
	if _flag_of >= 0:
		GameState.build_hint = "HUD_HINT_PLACE_FLAG"
		_sign_lines = ElfFlag.build_model(self, _marker)
		# Die Tafel schaut zum Spieler.
		rotation.y = _player.rotation.y
		_show_old_flag(false)
	else:
		_build_outline()
	if type in [HouseSim.WORKS, HouseSim.HOUSE]:
		# Beide haben eine Vorderseite, auf die es ankommt. Sie schaut zuerst zum Spieler.
		rotation.y = snappedf(_player.rotation.y, TURN_STEP)
	_follow_player()


## Modell des Gebäudes mit einem durchsichtigen Kasten darum.
func _build_outline() -> void:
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
		HouseSim.HOUSE:
			outline = HouseModel.SIZE + Vector3(1.4, 0.0, 2.2)
			center = Vector3(0.4, outline.y / 2.0, 0.6)
			ElfHouse.build_house_model(self, GameState.building_count(HouseSim.HOUSE))
		"carpentry":
			outline = Carpentry.OUTLINE
			center.y = outline.y / 2.0
			Carpentry.build_model(self)
		HouseSim.WORKS:
			outline = HouseWorks.OUTLINE
			center = HouseWorks.OUTLINE_CENTER
			HouseWorks.build_model(self)
		TruckSim.BUILD_TYPE:
			outline = LoadingSpot.OUTLINE
			center = LoadingSpot.OUTLINE_CENTER
			_sign_lines = LoadingSpot.build_model(self)
		_:
			Sawmill.build_model(self)
	var mesh := BoxMesh.new()
	mesh.size = outline
	mesh.material = _marker
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.position = center
	add_child(box)


func _exit_tree() -> void:
	GameState.build_mode = false
	if _flag_of >= 0:
		_show_old_flag(true)


## Solange man die Fahne in der Hand hat, steht sie nicht auch noch am alten Platz.
func _show_old_flag(shown: bool) -> void:
	for flag: ElfFlag in get_tree().get_nodes_in_group("elf_flag"):
		if flag.index == _flag_of:
			flag.visible = shown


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
	var spot := _player.global_position + forward.normalized() * (DISTANCE_WORKS if type == HouseSim.WORKS else DISTANCE)
	global_position = Vector3(spot.x, 0.0, spot.z)
	spot_free = _check_spot()
	_marker.albedo_color = FREE_COLOR if spot_free else BLOCKED_COLOR
	if _flag_of >= 0:
		# Der Kreis ist dünn und weit weg, durchsichtig ginge er im Schnee unter.
		_marker.albedo_color.a = 1.0
	if _flag_of >= 0:
		ElfFlag.show_count(_sign_lines, ElfFlag.trees_in_reach(get_tree(), global_position).size())
	elif not _sign_lines.is_empty():
		var bay := TruckSim.bay(global_position, rotation.y)
		var near := not TruckSim.storage_in_reach(bay, GameState.buildings).is_empty()
		for line in _sign_lines:
			line.text = tr("BUILDING_LOADING_NEAR" if near else "BUILDING_LOADING_FAR")


func _check_spot() -> bool:
	var trees: Array[Vector2] = []
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		trees.append(Vector2(tree.global_position.x, tree.global_position.z))
	var others := FactorySim.occupied(GameState.buildings)
	if _flag_of >= 0:
		if GameState.has_truck():
			others.append(TruckSim.flat(GameState.truck["sign"]))
			others.append(TruckSim.flat(TruckSim.bay(GameState.truck["sign"], GameState.truck["turn"])))
		return Territory.spot_is_free(TruckSim.flat(global_position), trees, others) and _clear_of_ropeways([global_position], 2.0)
	# Eine Fahne braucht nicht mehr Abstand als ein Baum.
	for flag: Node3D in get_tree().get_nodes_in_group("elf_flag"):
		trees.append(TruckSim.flat(flag.global_position))
	if type == TruckSim.BUILD_TYPE:
		return TruckSim.spot_is_free(global_position, rotation.y, trees, others) \
				and _clear_of_ropeways([global_position, TruckSim.bay(global_position, rotation.y)], 4.0)
	if GameState.has_truck():
		others.append(TruckSim.flat(TruckSim.bay(GameState.truck["sign"], GameState.truck["turn"])))
	var spots: Array = FactorySim.spots(type, global_position, rotation.y).map(
			func(spot: Vector2) -> Vector3: return Vector3(spot.x, 0.0, spot.y))
	return FactorySim.fits(type, global_position, rotation.y, trees, others) \
			and _clear_of_ropeways(spots, Balance.ROPEWAY["building_distance"])


func _clear_of_ropeways(spots: Array, distance: float) -> bool:
	return spots.all(func(spot: Vector3) -> bool: return RopewaySim.is_clear(TruckSim.flat(spot), GameState.buildings, distance))


## Baut an der gezeigten Stelle, wenn sie frei ist und das Geld reicht.
func confirm() -> void:
	if not spot_free:
		GameState.toast.emit(tr("TOAST_NO_SPACE"))
		return
	if _flag_of >= 0:
		GameState.move_flag(_flag_of, global_position)
		queue_free()
		return
	if type == HouseSim.HOUSE:
		# Bezahlt ist es schon mit Brettern und Möbeln.
		GameState.place_house(global_position, rotation.y)
		queue_free()
		return
	var built := GameState.place_loading_spot(global_position, rotation.y) if type == TruckSim.BUILD_TYPE \
			else GameState.place_building(type, global_position, rotation.y)
	if not built:
		GameState.toast.emit(tr("TOAST_NO_MONEY"))
		return
	queue_free()


func cancel() -> void:
	queue_free()
