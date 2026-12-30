class_name Ropeway
extends StaticBody3D
## Eine Seilbahn in der Welt (P5-03, docs/specs/foerderstrecken.md): Masten, zwei Seile und die Ware daran. Zeigt nur an.
## Was wann fährt, rechnet RopewaySim, den Weg sucht RopewayRoute.

const TIMBER := Color(0.45, 0.31, 0.19)
const CABLE := Color(0.13, 0.14, 0.16)
const HEIGHT := 7.0
## Die Beine stehen unten so weit von der Mitte weg und treffen sich oben fast.
const FOOT := 1.6
const HEAD := 0.12
const LEG := 0.28
## So weit neben der Mitte hängen die Seile. Näher stieße die Ware beim Vorbeifahren an die Beine.
const SIDE := 1.4
const SAG := 0.6
const CABLE_PARTS := 8
## Hindernis für Elfen, Fahrzeuge und den LKW, je Bein.
const FOOT_RADIUS := 0.3
const TURN_SPEED := 5.0

## Nummer des Gebäudes in GameState.buildings, an dem sie beginnt.
var index := -1

var _path: PackedVector2Array
var _model: MultiMeshInstance3D
## Wo das Seil mit der Ware an den Masten hängt, und nach wie vielen Metern Strecke jeder Mast kommt.
var _anchors := PackedVector3Array()
var _reached := PackedFloat32Array()
var _hooks: Array[RopewayHook] = []
var _spare: Array[RopewayHook] = []


func _ready() -> void:
	add_to_group("ropeway")
	_path = RopewaySim.points(GameState.buildings[index]["rope"])
	_model = build_model(self, _path)
	_anchors = anchors(_path, 1.0)
	_reached = _distances(_path)
	var masts := RopewaySim.masts(_path)
	for i in masts.size():
		for side: float in [-1.0, 1.0]:
			_add_leg(masts[i], _across(masts, i) * side)


func _process(delta: float) -> void:
	# Wird ein anderer Spielstand geladen, steht hier kurz ein fremder.
	if index >= GameState.buildings.size() or not GameState.buildings[index].has("rope"):
		return
	var loads: Array = GameState.buildings[index]["rope"]["loads"]
	# Vorn wird abgeladen, hinten kommt etwas dazu. Jeder Haken behält deshalb seine Ware.
	while not _hooks.is_empty() and (loads.is_empty() or not is_same(_hooks[0].item, loads[0])):
		var done: RopewayHook = _hooks.pop_front()
		done.visible = false
		_spare.append(done)
	var end := _reached[-1]
	for i in loads.size():
		if i >= _hooks.size():
			_hooks.append(_take_hook(loads[i]))
			_hooks[i].rotation.y = _heading(_span(loads[i]["at"]))
		var at: float = minf(loads[i]["at"], end)
		var span := _span(at)
		_hooks[i].position = _on_cable(span, at)
		_hooks[i].rotation.y = lerp_angle(_hooks[i].rotation.y, _heading(span), minf(delta * TURN_SPEED, 1.0))
		_hooks[i].lower(at, end)


## Färbt sie ein, solange der Spieler überlegt, sie abzureißen.
func mark(material: Material) -> void:
	_model.material_override = material


func _take_hook(item: Dictionary) -> RopewayHook:
	var hook: RopewayHook
	if _spare.is_empty():
		hook = RopewayHook.new()
		add_child(hook)
	else:
		hook = _spare.pop_back()
	hook.visible = true
	hook.show_item(item)
	return hook


func _span(at: float) -> int:
	for i in range(_reached.size() - 2, 0, -1):
		if at >= _reached[i]:
			return i
	return 0


func _on_cable(span: int, at: float) -> Vector3:
	return _hang(_anchors[span], _anchors[span + 1], inverse_lerp(_reached[span], _reached[span + 1], at))


func _heading(span: int) -> float:
	var way := _anchors[span + 1] - _anchors[span]
	return atan2(way.x, way.z)


