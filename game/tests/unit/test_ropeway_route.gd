extends GutTest
## Unit-Tests dafür, welchen Weg eine Seilbahn nimmt (P5-03). Die Regeln stehen in docs/specs/foerderstrecken.md.

const NONE: Array[Vector3] = []


func _building(type: String, x: float, z: float, turn := 0.0) -> Dictionary:
	return {"type": type, "position": [x, 0.0, z], "rotation": turn, "input": 0, "output": 0, "progress": 0.0, "level": 0}


func _circles(items: Array) -> Array[Vector3]:
	var typed: Array[Vector3] = []
	typed.assign(items)
	return typed


## Grob die Umrisse der beiden Gebäude, wie sie auch die Welt nennt.
func _own(from: Dictionary, to: Dictionary) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for building: Dictionary in [from, to]:
		for x: float in [-2.5, 0.0, 2.5]:
			found.append(Vector3(building["position"][0] + x, building["position"][2], 2.0))
	return found


func _plan(from: Dictionary, to: Dictionary, around := NONE, taken: Array[Vector2] = []) -> PackedVector2Array:
	return RopewayRoute.plan(from, to, around, _own(from, to), taken)


func _closest(path: PackedVector2Array, point: Vector2) -> float:
	var best := INF
	for i in path.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1]).distance_to(point))
	return best


func test_a_free_way_is_a_straight_line_between_the_facing_sides() -> void:
	var path := _plan(_building("storage", -20.0, 40.0), _building("sawmill", 20.0, 40.0))
	assert_eq(path.size(), 2)
	assert_almost_eq(path[0].x, -20.0 + RopewayRoute.DOCKS["storage"][1].x, 0.01, "Rechts am Polter")
	assert_almost_eq(path[1].x, 20.0 + RopewayRoute.DOCKS["sawmill"][0].x, 0.01, "Links am Sägewerk")


func test_it_goes_around_trees_and_never_through_them() -> void:
	var trees: Array = []
	for z in range(30, 46, 2):
		trees.append(Vector3(0.0, z, 0.9))
	var path := _plan(_building("storage", -20.0, 40.0), _building("sawmill", 20.0, 40.0), _circles(trees))
	assert_gt(path.size(), 2)
	for tree: Vector3 in trees:
		assert_gt(_closest(path, Vector2(tree.x, tree.y)), 1.9)


func test_around_one_big_obstacle_there_is_only_one_corner() -> void:
	var path := _plan(_building("storage", -20.0, 40.0), _building("sawmill", 20.0, 40.0), _circles([Vector3(0.0, 40.0, 3.0)]))
	assert_eq(path.size(), 3, "Jede Ecke mehr wäre ein Mast mehr: %s" % path)
	assert_gt(_closest(path, Vector2(0.0, 40.0)), 4.0)


func test_it_does_not_cross_its_own_buildings() -> void:
	# Das Ziel steht genau dahinter, und beide schauen in dieselbe Richtung.
	var from := _building("sawmill", 0.0, 40.0)
	var to := _building("carpentry", 0.0, 80.0)
	var path := _plan(from, to)
	assert_false(path.is_empty())
	for part in _own(from, to):
		assert_gt(_closest(path, Vector2(part.x, part.y)), part.z)


func test_walled_in_there_is_no_way() -> void:
	var wall: Array = []
	for i in 40:
		var at := Vector2.from_angle(TAU * i / 40.0) * 16.0
		wall.append(Vector3(-20.0 + at.x, 40.0 + at.y, 1.5))
	assert_true(_plan(_building("storage", -20.0, 40.0), _building("sawmill", 20.0, 40.0), _circles(wall)).is_empty())


func test_a_side_that_is_taken_is_not_used_twice() -> void:
	var from := _building("sawmill", 0.0, 40.0)
	var to := _building("carpentry", 40.0, 40.0)
	var first := _plan(from, to)
	var second := _plan(from, to, NONE, [first[0]] as Array[Vector2])
	assert_gt(first[0].distance_to(second[0]), 5.0)


func test_goods_leave_the_sawmill_on_the_side_of_the_boards_if_it_costs_little() -> void:
	var path := _plan(_building("sawmill", 0.0, 0.0), _building("carpentry", 3.0, 60.0))
	assert_almost_eq(path[0].x, RopewayRoute.DOCKS["sawmill"][1].x, 0.01)


func test_docks_turn_with_the_building() -> void:
	var docks := RopewayRoute.docks(_building("sawmill", 10.0, 20.0, PI))
	assert_almost_eq(docks[0].x, 15.0, 0.01)
	assert_almost_eq(docks[1].x, 5.0, 0.01)


func test_other_ropeways_count_as_obstacles() -> void:
	var from := _building("storage", -40.0, 40.0)
	from["rope"] = RopewaySim.create([Vector2(0.0, 0.0), Vector2(10.0, 0.0)] as PackedVector2Array)
	var buildings: Array[Dictionary] = [from]
	var circles := RopewayRoute.along(buildings)
	assert_gte(circles.size(), 8)
	for circle in circles:
		assert_almost_eq(circle.y, 0.0, 0.001)
		assert_between(circle.x, 0.0, 10.0)
