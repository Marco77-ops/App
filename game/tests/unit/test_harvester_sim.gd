extends GutTest
## Unit-Tests für den Ablauf beim Fällen mit dem Harvester und für die Fahrt mit einem Elf (docs/specs/maschinen.md).

const STEP := 1.0 / 60.0


func _run(kind: String) -> Array[HarvesterSim.Event]:
	var job := HarvesterSim.begin(kind)
	var events: Array[HarvesterSim.Event] = []
	for i in 600:
		events.append_array(HarvesterSim.step(job, STEP))
		if events.has(HarvesterSim.Event.DONE):
			return events
	return events


func test_every_kind_gives_exactly_its_logs_after_it_is_sawn() -> void:
	for kind: String in Balance.TREE_KINDS:
		var events := _run(kind)
		assert_eq(events[0], HarvesterSim.Event.SAWN, kind)
		assert_eq(events.count(HarvesterSim.Event.SAWN), 1, kind)
		assert_eq(events.count(HarvesterSim.Event.LOG), Balance.TREE_KINDS[kind]["logs"], kind)
		assert_eq(events[-1], HarvesterSim.Event.DONE, kind)


func test_one_big_step_loses_nothing() -> void:
	var events := HarvesterSim.step(HarvesterSim.begin("pine"), 60.0)
	assert_eq(events.count(HarvesterSim.Event.LOG), Balance.TREE_KINDS["pine"]["logs"])
	assert_eq(events[0], HarvesterSim.Event.SAWN)
	assert_eq(events[-1], HarvesterSim.Event.DONE)


func test_a_fir_takes_two_seconds_and_an_oak_less_than_with_the_chainsaw() -> void:
	assert_almost_eq(HarvesterSim.seconds_per_tree("fir"), 2.15, 0.01)
	assert_between(HarvesterSim.seconds_per_tree("oak"), 2.8, 3.5)
	var saw: Dictionary = Balance.TOOLS[-1]
	assert_lt(HarvesterSim.seconds_per_tree("oak"), Balance.TREE_KINDS["oak"]["hp"] / (saw["damage"] * saw["rate"]) / 2.0)


func test_progress_goes_through_all_phases_in_order() -> void:
	var job := HarvesterSim.begin("fir")
	var seen: Array[int] = []
	while not HarvesterSim.step(job, STEP).has(HarvesterSim.Event.DONE):
		var now := HarvesterSim.progress(job)
		assert_between(float(now["share"]), 0.0, 1.0)
		if seen.is_empty() or seen[-1] != now["phase"]:
			seen.append(now["phase"])
	assert_eq(seen, [HarvesterSim.Phase.GRAB, HarvesterSim.Phase.SAW, HarvesterSim.Phase.TIP, HarvesterSim.Phase.LIMB])


func test_aim_takes_the_tree_closest_to_the_line_of_sight() -> void:
	var trees: Array[Vector2] = [Vector2(2.0, -5.0), Vector2(0.3, -9.0), Vector2(0.0, 5.0)]
	assert_eq(HarvesterSim.aim(Vector2.ZERO, Vector2.UP, trees), 1)
	assert_eq(HarvesterSim.aim(Vector2.ZERO, Vector2.DOWN, trees), 2)


func test_aim_ignores_what_is_too_far_or_beside() -> void:
	var reach: float = Balance.HARVESTER["reach"]
	assert_eq(HarvesterSim.aim(Vector2.ZERO, Vector2.UP, [Vector2(0.0, -reach - 0.1)]), -1)
	assert_eq(HarvesterSim.aim(Vector2.ZERO, Vector2.UP, [Vector2(5.0, 0.0)]), -1)
	assert_eq(HarvesterSim.aim(Vector2.ZERO, Vector2.UP, []), -1)


func test_pile_lies_on_the_side_of_the_tree() -> void:
	var pile := HarvesterSim.new_pile(Vector2.ZERO, Vector2.UP, Vector2(6.0, -4.0), [])
	assert_gt(pile["spot"].x, 3.0)
	assert_eq(pile["out"], Vector2.RIGHT)
	assert_lt(HarvesterSim.new_pile(Vector2.ZERO, Vector2.UP, Vector2(-6.0, -4.0), [])["spot"].x, -3.0)


func test_pile_avoids_obstacles_as_long_as_there_is_room() -> void:
	var first: Vector2 = HarvesterSim.new_pile(Vector2.ZERO, Vector2.UP, Vector2(6.0, 0.0), [])["spot"]
	var tree := Vector3(first.x, first.y, 0.4)
	var other := HarvesterSim.new_pile(Vector2.ZERO, Vector2.UP, Vector2(6.0, 0.0), [tree])
	assert_gt(other["spot"].distance_to(first), HarvesterSim.PILE_ROOM)
	# Ist nirgends Platz, gibt es trotzdem ein Bündel.
	assert_false(HarvesterSim.new_pile(Vector2.ZERO, Vector2.UP, Vector2(6.0, 0.0), [Vector3(0.0, 0.0, 30.0)]).is_empty())


