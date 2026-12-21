extends GutTest
## Unit-Tests für die Strecke des Holz-LKW (P4-03, docs/specs/holz-lkw.md).
## Ein Hindernis ist ein Vector3 aus x, z und Radius.

const FROM := Vector2(-30.0, 0.0)
const TO := Vector2(30.0, 0.0)


func _closest(route: PackedVector2Array, point: Vector2) -> float:
	var best := INF
	for i in route.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(point, route[i], route[i + 1]).distance_to(point))
	return best


func _length(route: PackedVector2Array) -> float:
	var length := 0.0
	for i in route.size() - 1:
		length += route[i].distance_to(route[i + 1])
	return length


func test_free_way_is_a_straight_line() -> void:
	var route := TruckRoute.plan(FROM, TO, [])
	assert_eq(route[0], FROM)
	assert_eq(route[-1], TO)
	assert_almost_eq(_length(route), 60.0, 0.5)


func test_goes_around_an_obstacle_with_distance() -> void:
	var route := TruckRoute.plan(FROM, TO, [Vector3(0.0, 0.0, 4.0)])
	assert_eq(route[-1], TO)
	assert_gt(_closest(route, Vector2.ZERO), 5.5, "Vier Meter Radius und die halbe Breite des LKW")
	assert_lt(_length(route), 75.0, "Kein großer Umweg")


func test_real_forest_can_be_crossed_without_touching_a_tree() -> void:
	for world_seed: int in [20261216, 20261217, 7]:
		var trees: Array[Vector3] = []
		for tree: Dictionary in ForestPlan.trees(world_seed):
			trees.append(Vector3(tree["spot"].x, tree["spot"].y, 0.4))
		# Start und Ziel sind frei, weil dort gerodet sein muss.
		var from := Vector2(-55.0, 40.0)
		var to := Vector2(11.0, 2.0)
		trees = trees.filter(func(tree: Vector3) -> bool: return Vector2(tree.x, tree.y).distance_to(from) > 5.0)
		var route := TruckRoute.plan(from, to, trees)
		assert_eq(route[-1], to)
		var nearest := INF
		for tree in trees:
			nearest = minf(nearest, _closest(route, Vector2(tree.x, tree.y)))
		assert_gt(nearest, 1.4, "Welt %d: Abstand zum nächsten Stamm" % world_seed)


func test_blocked_goal_ends_as_near_as_possible() -> void:
	var route := TruckRoute.plan(FROM, TO, [Vector3(TO.x, TO.y, 3.0)])
	var gap := route[-1].distance_to(TO)
	assert_gt(gap, 3.0)
	assert_lt(gap, 8.0)


func test_start_inside_an_obstacle_still_gets_out() -> void:
	var route := TruckRoute.plan(FROM, TO, [Vector3(FROM.x, FROM.y, 2.0)])
	assert_eq(route[0], FROM)
	assert_eq(route[-1], TO)


func test_enclosed_goal_falls_back_to_the_straight_line() -> void:
	var wall: Array[Vector3] = []
	for i in 60:
		var angle := TAU * i / 60.0
		wall.append(Vector3(TO.x + cos(angle) * 20.0, TO.y + sin(angle) * 20.0, 1.5))
	assert_eq(TruckRoute.plan(FROM, TO, wall), PackedVector2Array([FROM, TO]), "Lieber quer durch als für immer stehen")
