class_name Truck
extends AnimatableBody3D
## Der Holz-LKW in der Welt: sucht um Hindernisse herum die Strecke, zeigt Ort und Ladung und lässt beim
## Laden die Stämme fliegen. Was er wann tut, steht in sim/truck_sim.gd (docs/specs/holz-lkw.md).

const RED := Color(0.75, 0.2, 0.16)
const DARK := Color(0.13, 0.14, 0.16)
const STEEL := Color(0.5, 0.54, 0.6)
const YELLOW := Color(0.93, 0.74, 0.31)
const GLASS := Color(0.35, 0.5, 0.62)
const PLANK := Color(0.85, 0.68, 0.42)
const SIZE := Vector3(2.3, 2.6, 7.6)
## Ladefläche: Mitte des Stapels vorn (Stämme) und hinten (Bretter), vom LKW aus gesehen.
const DECK := 1.15
const LOGS_AT := Vector3(0.0, DECK, -0.15)
const BOARDS_AT := Vector3(0.0, DECK, 2.6)
const LOG_LENGTH := 2.5
const LOG_RADIUS := 0.17
## Ein gezeigter Stamm steht für so viele echte. Je Lage liegen so viele nebeneinander.
const LOGS_PER_PIECE := 3
const PIECES_PER_ROW := 5
const BOARD_LAYERS := 10
const BOARD_HEIGHT := 0.13
## Möbel stehen hinten auf den Brettern. Ein gezeigtes steht für so viele echte.
const FURNITURE_PER_PIECE := 2
const FURNITURE_SIZE := 0.62
const FLIGHT_SECONDS := 0.45
const FLIGHT_LIFT := 1.6
## So weit voraus muss für den Spieler und für einen Rückewagen frei sein, in Metern ab der Mitte.
const LOOK_AHEAD := 7.0
## In dieser Entfernung hört man Schläge beim Laden noch.
const EARSHOT := 25.0
## Radius der Hindernisse, die nicht rund sind oder ihre Größe nicht selbst nennen.
const TREE_RADIUS := 0.4
const VEHICLE_RADIUS := 2.5
## Um den gelben Ring macht er einen Bogen, damit er niemandem den Laden versperrt.
const HUT_RADIUS := 7.0
const PLAYER_RADIUS := 0.6

var _player: Player
var _logs: Array[MeshInstance3D] = []
var _boards: Array[MeshInstance3D] = []
var _furniture: Array[MultiMeshInstance3D] = []
var _furniture_floor: Node3D
var _log_mesh: CylinderMesh
var _engine: AudioStreamPlayer3D
## Ob er auf dieser Strecke schon einmal einem geparkten Rückewagen ausgewichen ist.
var _dodged := false
## Ob er auf dieser Strecke um den Spieler herumfährt, und wie oft er dafür schon neu gesucht hat, seit er wartet.
var _around_player := false
var _searches := 0


func _ready() -> void:
	# Er wird jeden Physik-Schritt von Hand gesetzt, wie ein Fahrstuhl.
	sync_to_physics = false
	_player = get_tree().get_first_node_in_group("player")
	_build_model()
	var lamp := SignalLamp.new()
	lamp.position = Vector3(0.0, 2.92, -2.7)
	lamp.scale = Vector3.ONE * 0.9
	lamp.state_of = _lamp_state
	add_child(lamp)
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y / 2.0
	add_child(collision)
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = Sfx.engine_loop()
	_engine.volume_db = -12.0
	_engine.max_distance = 35.0
	add_child(_engine)
	GameState.changed.connect(_show_load)
	GameState.building_placed.connect(_find_new_route.unbind(1))
	GameState.ropeways_changed.connect(_find_new_route)
	_follow()
	_show_load()