func _add_leg(mast: Vector2, across: Vector3) -> void:
	var foot := Vector3(mast.x, 0.0, mast.y) + across * FOOT
	var head := Vector3(mast.x, HEIGHT, mast.y) + across * HEAD
	var shape := BoxShape3D.new()
	shape.size = Vector3(LEG, LEG, foot.distance_to(head))
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = Transform3D(Basis.looking_at(head - foot), (foot + head) / 2.0)
	add_child(collision)
	var marker := Node3D.new()
	marker.position = foot
	marker.set_meta(&"radius", FOOT_RADIUS)
	marker.add_to_group("mast")
	add_child(marker)


## Baut Masten und Seile in den gegebenen Knoten. Beim Aussuchen der Strecke ist dasselbe Modell durchsichtig zu sehen.
static func build_model(parent: Node3D, path: PackedVector2Array) -> MultiMeshInstance3D:
	var blocks := Blocks.new()
	var masts := RopewaySim.masts(path)
	for i in masts.size():
		var foot := Vector3(masts[i].x, 0.0, masts[i].y)
		var top := foot + Vector3.UP * HEIGHT
		var across := _across(masts, i)
		for side: float in [-1.0, 1.0]:
			blocks.beam(foot + across * side * FOOT, top + across * side * HEAD, LEG, TIMBER)
		blocks.beam(foot + across * 1.12 + Vector3.UP * 2.4, foot - across * 1.12 + Vector3.UP * 2.4, 0.18, TIMBER)
		blocks.beam(top - across * (SIDE + 0.2), top + across * (SIDE + 0.2), 0.28, TIMBER)
		blocks.beam(top - across * (SIDE + 0.25) + Vector3.UP * 0.2, top + across * (SIDE + 0.25) + Vector3.UP * 0.2, 0.2, LowPoly.SNOW)
	for side: float in [-1.0, 1.0]:
		var hung := anchors(path, side)
		for i in hung.size() - 1:
			for part in CABLE_PARTS:
				blocks.beam(_hang(hung[i], hung[i + 1], float(part) / CABLE_PARTS),
						_hang(hung[i], hung[i + 1], float(part + 1) / CABLE_PARTS), 0.06, CABLE)
	return blocks.add_to(parent)


## Wo ein Seil an den Masten hängt. "side" ist 1 für das mit der Ware und -1 für den Rückweg.
static func anchors(path: PackedVector2Array, side: float) -> PackedVector3Array:
	var found := PackedVector3Array()
	var masts := RopewaySim.masts(path)
	for i in masts.size():
		found.append(Vector3(masts[i].x, HEIGHT - 0.14, masts[i].y) + _across(masts, i) * SIDE * side)
	return found


static func _distances(path: PackedVector2Array) -> PackedFloat32Array:
	var found := PackedFloat32Array([0.0])
	var masts := RopewaySim.masts(path)
	for i in masts.size() - 1:
		found.append(found[-1] + masts[i].distance_to(masts[i + 1]))
	return found


## Quer zur Strecke. An einer Ecke steht der Mast in der Mitte zwischen beiden Richtungen.
static func _across(masts: PackedVector2Array, i: int) -> Vector3:
	var way := Vector2.ZERO
	if i > 0:
		way += masts[i - 1].direction_to(masts[i])
	if i < masts.size() - 1:
		way += masts[i].direction_to(masts[i + 1])
	if way.length() < 0.1:
		way = masts[i - 1].direction_to(masts[i]).orthogonal()
	way = way.normalized()
	return Vector3(-way.y, 0.0, way.x)


## Ein Punkt auf dem durchhängenden Seil zwischen zwei Masten.
static func _hang(from: Vector3, to: Vector3, t: float) -> Vector3:
	return from.lerp(to, t) + Vector3.DOWN * SAG * (1.0 - pow(2.0 * t - 1.0, 2.0))
