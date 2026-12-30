class_name WalkMap
## Wege für die Elfen um Bäume, Felsen und Gebäude herum (P4-01, docs/specs/elfen.md). Benutzt die Wegsuche des
## Holz-LKW mit weniger Abstand. Alle Elfen teilen sich dasselbe Raster, das alle paar Sekunden neu entsteht.

## Platz zwischen der Mitte des Elfs und einem Hindernis. Findet sich damit kein Weg, geht es enger.
const CLEARANCES: Array[float] = [0.8, 0.45]
const WIDE_CLEARANCES: Array[float] = [HarvesterSim.HALF_WIDTH, 1.2]
const TREE_RADIUS := 0.4
## Die Zentrale samt Ecken.
const CENTRE_RADIUS := 3.9
## So alt darf das Raster werden. In der Zwischenzeit gefällte Bäume gelten noch als Hindernis, das stört nicht.
const MAX_AGE_MS := 3000

static var _grids: Array[AStarGrid2D] = []
static var _built_at := 0


## Der Weg von from nach to durch die Welt, wie sie gerade ist.
static func route(tree: SceneTree, from: Vector3, to: Vector3) -> PackedVector2Array:
	if _grids.is_empty() or Time.get_ticks_msec() - _built_at > MAX_AGE_MS:
		_grids = grids(obstacles(tree))
		_built_at = Time.get_ticks_msec()
	return path(TruckSim.flat(from), TruckSim.flat(to), _grids)


## Der Weg für den Harvester mit einem Elf am Steuer. Er ist breiter, und der Spieler zählt als Hindernis. Meist ist die
## gerade Linie frei, das Raster kostet zu viel, um es für jedes kurze Stück zu bauen.
static func wide_route(tree: SceneTree, from: Vector2, to: Vector2, driver: Node3D) -> Array[Vector2]:
	var around := obstacles(tree, driver)
	var player: Node3D = tree.get_first_node_in_group("player")
	if player != null:
		around.append(_circle(player.global_position, 0.6))
	var result: Array[Vector2] = []
	if HarvesterSim.is_clear(from, to, around):
		result.append(to)
		return result
	for clearance in WIDE_CLEARANCES:
		var points := TruckRoute.path(TruckRoute.grid(around, clearance), from, to)
		if not points.is_empty():
			result.assign(points)
			return result
	result.append(to)
	return result


## Nach einem Neubau und in einer neuen Welt muss das Raster sofort stimmen.
static func forget() -> void:
	_grids = []


static func grids(obstacles: Array[Vector3]) -> Array[AStarGrid2D]:
	var result: Array[AStarGrid2D] = []
	for clearance in CLEARANCES:
		result.append(TruckRoute.grid(obstacles, clearance))
	return result


## Das letzte Stück bis genau ans Ziel geht der Elf immer, denn er stellt sich dicht an Bäume und Stapel.
## Gibt es keinen Weg, geht er geradeaus. Das ist besser als ein Elf, der für immer steht.
static func path(from: Vector2, to: Vector2, by_clearance: Array[AStarGrid2D]) -> PackedVector2Array:
	for grid in by_clearance:
		var points := TruckRoute.path(grid, from, to)
		if points.is_empty():
			continue
		if points[-1] != to:
			points.append(to)
		return points
	return PackedVector2Array([from, to])


## Alles, worum ein Elf herumgeht, als Vector3 aus x, z und Radius. "except" ist ein Fahrzeug, das nicht mitzählt.
static func obstacles(tree: SceneTree, except: Node3D = null) -> Array[Vector3]:
	var found: Array[Vector3] = [Vector3(0.0, 0.0, CENTRE_RADIUS)]
	for fir: Node3D in tree.get_nodes_in_group("tree"):
		found.append(_circle(fir.global_position, TREE_RADIUS))
	for rock: Node3D in tree.get_nodes_in_group("rock"):
		found.append(_circle(rock.global_position, rock.get_meta(&"radius")))
	for foot: Node3D in tree.get_nodes_in_group("mast"):
		found.append(_circle(foot.global_position, foot.get_meta(&"radius")))
	for building: Building in tree.get_nodes_in_group("building"):
		for part in building.footprint():
			found.append(_circle(building.to_global(Vector3(part.x, 0.0, part.y)), part.z))
	for vehicle: Node3D in tree.get_nodes_in_group("drivable"):
		if vehicle == except:
			continue
		for z: float in [-1.4, 0.0, 1.4]:
			found.append(_circle(vehicle.to_global(Vector3(0.0, 0.0, z)), 1.2))
	if GameState.sled_parked:
		found.append(_circle(GameState.sled_position, 1.0))
	return found


static func _circle(at: Vector3, radius: float) -> Vector3:
	return Vector3(at.x, at.z, radius)
