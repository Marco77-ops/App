class_name Trinkets
## Die Sammelobjekte (P3-13, docs/specs/sammelobjekte.md): zwölf Schmuckstücke, die an Bäumen hängen.
## Reine Regeln ohne Szenen: welches Stück in welchem Baum hängt und wo es liegt, wenn der gefällt ist.

## Alle Stücke mit ihrem Textschlüssel. Unter diesen Namen stehen sie im Spielstand.
const PIECES := {
	"ball": "TRINKET_BALL", "straw_star": "TRINKET_STRAW_STAR", "bell": "TRINKET_BELL",
	"candy_cane": "TRINKET_CANDY_CANE", "nutcracker": "TRINKET_NUTCRACKER", "gingerbread": "TRINKET_GINGERBREAD",
	"candle": "TRINKET_CANDLE", "present": "TRINKET_PRESENT", "snowman": "TRINKET_SNOWMAN", "sock": "TRINKET_SOCK",
	"pickle": "TRINKET_PICKLE", "star": "TRINKET_STAR",
}
## Dieses hängt nah an der Zentrale, das andere ganz außen. Die übrigen werden gemischt.
const FIRST := "ball"
const LAST := "star"
## So weit neben der Mitte des Stumpfs landet ein Stück, in Metern.
const BESIDE_STUMP := 1.5
## So viel Platz braucht ein Stück im Schnee.
const RADIUS := 0.4
## Der goldene Winkel. Damit liegt jedes Stück in einer anderen Himmelsrichtung als die davor.
const TURN := 2.399963


## Welches Stück in welchem Baum hängt: Name des Stücks und Nummer des Baums im Waldplan. Hängt nur am Startwert der Welt.
## Eigener Zufall, damit kein Baum deswegen woanders steht.
static func place(plan: Array[Dictionary], world_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 4
	var start := rng.randf() * TAU
	var trees: Array[int] = []
	var near := _nearest_tree(plan, Vector2.from_angle(start) * Balance.TRINKETS["first"], trees, true)
	if near < 0:
		return {}
	trees.append(near)
	var steps := PIECES.size() - 2
	for i in steps + 1:
		var way := Vector2.from_angle(start + (i + 1) * TURN + rng.randf_range(-0.2, 0.2))
		# Die Welt ist ein Quadrat, also zählt der Abstand wie dort. So kommen auch die Ecken dran.
		var depth := lerpf(Balance.TRINKETS["from"], Balance.TRINKETS["to"], float(i) / steps)
		var tree := _nearest_tree(plan, way * depth / maxf(absf(way.x), absf(way.y)), trees)
		if tree >= 0:
			trees.append(tree)
	return _hand_out(plan, trees, rng)


## Verteilt die Stücke auf die Bäume. Der erste Baum ist der an der Zentrale.
static func _hand_out(plan: Array[Dictionary], trees: Array[int], rng: RandomNumberGenerator) -> Dictionary:
	var result := {FIRST: trees.pop_front()}
	if trees.is_empty():
		return result
	var furthest := trees[0]
	for tree in trees:
		if _depth(plan[tree]["spot"]) > _depth(plan[furthest]["spot"]):
			furthest = tree
	trees.erase(furthest)
	var pieces: Array = PIECES.keys().filter(func(piece: String) -> bool: return piece != FIRST and piece != LAST)
	for tree in trees:
		var pick := rng.randi_range(0, pieces.size() - 1)
		result[pieces[pick]] = tree
		pieces.remove_at(pick)
	result[LAST] = furthest
	return result


static func _depth(spot: Vector2) -> float:
	return maxf(absf(spot.x), absf(spot.y))


## Der nächste Baum, in dem noch nichts hängt, oder -1. Goldene Bäume fallen schon von selbst auf.
static func _nearest_tree(plan: Array[Dictionary], point: Vector2, taken: Array[int], only_fir := false) -> int:
	var best := -1
	var best_distance := INF
	for i in plan.size():
		var tree := plan[i]
		var distance := point.distance_squared_to(tree["spot"])
		if distance < best_distance and not tree["golden"] and not taken.has(i) \
				and (not only_fir or tree["kind"] == Wood.PLAIN):
			best = i
			best_distance = distance
	return best


## Wo das Stück neben seinem Stumpf liegt: auf der Seite zur Zentrale, von dort kommt man meistens. Ist da kein Platz, an der
## nächsten freien Stelle. Jedes Hindernis ist ein Vector3 aus x, z und Radius.
static func rest_spot(tree_spot: Vector2, obstacles: Array[Vector3]) -> Vector2:
	var way := -tree_spot.normalized() if tree_spot.length() > 0.01 else Vector2.DOWN
	for ring in range(0, 40):
		var reach := BESIDE_STUMP + ring * 0.5
		for i in 16:
			# Abwechselnd links und rechts davon, damit die Seite zur Zentrale so lange wie möglich gewinnt.
			var turn := TAU / 16.0 * ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0)
			var spot := tree_spot + way.rotated(turn) * reach
			if is_free(spot, obstacles):
				return spot
	return tree_spot + way * BESIDE_STUMP


## Ob an dieser Stelle ein Stück liegen kann.
static func is_free(spot: Vector2, obstacles: Array[Vector3]) -> bool:
	for thing in obstacles:
		if spot.distance_to(Vector2(thing.x, thing.y)) < thing.z + RADIUS:
			return false
	return true


static func is_complete(found: Array[String]) -> bool:
	return found.size() >= PIECES.size()


## Gefundene Stücke aus dem Spielstand. Was es nicht gibt oder doppelt ist, fällt weg.
static func from_save(saved: Variant) -> Array[String]:
	var found: Array[String] = []
	if not saved is Array:
		push_warning("Gefundene Schmuckstücke im Spielstand sind unlesbar und werden übergangen.")
		return found
	for piece: Variant in saved:
		if piece is String and PIECES.has(piece) and not found.has(piece):
			found.append(piece)
	return found