func test_pile_is_kept_until_it_is_full_far_away_or_gone() -> void:
	var pile := {"spot": Vector2(4.0, 0.0), "out": Vector2.RIGHT, "count": 5}
	assert_true(HarvesterSim.keeps_pile(pile, Vector2.ZERO, 5))
	assert_false(HarvesterSim.keeps_pile(pile, Vector2.ZERO, 0), "abgeholt")
	assert_false(HarvesterSim.keeps_pile(pile, Vector2(-10.0, 0.0), 5), "zu weit weg")
	pile["count"] = Balance.HARVESTER["bundle"]
	assert_false(HarvesterSim.keeps_pile(pile, Vector2.ZERO, 20), "voll")
	assert_false(HarvesterSim.keeps_pile({}, Vector2.ZERO, 0))


func test_pile_slots_never_overlap() -> void:
	var total := 0
	for row in HarvesterSim.PILE_ROWS:
		total += row
	assert_eq(total, Balance.HARVESTER["bundle"], "Die Lagen ergeben genau ein Bündel")
	for a in total:
		for b in a:
			assert_gt(HarvesterSim.pile_slot(a).distance_to(HarvesterSim.pile_slot(b)), 0.43)


# --- Elf am Steuer ---

func test_elf_takes_the_nearest_free_tree_in_the_territory() -> void:
	var trees: Array[Dictionary] = [
		{"id": 1, "at": Vector3(3.0, 0.0, 0.0)}, {"id": 2, "at": Vector3(6.0, 0.0, 0.0)},
		{"id": 3, "at": Vector3(-Balance.ELF_WORK["radius"] - 1.0, 0.0, 0.0)},
	]
	assert_eq(HarvesterSim.choose(Vector3.ZERO, Vector3.ZERO, trees, [])["id"], 1)
	assert_eq(HarvesterSim.choose(Vector3.ZERO, Vector3.ZERO, trees, [1])["id"], 2)
	assert_eq(HarvesterSim.choose(Vector3(-30.0, 0.0, 0.0), Vector3.ZERO, trees, [1, 2]), {}, "außerhalb des Reviers")


func test_elf_stops_where_the_crane_reaches_the_tree() -> void:
	var stand := HarvesterSim.stand_for(Vector2(30.0, 0.0), Vector2.ZERO)
	assert_true(HarvesterSim.in_reach(Vector3(stand.x, 0.0, stand.y), Vector3.ZERO))
	assert_gt(stand.x, 4.0, "Er fährt nicht in den Baum")
	assert_eq(HarvesterSim.stand_for(Vector2(2.0, 0.0), Vector2.ZERO), Vector2(2.0, 0.0), "Steht er schon nah, bleibt er")


func test_driving_follows_the_route() -> void:
	var route: Array[Vector2] = [Vector2(4.0, 0.0), Vector2(4.0, 4.0)]
	assert_eq(HarvesterSim.drive(Vector2.ZERO, route, 5.0), Vector2(4.0, 1.0))
	assert_eq(route.size(), 1)
	assert_eq(HarvesterSim.drive(Vector2(4.0, 1.0), route, 50.0), Vector2(4.0, 4.0))
	assert_true(route.is_empty())


func test_someone_ahead_blocks_but_not_beside_or_behind() -> void:
	var route: Array[Vector2] = [Vector2(20.0, 0.0)]
	assert_true(HarvesterSim.is_blocked(Vector2.ZERO, route, Vector2(4.0, 0.5)))
	assert_false(HarvesterSim.is_blocked(Vector2.ZERO, route, Vector2(4.0, 3.0)), "daneben")
	assert_false(HarvesterSim.is_blocked(Vector2.ZERO, route, Vector2(-1.0, 0.0)), "dahinter")
	assert_false(HarvesterSim.is_blocked(Vector2.ZERO, route, Vector2(12.0, 0.0)), "noch weit weg")
	assert_false(HarvesterSim.is_blocked(Vector2.ZERO, [], Vector2(1.0, 0.0)), "ohne Strecke")


func test_clear_way_needs_room_on_both_sides() -> void:
	assert_true(HarvesterSim.is_clear(Vector2.ZERO, Vector2(10.0, 0.0), [Vector3(5.0, 2.5, 0.4)]))
	assert_false(HarvesterSim.is_clear(Vector2.ZERO, Vector2(10.0, 0.0), [Vector3(5.0, 1.5, 0.4)]))