func _physics_process(delta: float) -> void:
	# Im Hauptmenü ruht er wie der Kran, sonst verdient das Spiel Geld, bevor man es fortsetzt.
	if GameState.in_main_menu or not GameState.has_truck():
		_engine.stop()
		return
	var truck := GameState.truck
	if truck["driving"] and truck["route"].is_empty():
		var goal := TruckSim.stop_position(truck, GameState.buildings)
		truck["route"] = TruckRoute.plan(TruckSim.flat(truck["position"]), TruckSim.flat(goal), _obstacles())
	var lying := _lying_logs()
	var lying_kind: String = Wood.PLAIN if lying.is_empty() else lying[0].kind
	for event in GameState.tick_truck(delta, lying.size(), truck["driving"] and _is_blocked(), lying_kind):
		_react(event, lying)
	_follow()
	if _engine.playing != truck["driving"]:
		_engine.playing = truck["driving"]
	_engine.pitch_scale = 0.6 + float(truck["speed"]) / Balance.TRUCK["speed"] * 0.4


func _react(event: TruckSim.Event, lying: Array[RigidBody3D]) -> void:
	match event:
		TruckSim.Event.LOADED_GROUND:
			var log_body := lying[0]
			_fly_log(log_body.global_position, GameState.truck["wood"])
			log_body.remove_from_group("log")
			log_body.queue_free()
		TruckSim.Event.LOADED_STORAGE:
			var storage := TruckSim.storage_in_reach(global_position, GameState.buildings)
			if not storage.is_empty():
				var spot: Array = storage["position"]
				_fly_log(Vector3(spot[0], 1.5, spot[2]), GameState.truck["wood"])
		TruckSim.Event.ARRIVED, TruckSim.Event.LEFT:
			_dodged = false
			_around_player = false


func _lamp_state() -> FlowStatus.State:
	if not GameState.has_truck():
		return FlowStatus.State.WAITS
	return FlowStatus.truck_state(GameState.truck, GameState.buildings)


func _follow() -> void:
	position = GameState.truck["position"]
	rotation.y = GameState.truck["heading"]


## Ein neues Gebäude oder ein Mast kann mitten auf der Strecke stehen.
func _find_new_route() -> void:
	if GameState.has_truck():
		GameState.truck["route"] = PackedVector2Array()


