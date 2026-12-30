class_name ElfCrew
extends Node3D
## Die Elfen einer Hütte bei der Arbeit (P4-01, docs/specs/elfen.md). Was als Nächstes dran ist, entscheidet ElfSim.
## Hier wird es ausgeführt: Bäume schlagen, Stämme aufheben, Holz abgeben, dazu Wege suchen und Figuren bewegen.

## Weiter weg sieht man keine Späne mehr.
const CHIPS_RANGE := 40.0
const CHIP_HEIGHT := 0.75

var hut: ElfHut

var _elves: Array[Dictionary] = []
var _views: Array[ElfView] = []
var _flag := Vector3.ZERO

## In welchem Bild zuletzt ein Elf nachgedacht hat. Alle Hütten zusammen dürfen das nur einmal je Bild, sonst ruckelt es.
static var _last_choice := -1


func _ready() -> void:
	add_to_group("elf_crew")
	# Die Elfen laufen durch die Welt, nicht mit der Hütte mit.
	top_level = true
	global_transform = Transform3D.IDENTITY
	_flag = GameState.flag_position(hut.index)
	GameState.building_placed.connect(_on_building_placed)
	GameState.ropeways_changed.connect(_on_building_placed.bind(-1))
	WalkMap.forget()
	_match_count()


func _physics_process(delta: float) -> void:
	if hut.index >= GameState.buildings.size() or not GameState.buildings[hut.index].has("elves"):
		return
	_match_count()
	if GameState.in_main_menu:
		return
	if _flag != GameState.flag_position(hut.index):
		_flag = GameState.flag_position(hut.index)
		for elf in _elves:
			ElfSim.think_again(elf)
	for i in _elves.size():
		if ElfSim.wants_job(_elves[i]) and _last_choice != Engine.get_physics_frames():
			_last_choice = Engine.get_physics_frames()
			_choose(i)
		_work(_elves[i], delta)
		_show(i)
	GameState.elf_status[hut.index] = {
		"idle": not GameState.elves_paused and _is_out_of_work(), "waiting": ElfSim.waiting(_elves),
	}


## Fährt einer der Elfen den Harvester, muss auch der nichts mehr zu tun haben.
func _is_out_of_work() -> bool:
	if Machines.driver_hut(GameState.machines) != hut.index:
		return ElfSim.out_of_work(_elves)
	return GameState.machines["harvester"]["idle"] and (_elves.is_empty() or ElfSim.out_of_work(_elves))


## Worauf die Elfen dieser Hütte es gerade abgesehen haben.
func targets() -> Array[int]:
	var found: Array[int] = []
	for elf in _elves:
		if elf["target"] != 0:
			found.append(elf["target"])
	return found


## So viele Elfen, wie in der Hütte wohnen. Neue fangen an ihrem Platz vor der Hütte an.
func _match_count() -> void:
	var count := Machines.walkers(hut.index, GameState.buildings, GameState.machines)
	while _elves.size() > count:
		_elves.pop_back()
		_views.pop_back().queue_free()
	while _elves.size() < count:
		var place := hut.stand_place(_elves.size())
		_elves.append(ElfSim.create(place.origin, place.basis.get_euler().y))
		var view := ElfView.new()
		view.phase = _views.size() * 1.9
		add_child(view)
		_views.append(view)
		_show(_views.size() - 1)


func _choose(i: int) -> void:
	var elf := _elves[i]
	if ElfSim.choose(elf, _world(i)):
		elf["route"] = WalkMap.route(get_tree(), elf["position"], elf["goal"])


