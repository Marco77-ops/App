class_name RopewayMode
extends Node3D
## Eine Seilbahn bauen oder abreißen, mit zwei Klicks (P5-03, docs/specs/foerderstrecken.md): erst das eine Gebäude, dann das
## andere. Vor dem zweiten Klick ist die Strecke durchsichtig zu sehen, und unten stehen Länge und Preis. Rechtsklick oder
## Esc bricht ab. Bezahlt wird erst beim Bauen.

## So weit darf man danebenschauen: Meter neben der Mitte des Gebäudes, in der Ferne mindestens dieser Winkel.
const AIM_WIDTH := 6.5
const AIM_ANGLE := deg_to_rad(4.0)
## Umriss, der ein angeschautes Gebäude hervorhebt: Größe und Mitte.
const OUTLINES := {
	"storage": [Storage.OUTLINE, Vector3(0.0, 1.6, 0.0)],
	"sawmill": [Sawmill.OUTLINE, Vector3(0.0, 2.6, 0.0)],
	"carpentry": [Carpentry.OUTLINE, Vector3(0.0, 2.7, 0.0)],
	HouseSim.WORKS: [HouseWorks.OUTLINE, HouseWorks.OUTLINE_CENTER],
}
## Um die Kronen herum braucht ein Seil mehr Platz als ein Elf um den Stamm.
const TREE_RADIUS := 0.9
const VEHICLE_RADIUS := 1.8
## Platz für den LKW, wo er hält, und für den Tieflader am Werk.
const HALT_RADIUS := 2.0
const BAY_RADIUS := 4.0

## Nummern der Gebäude in GameState.buildings, -1 heißt: noch keins.
var first := -1
var looked_at := -1
## Die Strecke, die ein Klick jetzt bauen würde. Leer, wenn es keine gibt.
var path := PackedVector2Array()

var _player: Player
var _start_mark: MeshInstance3D
var _goal_mark: MeshInstance3D
var _ghost: Node3D
var _marked: Ropeway
var _colors := {}
## Wofür die Anzeige zuletzt gebaut wurde. Die Wegsuche ist zu teuer für jedes Bild.
var _shown := Vector2i(-2, -2)
var _had_money := false


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	GameState.build_mode = true
	for color: Color in [BuildMode.FREE_COLOR, BuildMode.BLOCKED_COLOR]:
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color
		_colors[color] = material
	_start_mark = _add_mark()
	_goal_mark = _add_mark()
	_look()


func _exit_tree() -> void:
	GameState.build_mode = false
	_unmark()


func _process(_delta: float) -> void:
	if GameState.driving or GameState.in_main_menu:
		cancel()
		return
	_look()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.menu_open:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if event.button_index == MOUSE_BUTTON_LEFT:
			confirm()
		else:
			cancel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		cancel()
		get_viewport().set_input_as_handled()


## Der erste Klick merkt sich das Gebäude, der zweite baut oder reißt ab.
func confirm() -> void:
	if looked_at < 0 or looked_at == first:
		return
	if first < 0:
		first = looked_at
		Sfx.play(&"thud", -14.0, 0.2)
		_look()
		return
	var link := RopewaySim.pair(first, looked_at, GameState.buildings)
	if link == RopewaySim.NO_PAIR:
		GameState.toast.emit(tr("TOAST_ROPEWAY_PAIR"))
	elif GameState.remove_ropeway(link.x):
		queue_free()
	elif path.is_empty():
		GameState.toast.emit(tr("TOAST_ROPEWAY_NO_WAY"))
	elif GameState.build_ropeway(link.x, path):
		queue_free()
	else:
		GameState.toast.emit(tr("TOAST_NO_MONEY"))


func cancel() -> void:
	queue_free()


## Das Gebäude der Kette, zu dem der Spieler schaut, oder -1. Bäume davor stören nicht, sonst fände man hinter dem Wald nichts.
static func pick(eye: Vector3, forward: Vector3, buildings: Array[Dictionary]) -> int:
	var best := -1
	var best_angle := INF
	for i in buildings.size():
		if not OUTLINES.has(buildings[i]["type"]):
			continue
		var spot: Array = buildings[i]["position"]
		var way := Vector2(spot[0] - eye.x, spot[2] - eye.z)
		var angle := absf(Vector2(forward.x, forward.z).angle_to(way))
		if angle < maxf(atan2(AIM_WIDTH, way.length()), AIM_ANGLE) and angle < best_angle:
			best = i
			best_angle = angle
	return best


func _look() -> void:
	looked_at = pick(_player.global_position, -_player.global_basis.z, GameState.buildings)
	var rich := path.is_empty() or GameState.money >= RopewaySim.price(path)
	if _shown == Vector2i(first, looked_at) and _had_money == rich:
		return
	if _shown != Vector2i(first, looked_at):
		_shown = Vector2i(first, looked_at)
		_plan()
	_had_money = path.is_empty() or GameState.money >= RopewaySim.price(path)
	_show()


## Sucht die Strecke, wenn zwei Gebäude gewählt sind, zwischen denen noch keine liegt.
func _plan() -> void:
	path = PackedVector2Array()
	if first < 0 or looked_at < 0:
		return
	var link := RopewaySim.pair(first, looked_at, GameState.buildings)
	if link != RopewaySim.NO_PAIR and not GameState.buildings[link.x].has("rope"):
		path = plan(get_tree(), link)


