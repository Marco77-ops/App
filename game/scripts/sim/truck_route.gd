class_name TruckRoute
## Sucht dem Holz-LKW eine Strecke um Bäume, Felsen und Gebäude herum (docs/specs/holz-lkw.md).
## Reine Rechnung: Die Hindernisse kommen von außen, jedes ist ein Vector3 aus x, z und Radius.

## So viel Platz bleibt zwischen Fahrzeugmitte und Hindernis. Findet sich damit kein Weg, geht es enger.
const CLEARANCES: Array[float] = [2.6, 1.9]
## Kantenlänge einer Rasterzelle in Metern.
const CELL := 1.0
## So weit wird um ein verstelltes Ziel herum nach einem freien Platz gesucht, in Zellen.
const SEARCH_CELLS := 12
## So weit vor und hinter einer Ecke beginnt der Bogen, in Metern.
const CORNER := 4.0
const CORNER_POINTS := 5


## Die Strecke von from nach to. Ist das Ziel verstellt, endet sie am nächsten freien Platz.
## Gibt es gar keinen Weg, ist es die gerade Linie. Quer durch ist besser als ein LKW, der für immer steht.
static func plan(from: Vector2, to: Vector2, obstacles: Array[Vector3]) -> PackedVector2Array:
	for clearance in CLEARANCES:
		var route := path(grid(obstacles, clearance), from, to)
		if not route.is_empty():
			return _round_corners(route)
	return PackedVector2Array([from, to])


## Der Weg durch ein fertiges Raster, mit Ecken statt Bögen. Leer heißt: Es gibt keinen.
static func path(grid: AStarGrid2D, from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _nearest_free(grid, _cell(from))
	var goal := _nearest_free(grid, _cell(to))
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(goal):
		return PackedVector2Array()
	var cells := grid.get_id_path(start, goal)
	if cells.is_empty():
		return PackedVector2Array()
	var points := PackedVector2Array([from])
	for i in range(1, cells.size() - 1):
		points.append(Vector2(cells[i]) * CELL)
	points.append(to if goal == _cell(to) else Vector2(goal) * CELL)
	return _straighten(grid, points)


## Raster der Welt, in dem alles gesperrt ist, was näher als "clearance" an einem Hindernis liegt.
static func grid(obstacles: Array[Vector3], clearance: float) -> AStarGrid2D:
	var half := ceili(Balance.WORLD_SIZE / 2.0 / CELL) + 4
	var result := AStarGrid2D.new()
	result.region = Rect2i(-half, -half, half * 2 + 1, half * 2 + 1)
	result.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	result.update()
	for obstacle in obstacles:
		var center := Vector2(obstacle.x, obstacle.y)
		var radius := obstacle.z + clearance
		var low := _cell(center - Vector2.ONE * radius)
		var high := _cell(center + Vector2.ONE * radius)
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				var cell := Vector2i(x, y)
				if result.is_in_boundsv(cell) and center.distance_to(Vector2(cell) * CELL) < radius:
					result.set_point_solid(cell)
	return result


static func _cell(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).round())


## Die nächste freie Zelle, oder eine außerhalb des Rasters, wenn es in der Nähe keine gibt.
static func _nearest_free(grid: AStarGrid2D, cell: Vector2i) -> Vector2i:
	var best := grid.region.position - Vector2i.ONE
	var best_distance := INF
	for x in range(-SEARCH_CELLS, SEARCH_CELLS + 1):
		for y in range(-SEARCH_CELLS, SEARCH_CELLS + 1):
			var other := cell + Vector2i(x, y)
			var distance := Vector2(x, y).length()
			if distance < best_distance and grid.is_in_boundsv(other) and not grid.is_point_solid(other):
				best = other
				best_distance = distance
	return best


## Das Raster kennt nur acht Richtungen. Hier fallen alle Punkte weg, die man in Sichtlinie überspringen kann.
static func _straighten(grid: AStarGrid2D, points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array([points[0]])
	for i in range(2, points.size()):
		if not in_sight(grid, result[-1], points[i]):
			result.append(points[i - 1])
	result.append(points[-1])
	return result


## Ob zwischen zwei Punkten alles frei ist.
static func in_sight(grid: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	var samples := ceili(a.distance_to(b) / (CELL * 0.5))
	for i in samples + 1:
		var cell := _cell(a.lerp(b, float(i) / maxi(samples, 1)))
		if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
			return false
	return true


## Macht aus jeder Ecke einen Bogen, damit der LKW nicht ruckartig die Richtung wechselt.
static func _round_corners(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array([points[0]])
	for i in range(1, points.size() - 1):
		var corner := points[i]
		var enter := corner.move_toward(points[i - 1], minf(CORNER, corner.distance_to(points[i - 1]) / 2.0))
		var leave := corner.move_toward(points[i + 1], minf(CORNER, corner.distance_to(points[i + 1]) / 2.0))
		for step in CORNER_POINTS:
			var t := float(step) / (CORNER_POINTS - 1)
			result.append(enter.lerp(corner, t).lerp(corner.lerp(leave, t), t))
	result.append(points[-1])
	return result