func _world(i: int) -> Dictionary:
	var taken: Array[int] = []
	for crew: ElfCrew in get_tree().get_nodes_in_group("elf_crew"):
		taken.append_array(crew.targets())
	for machine: Harvester in get_tree().get_nodes_in_group("harvester"):
		taken.append(machine.target_id())
	var trees: Array[Dictionary] = []
	for tree in ElfFlag.trees_in_reach(get_tree(), _flag):
		trees.append({"id": tree.get_instance_id(), "at": tree.global_position})
	var logs: Array[Dictionary] = []
	for log_body: Node3D in get_tree().get_nodes_in_group("log"):
		if not log_body.is_queued_for_deletion():
			logs.append({"id": log_body.get_instance_id(), "at": log_body.global_position, "kind": log_body.get(&"kind")})
	var storage := GameState.elf_storage()
	return {
		"flag": _flag, "trees": trees, "logs": logs, "taken": taken, "home": hut.stand_place(i).origin,
		"drop": ElfSim.drop_place(_elves[i]["position"], i, storage),
		"drop_look": Vector3.ZERO if storage.is_empty() else GameState.building_position(GameState.buildings.find(storage)),
		"drop_full": not storage.is_empty() and FactorySim.is_full(storage), "paused": GameState.elves_paused,
	}


func _work(elf: Dictionary, delta: float) -> void:
	var target := _target_node(elf)
	match ElfSim.step(elf, delta, target != null, GameState.elves_paused):
		ElfSim.Event.HIT:
			_hit(target, elf["position"])
		ElfSim.Event.PICKED:
			Sfx.play_at(&"thud", target.global_position, -20.0, 0.2)
			target.remove_from_group("log")
			target.queue_free()
		ElfSim.Event.DELIVER:
			var count := GameState.deliver_from_elf(elf["logs"], Wood.tally(elf, "logs"))
			ElfSim.delivered(elf, count, GameState.elves_paused)
			if count > 0:
				Sfx.play_at(&"thud", elf["position"], -14.0, 0.2)


## Der Baum oder Stamm, um den es gerade geht, oder null, wenn er nicht mehr zu haben ist.
func _target_node(elf: Dictionary) -> Node3D:
	if elf["target"] == 0 or not is_instance_id_valid(elf["target"]):
		return null
	var node := instance_from_id(elf["target"]) as Node3D
	if node == null or node.is_queued_for_deletion():
		return null
	match elf["task"]:
		ElfSim.Task.TO_TREE, ElfSim.Task.FELL:
			return node if node.is_in_group("tree") else null
		ElfSim.Task.TO_LOG, ElfSim.Task.PICK:
			return node if node.is_in_group("log") else null
	return node


func _hit(tree: Node3D, from: Vector3) -> void:
	var at := tree.global_position.move_toward(from, 0.35) + Vector3.UP * CHIP_HEIGHT
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(at) < CHIPS_RANGE:
		Fx.burst(at, Fx.CHIP_COLOR, 5, 2.2)
	Sfx.play_at(&"hit_axe", at, -16.0)
	tree.call(&"take_damage", ElfSim.hit_damage(), from)


func _show(i: int) -> void:
	var elf := _elves[i]
	var view := _views[i]
	view.logs = Wood.lineup(elf, "logs")
	view.position = elf["position"]
	view.rotation.y = elf["heading"]
	match elf["task"]:
		ElfSim.Task.TO_TREE, ElfSim.Task.TO_LOG, ElfSim.Task.TO_DROP, ElfSim.Task.TO_HOME:
			view.pose = ElfView.Pose.WALK
		ElfSim.Task.FELL:
			view.pose = ElfView.Pose.CHOP
			view.swing = elf["work"] / Balance.ELF_WORK["hit_seconds"]
		ElfSim.Task.PICK:
			view.pose = ElfView.Pose.PICK
		ElfSim.Task.REST:
			view.pose = ElfView.Pose.SIT if GameState.elves_paused else ElfView.Pose.STAND
			view.transform = hut.sit_place(i) if GameState.elves_paused else hut.stand_place(i)
		_:
			view.pose = ElfView.Pose.STAND


func _on_building_placed(_index: int) -> void:
	WalkMap.forget()