func _show() -> void:
	_unmark()
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	var other := looked_at if looked_at != first else -1
	var link := RopewaySim.NO_PAIR if first < 0 or other < 0 else RopewaySim.pair(first, other, GameState.buildings)
	var good := first < 0 or (link != RopewaySim.NO_PAIR and not path.is_empty() and _had_money)
	var cancel_hint := " " + tr("HUD_HINT_ROPEWAY_CANCEL")
	if first < 0:
		GameState.build_hint = tr("HUD_HINT_ROPEWAY_FIRST") + cancel_hint
	elif other < 0:
		GameState.build_hint = tr("HUD_HINT_ROPEWAY_SECOND") + cancel_hint
	elif link == RopewaySim.NO_PAIR:
		GameState.build_hint = tr("HUD_HINT_ROPEWAY_PAIR")
	elif GameState.buildings[link.x].has("rope"):
		var there := RopewaySim.points(GameState.buildings[link.x]["rope"])
		GameState.build_hint = tr("HUD_HINT_ROPEWAY_REMOVE") % ShopModel.thousands(RopewaySim.price(there)) + cancel_hint
		_mark_ropeway(link.x)
	elif path.is_empty():
		GameState.build_hint = tr("HUD_HINT_ROPEWAY_NO_WAY")
	else:
		var numbers := [roundi(RopewaySim.length(path)), ShopModel.thousands(RopewaySim.price(path))]
		GameState.build_hint = (tr("HUD_HINT_ROPEWAY_BUILD") % numbers + cancel_hint) if _had_money else tr("HUD_HINT_ROPEWAY_POOR") % numbers
		_ghost = Node3D.new()
		add_child(_ghost)
		Ropeway.build_model(_ghost, path).material_override = _colors[BuildMode.FREE_COLOR if good else BuildMode.BLOCKED_COLOR]
	_place_mark(_start_mark, first, true)
	_place_mark(_goal_mark, other, good)


func _mark_ropeway(from: int) -> void:
	for ropeway: Ropeway in get_tree().get_nodes_in_group("ropeway"):
		if ropeway.index == from and not ropeway.is_queued_for_deletion():
			_marked = ropeway
			ropeway.mark(_colors[BuildMode.BLOCKED_COLOR])


func _unmark() -> void:
	if is_instance_valid(_marked):
		_marked.mark(null)
	_marked = null


func _add_mark() -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.mesh = BoxMesh.new()
	mark.visible = false
	add_child(mark)
	return mark


func _place_mark(mark: MeshInstance3D, building: int, good: bool) -> void:
	mark.visible = building >= 0
	if building < 0:
		return
	var outline: Array = OUTLINES[GameState.buildings[building]["type"]]
	var turn := Basis(Vector3.UP, GameState.buildings[building]["rotation"])
	(mark.mesh as BoxMesh).size = outline[0]
	mark.transform = Transform3D(turn, GameState.building_position(building) + turn * (outline[1] as Vector3))
	mark.material_override = _colors[BuildMode.FREE_COLOR if good else BuildMode.BLOCKED_COLOR]


## Sucht die Strecke durch die Welt, wie sie gerade ist. "link" sind Start und Ziel.
static func plan(tree: SceneTree, link: Vector2i) -> PackedVector2Array:
	var around: Array[Vector3] = [Vector3(0.0, 0.0, Truck.HUT_RADIUS), _circle(Balance.TRUCK_HUT_STOP, HALT_RADIUS)]
	var own: Array[Vector3] = []
	for trunk: Node3D in tree.get_nodes_in_group("tree"):
		around.append(_circle(trunk.global_position, TREE_RADIUS))
	for rock: Node3D in tree.get_nodes_in_group("rock"):
		around.append(_circle(rock.global_position, rock.get_meta(&"radius")))
	for vehicle: Node3D in tree.get_nodes_in_group("drivable"):
		around.append(_circle(vehicle.global_position, VEHICLE_RADIUS))
	for building: Building in tree.get_nodes_in_group("building"):
		var circles := own if building.index in [link.x, link.y] and not building is ElfFlag else around
		for part in building.footprint():
			circles.append(_circle(building.to_global(Vector3(part.x, 0.0, part.y)), part.z))
		for halt in _halts(building):
			around.append(_circle(building.to_global(halt), HALT_RADIUS))
	if GameState.has_truck():
		around.append(_circle(TruckSim.bay(GameState.truck["sign"], GameState.truck["turn"]), BAY_RADIUS))
	around.append_array(RopewayRoute.along(GameState.buildings))
	return RopewayRoute.plan(GameState.buildings[link.x], GameState.buildings[link.y], around, own,
			RopewayRoute.taken(GameState.buildings))


## Wo vor diesem Gebäude der LKW hält oder der Tieflader fährt, vom Gebäude aus gesehen. Dort soll kein Mast stehen.
static func _halts(building: Building) -> Array[Vector3]:
	var found: Array[Vector3] = []
	if building is Sawmill or building is Carpentry:
		found = [Vector3(0.0, 0.0, TruckSim.MILL_OFFSET), Vector3(0.0, 0.0, -TruckSim.MILL_OFFSET)]
	elif building is HouseWorks:
		for z in range(8, 20, 2):
			found.append(Vector3(0.0, 0.0, z))
	return found


static func _circle(at: Vector3, radius: float) -> Vector3:
	return Vector3(at.x, at.z, radius)