## Stämme am Boden rund um den Ladeplatz, solange er irgendwo steht. Der nächste zuerst. Mit einer Seilbahn vom Polter fährt er
## nur noch hin, wenn dort welche liegen (TruckSim.home).
func _lying_logs() -> Array[RigidBody3D]:
	var found: Array[RigidBody3D] = []
	var truck := GameState.truck
	if truck["driving"] or (truck["stop"] != TruckSim.Stop.SIGN and TruckSim.home(GameState.buildings) == TruckSim.Stop.SIGN):
		return found
	var center := TruckSim.flat(TruckSim.bay(truck["sign"], truck["turn"]))
	for log_body: RigidBody3D in get_tree().get_nodes_in_group("log"):
		if not log_body.is_queued_for_deletion() \
				and center.distance_to(TruckSim.flat(log_body.global_position)) <= Balance.TRUCK["ground_reach"]:
			found.append(log_body)
	found.sort_custom(func(a: RigidBody3D, b: RigidBody3D) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return found


## Alles, worum er herumfahren muss, als Vector3 aus x, z und Radius.
func _obstacles() -> Array[Vector3]:
	var found: Array[Vector3] = [Vector3(0.0, 0.0, HUT_RADIUS)]
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		found.append(_circle(tree.global_position, TREE_RADIUS))
	for rock: Node3D in get_tree().get_nodes_in_group("rock"):
		found.append(_circle(rock.global_position, rock.get_meta(&"radius")))
	for foot: Node3D in get_tree().get_nodes_in_group("mast"):
		found.append(_circle(foot.global_position, foot.get_meta(&"radius")))
	for building: Building in get_tree().get_nodes_in_group("building"):
		if building is LoadingSpot or building is ElfFlag:
			found.append(_circle(building.global_position, 1.0))
			continue
		for part in building.bulk():
			found.append(_circle(building.to_global(Vector3(part.x, 0.0, part.y)), part.z))
	for vehicle: Node3D in get_tree().get_nodes_in_group("drivable"):
		found.append(_circle(vehicle.global_position, VEHICLE_RADIUS))
	if _around_player and _player != null and not GameState.driving:
		found.append(_circle(_player.global_position, PLAYER_RADIUS))
	if GameState.sled_parked:
		found.append(_circle(GameState.sled_position, 1.0))
	return found


static func _circle(at: Vector3, radius: float) -> Vector3:
	return Vector3(at.x, at.z, radius)


## Für den Spieler hält er an, ob zu Fuß oder am Steuer. Geht der nicht weg, fährt er um ihn herum.
## Um ein geparktes Fahrzeug sucht er einmal einen neuen Weg. Findet er keinen, schiebt er es zur
## Seite, statt für immer zu stehen.
func _is_blocked() -> bool:
	if GameState.driving:
		return Drivable.driven != null and _waits_for(Drivable.driven.global_position, VEHICLE_RADIUS)
	if not _dodged:
		for vehicle: Node3D in get_tree().get_nodes_in_group("drivable"):
			if _is_ahead(vehicle.global_position, VEHICLE_RADIUS - 0.5):
				_dodged = true
				_find_new_route()
				break
	return _player != null and _waits_for(_player.global_position, PLAYER_RADIUS)


## Wartet auf den Spieler und sucht alle paar Sekunden einen Weg um ihn herum. Führt der neue Weg an ihm
## vorbei, darf der Spieler noch vor der Haube stehen: Der LKW dreht sich dann von ihm weg.
func _waits_for(at: Vector3, radius: float) -> bool:
	var truck := GameState.truck
	if truck["blocked"] <= 0.0:
		_searches = 0
	if not _is_ahead(at, radius):
		return false
	if _around_player and not TruckSim.route_hits(truck, TruckSim.flat(at), SIZE.x / 2.0 + radius, LOOK_AHEAD + radius):
		return false
	if truck["blocked"] >= Balance.TRUCK["detour_seconds"] * (_searches + 1):
		_searches += 1
		_around_player = true
		_find_new_route()
	return true


func _is_ahead(at: Vector3, radius: float) -> bool:
	var spot := to_local(at)
	# Kurz vor dem Halt zählt nur noch der Rest der Strecke. Sonst käme er nie an, solange der
	# Spieler hinter dem Ladeplatz am Schild steht.
	var goal := TruckSim.stop_position(GameState.truck, GameState.buildings)
	var look := minf(LOOK_AHEAD, SIZE.z / 2.0 + 0.8 + global_position.distance_to(goal))
	return absf(spot.x) < SIZE.x / 2.0 + radius and spot.z < -1.0 and spot.z > -look - radius


## Gezählt ist der Stamm schon, hier fliegt nur sein Bild vom Stapel auf die Ladefläche.
func _fly_log(from: Vector3, kind: String) -> void:
	var flying := MeshInstance3D.new()
	flying.mesh = _log_mesh
	flying.material_override = LowPoly.bark_material(kind)
	add_child(flying)
	var start := to_local(from)
	var goal := LOGS_AT + Vector3.UP * 0.6
	var move := func(t: float) -> void:
		flying.position = start.lerp(goal, t) + Vector3.UP * sin(t * PI) * FLIGHT_LIFT
		flying.rotation = Vector3(PI / 2.0, 0.0, (1.0 - t) * 1.2)
	move.call(0.0)
	var tween := flying.create_tween()
	tween.tween_method(move, 0.0, 1.0, FLIGHT_SECONDS)
	tween.tween_callback(flying.queue_free)
	if _player != null and _player.global_position.distance_to(global_position) < EARSHOT:
		tween.tween_callback(Sfx.play.bind(&"thud", -18.0, 0.2))


func _show_load() -> void:
	if not GameState.has_truck():
		return
	LowPoly.show_logs(_logs, Wood.lineup(GameState.truck, "logs", LOGS_PER_PIECE))
	var layers := ceili(float(GameState.truck["boards"]) / Balance.TRUCK["boards"] * BOARD_LAYERS)
	for i in _boards.size():
		_boards[i].visible = i < layers
	_furniture_floor.position.y = DECK + layers * BOARD_HEIGHT
	FurnitureModel.show_at(_furniture, Wood.lineup(GameState.truck, "furniture", FURNITURE_PER_PIECE), FURNITURE_SIZE)


func _build_model() -> void:
	# Rahmen, Fahrerhaus mit Scheiben, Stoßstange und Scheinwerfern. Vorn ist -Z.
	_box(Vector3(1.9, 0.3, 7.2), Vector3(0.0, 0.92, 0.1), DARK)
	_box(Vector3(2.2, 1.95, 1.7), Vector3(0.0, 1.95, -2.85), RED)
	_box(Vector3(2.0, 0.75, 0.06), Vector3(0.0, 2.35, -3.71), GLASS)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.06, 0.65, 0.95), Vector3(side * 1.1, 2.35, -3.0), GLASS)
		_box(Vector3(0.35, 0.2, 0.06), Vector3(side * 0.75, 1.3, -3.72), YELLOW)
	_box(Vector3(2.3, 0.3, 0.3), Vector3(0.0, 0.85, -3.7), DARK)
	for z: float in [-2.8, 1.5, 2.8]:
		for side: float in [-1.0, 1.0]:
			_wheel(Vector3(side * 0.98, 0.52, z))
	_box(Vector3(2.2, 0.1, 5.5), Vector3(0.0, DECK - 0.05, 1.05), STEEL)
	# Kran zusammengeklappt hinter dem Fahrerhaus.
	_box(Vector3(0.24, 1.9, 0.24), Vector3(0.0, 2.0, -1.75), YELLOW)
	_box(Vector3(1.7, 0.18, 0.18), Vector3(0.0, 3.0, -1.75), YELLOW)
	_box(Vector3(0.3, 0.45, 0.35), Vector3(0.8, 2.7, -1.75), DARK)
	# Rungen halten die Stämme.
	for z: float in [-1.1, 0.8]:
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0.1, 1.5, 0.1), Vector3(side * 1.02, DECK + 0.75, z), STEEL)
	_log_mesh = CylinderMesh.new()
	_log_mesh.top_radius = LOG_RADIUS
	_log_mesh.bottom_radius = LOG_RADIUS + 0.01
	_log_mesh.height = LOG_LENGTH
	_log_mesh.radial_segments = 8
	_log_mesh.rings = 1
	for i in ceili(float(Balance.TRUCK["logs"]) / LOGS_PER_PIECE):
		@warning_ignore("integer_division")
		var row := i / PIECES_PER_ROW
		var column := i % PIECES_PER_ROW - (PIECES_PER_ROW - 1) / 2.0
		var piece := MeshInstance3D.new()
		piece.mesh = _log_mesh
		piece.rotation.x = PI / 2.0
		piece.position = LOGS_AT + Vector3(column * 0.38, LOG_RADIUS + row * 0.33, 0.0)
		add_child(piece)
		_logs.append(piece)
	for i in BOARD_LAYERS:
		_boards.append(_box(Vector3(1.9, 0.11, 2.2), BOARDS_AT + Vector3(0.0, 0.07 + i * BOARD_HEIGHT, 0.0),
				PLANK if i % 2 == 0 else PLANK.darkened(0.14)))
	_furniture_floor = Node3D.new()
	_furniture_floor.position = BOARDS_AT
	add_child(_furniture_floor)
	@warning_ignore("integer_division")
	for i in Balance.TRUCK["furniture"] / FURNITURE_PER_PIECE:
		@warning_ignore("integer_division")
		var at := Vector3(0.5 if i % 2 == 0 else -0.5, 0.0, 0.75 - i / 2 * 0.75)
		_furniture.append(FurnitureModel.add_place(_furniture_floor, at, PI / 2.0 if i % 2 == 0 else -PI / 2.0))


func _wheel(at: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.52
	mesh.bottom_radius = 0.52
	mesh.height = 0.36
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.material = _material(DARK)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation.z = PI / 2.0
	add_child(node)


func _box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
	return node


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
