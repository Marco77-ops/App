extends GutTest
## Unit-Tests für die Kulisse: Felsen alter Spielstände bleiben liegen, und kein Berg ragt in den Wald.

const SCENERY := preload("res://scripts/scenery.gd")

var _seed_before: int


func before_each() -> void:
	_seed_before = GameState.world_seed


func after_each() -> void:
	GameState.world_seed = _seed_before


func _build(world_seed: int) -> Node3D:
	GameState.world_seed = world_seed
	return add_child_autofree(SCENERY.new())


func _rocks(scenery: Node3D) -> Array[Node]:
	return scenery.get_children().filter(func(node: Node) -> bool: return node.is_in_group("rock"))


## Fingerabdruck der 45 Felsen von vor P4-11. Der Holz-LKW und die Elfen planen ihre Wege um sie herum.
func test_old_rocks_stay_where_they_were() -> void:
	var before := {20261216: "79625285d544223ab864dfc5607ca88f", 7: "af3724450893b1daa9437c38f67f2e7f"}
	for world_seed: int in before:
		var text := ""
		for rock: Node3D in _rocks(_build(world_seed)).slice(0, SCENERY.CORE_ROCK_COUNT):
			text += "%.3f %.3f %.3f\n" % [rock.position.x, rock.position.z, rock.get_meta(&"radius")]
		assert_eq(text.md5_text(), before[world_seed], "Welt %d" % world_seed)


func test_new_rocks_lie_only_around_the_old_forest() -> void:
	var rocks := _rocks(_build(7))
	assert_eq(rocks.size(), SCENERY.CORE_ROCK_COUNT + SCENERY.OUTER_ROCK_COUNT)
	for rock: Node3D in rocks.slice(SCENERY.CORE_ROCK_COUNT):
		var out := maxf(absf(rock.position.x), absf(rock.position.z))
		assert_between(out, Balance.CORE_SIZE / 2.0, Balance.WORLD_SIZE / 2.0)


func test_no_mountain_reaches_into_the_forest() -> void:
	for node in _build(7).get_children():
		if node is MeshInstance3D:
			var foot := maxf(node.scale.x, node.scale.z)
			assert_gt(TruckSim.flat(node.position).length() - foot, Balance.WORLD_SIZE / 2.0 * sqrt(2.0) - 0.1)
