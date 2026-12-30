extends GutTest
## Unit-Tests für das, was die Seilbahn in der Welt tut (P5-03), soweit es ohne Fenster prüfbar ist.

const TEST_SAVE := "user://unit_test_ropeway_views_save.json"
const PATH: PackedVector2Array = [Vector2(0.0, 40.0), Vector2(20.0, 40.0), Vector2(20.0, 50.0)]
const EYE := Vector3(0.0, 1.6, 0.0)

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	_remove_save()
	GameState.new_game()


func after_all() -> void:
	_remove_save()
	GameState.save_path = _real_save_path


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _building(type: String, x: float, z: float) -> Dictionary:
	return {"type": type, "position": [x, 0.0, z], "rotation": 0.0, "input": 0, "output": 0, "progress": 0.0, "level": 0}


func _list(items: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(items)
	return typed


## Polter und Sägewerk mit einer Seilbahn dazwischen, wie sie in der Welt steht.
func _show() -> Ropeway:
	GameState.buildings = _list([_building("storage", -5.0, 40.0), _building("sawmill", 25.0, 50.0)])
	GameState.buildings[0]["rope"] = RopewaySim.create(PATH)
	var ropeway := Ropeway.new()
	ropeway.index = 0
	add_child_autofree(ropeway)
	return ropeway


func _hang(kind: String, count: int, at: float) -> Dictionary:
	var item := {"good": "logs", "count": 0, "at": at}
	Wood.add(item, "count", kind, count)
	GameState.buildings[0]["rope"]["loads"].append(item)
	return item


# --- Aussuchen ---

func test_the_building_in_the_middle_of_the_view_is_picked() -> void:
	var buildings := _list([_building("storage", -20.0, -30.0), _building("sawmill", 20.0, -30.0)])
	assert_eq(RopewayMode.pick(EYE, Vector3(-0.55, 0.0, -0.83), buildings), 0)
	assert_eq(RopewayMode.pick(EYE, Vector3(0.55, 0.0, -0.83), buildings), 1)
	assert_eq(RopewayMode.pick(EYE, Vector3(0.0, 0.0, 1.0), buildings), -1, "Hinter ihm liegt nichts")


func test_looking_a_little_past_it_is_enough_even_from_afar() -> void:
	var far := _list([_building("sawmill", 0.0, -140.0)])
	assert_eq(RopewayMode.pick(EYE, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(3.0)), far), 0)
	assert_eq(RopewayMode.pick(EYE, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(6.0)), far), -1)
	var near := _list([_building("sawmill", 0.0, -12.0)])
	assert_eq(RopewayMode.pick(EYE, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(20.0)), near), 0)


func test_huts_and_flags_cannot_be_picked() -> void:
	assert_eq(RopewayMode.pick(EYE, Vector3.FORWARD, _list([_building("elf_hut", 0.0, -12.0)])), -1)


# --- In der Welt ---

func test_every_leg_is_an_obstacle_for_elves_and_vehicles() -> void:
	_show()
	var feet := get_tree().get_nodes_in_group("mast")
	assert_eq(feet.size(), RopewaySim.masts(PATH).size() * 2)
	var circles := WalkMap.obstacles(get_tree(), null)
	for foot: Node3D in feet:
		assert_true(circles.any(func(circle: Vector3) -> bool:
			return Vector2(circle.x, circle.y).distance_to(TruckSim.flat(foot.global_position)) < 0.01))
		assert_almost_eq(foot.global_position.y, 0.0, 0.01)


func test_each_hook_shows_what_it_carries() -> void:
	var ropeway := _show()
	_hang("oak", 3, 15.0)
	_hang("fir", 2, 9.0)
	ropeway._process(0.1)
	var hooks: Array = ropeway.get("_hooks")
	assert_eq(hooks.size(), 2)
	var shown := func(hook: RopewayHook) -> int:
		return (hook.get("_logs") as Array).filter(func(log: Node3D) -> bool: return log.visible).size()
	assert_eq(hooks.map(shown), [3, 2])


func test_hooks_keep_their_goods_when_the_first_is_unloaded() -> void:
	var ropeway := _show()
	_hang("oak", 3, 15.0)
	var second := _hang("fir", 2, 9.0)
	ropeway._process(0.1)
	var hook: RopewayHook = ropeway.get("_hooks")[1]
	GameState.buildings[0]["rope"]["loads"].pop_front()
	ropeway._process(0.1)
	assert_eq(ropeway.get("_hooks"), [hook])
	assert_same(hook.item, second)
	GameState.buildings[0]["rope"]["loads"].clear()
	ropeway._process(0.1)
	assert_false(hook.visible)
	_hang("birch", 1, 0.0)
	ropeway._process(0.1)
	assert_same(ropeway.get("_hooks")[0].item, GameState.buildings[0]["rope"]["loads"][0])


func test_goods_hang_above_all_heads_and_come_down_at_the_ends() -> void:
	var ropeway := _show()
	var item := _hang("fir", 3, 0.0)
	var end := RopewaySim.length(PATH)
	for at: float in [0.0, end / 2.0, end]:
		item["at"] = at
		ropeway._process(0.1)
		var goods: Node3D = (ropeway.get("_hooks")[0] as RopewayHook).get("_goods")
		var height := goods.global_position.y - 2.0 * RopewayHook.LOG_RADIUS
		if at > 0.0 and at < end:
			assert_gt(height, 3.4, "Der LKW passt darunter durch")
		else:
			assert_between(height, 0.0, 1.5, "Hier wird von Hand auf- und abgeladen")


func test_masts_reach_the_goods_only_on_the_outside() -> void:
	assert_gt(Ropeway.SIDE, Ropeway.HEAD + Ropeway.LEG + 0.5, "Die Ware fährt am Mast vorbei, nicht hindurch")
