class_name RopewayRoute
## Sucht der Seilbahn einen Weg zwischen zwei Gebäuden (P5-03, docs/specs/foerderstrecken.md). Benutzt das Raster des
## Holz-LKW. Reine Rechnung: Die Hindernisse kommen von außen, jedes ist ein Vector3 aus x, z und Radius.

## Platz zwischen Seil und Hindernis. Findet sich damit kein Weg, geht es enger.
const CLEARANCES: Array[float] = [1.7, 1.2]
## Wo der letzte Mast stehen darf, vom Gebäude aus gesehen (x, z): links und rechts über den Stapeln. Links kommt die Ware
## an, rechts geht sie weg.
const DOCKS := {
	"storage": [Vector2(-4.7, 0.0), Vector2(4.9, 0.0)],
	"sawmill": [Vector2(-5.0, 0.0), Vector2(5.0, 0.0)],
	"carpentry": [Vector2(-5.6, 1.0), Vector2(6.4, 0.6)],
	HouseSim.WORKS: [Vector2(-7.4, 2.6), Vector2(8.2, 2.6)],
}
## An Sägewerk und Schreinerei liegen links andere Stapel als rechts. Die falsche Seite gibt es nur, wenn das so viele
## Meter spart.
const SIDES_MATTER: Array[String] = ["sawmill", "carpentry"]
const WRONG_SIDE := 8.0
## Jede Ecke braucht einen Mast. Stehen zwei näher beieinander als CROWDED Meter, sucht sich die Strecke höchstens
## CORNER_SEARCH Zellen weiter eine einzige dafür. Für eine Ecke weniger darf sie CORNER_COST Meter länger sein.
const CROWDED := 10.0
const CORNER_SEARCH := 6
const CORNER_COST := 3.0
## So weit um den letzten Mast gilt das eigene Gebäude nicht als Hindernis, solange es nach außen geht.
const DOCK_FREE := 3.4


## Die Strecke mit allen Ecken, von Mast zu Mast. Leer heißt: Es gibt keine. "own" sind die Umrisse der beiden Gebäude,
## "taken" die Enden anderer Seilbahnen.
static func plan(from: Dictionary, to: Dictionary, around: Array[Vector3], own: Array[Vector3],
		taken: Array[Vector2] = []) -> PackedVector2Array:
	var starts := docks(from)
	var ends := docks(to)
	for clearance in CLEARANCES:
		var grid := TruckRoute.grid(around, clearance)
		_block_own(grid, own, clearance, [[from, starts], [to, ends]])
		var best := PackedVector2Array()
		var best_cost := INF
		for i in starts.size():
			for n in ends.size():
				if _is_taken(starts[i], taken) or _is_taken(ends[n], taken):
					continue
				var extra := _wrong_side(from, i == 0) + _wrong_side(to, n == 1)
				if starts[i].distance_to(ends[n]) + extra >= best_cost or not _is_open(grid, starts[i]) or not _is_open(grid, ends[n]):
					continue
				var path := TruckRoute.path(grid, starts[i], ends[n])
				if path.is_empty():
					continue
				path = _merge_corners(grid, path)
				var cost := RopewaySim.length(path) + extra + CORNER_COST * (path.size() - 2)
				if cost < best_cost:
					best = path
					best_cost = cost
		if not best.is_empty():
			return best
	return PackedVector2Array()


## Wo an diesem Gebäude eine Seilbahn enden kann, in der Welt.
static func docks(building: Dictionary) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for dock: Vector2 in DOCKS[building["type"]]:
		var turned := Vector3(dock.x, 0.0, dock.y).rotated(Vector3.UP, building["rotation"])
		found.append(Vector2(building["position"][0] + turned.x, building["position"][2] + turned.z))
	return found


## Alle Seilbahnen als Reihe von Hindernissen. Zwei dürfen sich nicht kreuzen, sonst stieße die Ware zusammen.
static func along(buildings: Array[Dictionary]) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for building in buildings:
		if not building.has("rope"):
			continue
		var path := RopewaySim.points(building["rope"])
		for i in path.size() - 1:
			var parts := maxi(1, ceili(path[i].distance_to(path[i + 1])))
			for n in parts + 1:
				var at := path[i].lerp(path[i + 1], float(n) / parts)
				found.append(Vector3(at.x, at.y, 1.0))
	return found


## Die Enden aller Seilbahnen.
static func taken(buildings: Array[Dictionary]) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for building in buildings:
		if building.has("rope"):
			var path := RopewaySim.points(building["rope"])
			found.append(path[0])
			found.append(path[-1])
	return found


## Macht aus zwei Ecken dicht beieinander eine, sonst stünden dort lauter Masten im Weg.
static func _merge_corners(grid: AStarGrid2D, path: PackedVector2Array) -> PackedVector2Array:
	var i := 1
	while i < path.size() - 2:
		var gap := path[i].distance_to(path[i + 1])
		# Auch am Anfang und Ende steht ein Mast.
		if i == 1:
			gap = minf(gap, path[0].distance_to(path[1]))
		if i == path.size() - 3:
			gap = minf(gap, path[-2].distance_to(path[-1]))
		var corner := _shared_corner(grid, path, i) if gap < CROWDED else Vector2.INF
		if corner == Vector2.INF:
			i += 1
			continue
		path[i] = corner
		path.remove_at(i + 1)
		i = maxi(1, i - 1)
	return path


## Der Punkt, der die Ecken i und i + 1 mit dem kürzesten Umweg ersetzt, oder Vector2.INF.
static func _shared_corner(grid: AStarGrid2D, path: PackedVector2Array, i: int) -> Vector2:
	var before := path[i - 1]
	var after := path[i + 2]
	var middle := Vector2i(((path[i] + path[i + 1]) / 2.0 / TruckRoute.CELL).round())
	var best := Vector2.INF
	var best_way := INF
	for x in range(-CORNER_SEARCH, CORNER_SEARCH + 1):
		for y in range(-CORNER_SEARCH, CORNER_SEARCH + 1):
			var at := Vector2(middle + Vector2i(x, y)) * TruckRoute.CELL
			var way := before.distance_to(at) + at.distance_to(after)
			if way < best_way and TruckRoute.in_sight(grid, before, at) and TruckRoute.in_sight(grid, at, after):
				best = at
				best_way = way
	return best


static func _is_taken(dock: Vector2, taken_docks: Array[Vector2]) -> bool:
	return taken_docks.any(func(other: Vector2) -> bool: return other.distance_to(dock) < 3.0)


static func _wrong_side(building: Dictionary, wrong: bool) -> float:
	return WRONG_SIDE if wrong and building["type"] in SIDES_MATTER else 0.0


## Ob der letzte Mast hier stehen kann. Die Wegsuche wiche sonst auf die nächste freie Zelle aus.
static func _is_open(grid: AStarGrid2D, dock: Vector2) -> bool:
	var cell := Vector2i((dock / TruckRoute.CELL).round())
	return grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)


## Sperrt die beiden Gebäude selbst, bis auf den Platz vor ihren Enden. "sides" sind Paare aus Gebäude und dessen Enden.
static func _block_own(grid: AStarGrid2D, own: Array[Vector3], clearance: float, sides: Array) -> void:
	for circle in own:
		var center := Vector2(circle.x, circle.y)
		var radius := circle.z + clearance
		var low := Vector2i(((center - Vector2.ONE * radius) / TruckRoute.CELL).round())
		var high := Vector2i(((center + Vector2.ONE * radius) / TruckRoute.CELL).round())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				var cell := Vector2i(x, y)
				var at := Vector2(cell) * TruckRoute.CELL
				if grid.is_in_boundsv(cell) and center.distance_to(at) < radius and not _is_dock_space(at, sides):
					grid.set_point_solid(cell)


static func _is_dock_space(at: Vector2, sides: Array) -> bool:
	for side: Array in sides:
		var middle := Vector2(side[0]["position"][0], side[0]["position"][2])
		var along_x := Vector3.RIGHT.rotated(Vector3.UP, side[0]["rotation"])
		for dock: Vector2 in side[1]:
			var outward := Vector2(along_x.x, along_x.z)
			if outward.dot(dock - middle) < 0.0:
				outward = -outward
			if at.distance_to(dock) < DOCK_FREE and outward.dot(at - dock) > -TruckRoute.CELL * 0.75:
				return true
	return false
