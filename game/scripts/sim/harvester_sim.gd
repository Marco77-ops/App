class_name HarvesterSim
## Der Ablauf beim Fällen mit dem Harvester (P5-02, docs/specs/maschinen.md): welcher Baum dran ist, wie weit der Kran ist
## und wo das Bündel liegt. Dazu die Fahrt mit einem Elf am Steuer. Reine Rechnung ohne Szenen, harvester.gd zeigt es an.
##
## Ein Auftrag ist ein Dictionary: "kind" (Baumart), "time" (Sekunden seit dem Klick), "sawn" und "dropped" (Stämme).

enum Phase { GRAB, SAW, TIP, LIMB }
## SAWN: Der Baum ist durch und zählt als gefällt. LOG: Ein Stamm fällt aufs Bündel. DONE: Der Kran ist frei.
enum Event { SAWN, LOG, DONE }

## So weit neben der Maschine liegt das Bündel, und so weit vor oder hinter ihrer Mitte darf es ausweichen.
const PILE_SIDE := 4.2
const PILE_ALONG: Array[float] = [0.5, 3.2, -2.6]
## So viel Platz braucht es zu Bäumen und allem anderen.
const PILE_ROOM := 1.7
## Solange die Maschine so nah steht, legt sie auf dasselbe Bündel.
const PILE_REACH := 6.5
## Stämme je Lage, von unten nach oben. Zusammen ein ganzes Bündel.
const PILE_ROWS: Array[int] = [6, 5, 4, 3, 2]
const LOG_WIDTH := 0.46
const ROW_HEIGHT := 0.39
## So nah fährt der Elf an einen Baum heran, gemessen am Kran.
const APPROACH := 0.8
## Halbe Breite der Maschine samt etwas Luft, für den Platz neben der Fahrspur.
const HALF_WIDTH := 1.7
## So weit voraus achtet der Elf auf jemanden im Weg.
const LOOK_AHEAD := 5.5


static func begin(kind: String) -> Dictionary:
	return {"kind": kind, "time": 0.0, "sawn": false, "dropped": 0}


## Sekunden für die ersten drei Schritte und für alle Stämme zusammen, in der Reihenfolge von Phase.
static func durations(kind: String) -> Array[float]:
	var numbers := Balance.HARVESTER
	var tree: Dictionary = Balance.TREE_KINDS[kind]
	return [
		numbers["grab_seconds"], numbers["saw_seconds"] * sqrt(tree["hp"] / Balance.TREE_HP), numbers["tip_seconds"],
		numbers["limb_seconds"] * tree["logs"],
	]


static func seconds_per_tree(kind: String) -> float:
	var total := 0.0
	for part in durations(kind):
		total += part
	return total


## Rechnet den Auftrag weiter und gibt zurück, was dabei passiert ist, in der richtigen Reihenfolge.
static func step(job: Dictionary, seconds: float) -> Array[Event]:
	var events: Array[Event] = []
	job["time"] += seconds
	var parts := durations(job["kind"])
	if not job["sawn"] and job["time"] >= parts[Phase.GRAB] + parts[Phase.SAW]:
		job["sawn"] = true
		events.append(Event.SAWN)
	var logs: int = Balance.TREE_KINDS[job["kind"]]["logs"]
	var limbing: float = job["time"] - parts[Phase.GRAB] - parts[Phase.SAW] - parts[Phase.TIP]
	# Der kleine Zuschlag fängt Rundungsfehler ab, sonst käme der letzte Stamm manchmal einen Schritt zu spät.
	var due := clampi(floori(limbing / Balance.HARVESTER["limb_seconds"] + 0.0001), 0, logs)
	while job["dropped"] < due:
		job["dropped"] += 1
		events.append(Event.LOG)
	if job["dropped"] == logs:
		events.append(Event.DONE)
	return events


## Wobei der Kran gerade ist: "phase" und "share", wie weit dieser Schritt ist, von 0 bis 1.
static func progress(job: Dictionary) -> Dictionary:
	var left: float = job["time"]
	var parts := durations(job["kind"])
	for phase: Phase in [Phase.GRAB, Phase.SAW, Phase.TIP]:
		if left < parts[phase]:
			return {"phase": phase, "share": left / parts[phase]}
		left -= parts[phase]
	return {"phase": Phase.LIMB, "share": clampf(left / parts[Phase.LIMB], 0.0, 1.0)}


## Der Baum, der dran ist: in Reichweite und am genauesten in Blickrichtung. -1 heißt: keiner.
static func aim(from: Vector2, look: Vector2, trees: Array[Vector2]) -> int:
	var best := -1
	var best_angle := deg_to_rad(Balance.HARVESTER["aim"])
	for i in trees.size():
		var way := trees[i] - from
		if way.length() > Balance.HARVESTER["reach"]:
			continue
		var angle := absf(look.angle_to(way))
		if angle <= best_angle:
			best = i
			best_angle = angle
	return best


## Ob der nächste Stamm noch auf dieses Bündel kommt. "lying" sagt, wie viele Stämme dort noch liegen: Hat sie jemand
## geholt, fängt ein neues an.
static func keeps_pile(pile: Dictionary, at: Vector2, lying: int) -> bool:
	return not pile.is_empty() and lying > 0 and pile["count"] < Balance.HARVESTER["bundle"] \
			and at.distance_to(pile["spot"]) <= PILE_REACH


## Ein neues Bündel neben der Maschine, am liebsten auf der Seite des Baums. "obstacles" sind Kreise aus x, z und Radius.
## "out" zeigt von der Maschine weg, so liegen die Stämme.
static func new_pile(at: Vector2, forward: Vector2, tree: Vector2, obstacles: Array[Vector3]) -> Dictionary:
	var right := Vector2(-forward.y, forward.x)
	var side := right if right.dot(tree - at) >= 0.0 else -right
	var best := {}
	var best_room := -INF
	for along in PILE_ALONG:
		for out: Vector2 in [side, -side]:
			var spot := at + out * PILE_SIDE + forward * along
			var room := INF
			for obstacle in obstacles:
				room = minf(room, spot.distance_to(Vector2(obstacle.x, obstacle.y)) - obstacle.z)
			if room >= PILE_ROOM:
				return {"spot": spot, "out": out, "count": 0}
			if room > best_room:
				best = {"spot": spot, "out": out, "count": 0}
				best_room = room
	return best


## Wo der soundsovielte Stamm im Bündel liegt: x quer zum Stamm, y die Höhe seiner Mitte.
static func pile_slot(number: int) -> Vector2:
	var row := 0
	while row < PILE_ROWS.size() - 1 and number >= PILE_ROWS[row]:
		number -= PILE_ROWS[row]
		row += 1
	return Vector2((number - (PILE_ROWS[row] - 1) / 2.0) * LOG_WIDTH, 0.23 + row * ROW_HEIGHT)


# --- Mit einem Elf am Steuer ---

## Der nächste Baum im Revier, den sonst keiner haben will. "trees" sind Einträge mit "id" und "at".
static func choose(at: Vector3, flag: Vector3, trees: Array[Dictionary], taken: Array[int]) -> Dictionary:
	var best := {}
	var best_distance := INF
	for tree in trees:
		var distance := TruckSim.flat(at).distance_to(TruckSim.flat(tree["at"]))
		if distance < best_distance and Territory.contains(flag, tree["at"]) and not taken.has(tree["id"]):
			best = tree
			best_distance = distance
	return best


static func in_reach(at: Vector3, tree: Vector3) -> bool:
	return TruckSim.flat(at).distance_to(TruckSim.flat(tree)) <= Balance.HARVESTER["reach"]


## Wohin er fährt, damit der Kran an den Baum kommt.
static func stand_for(at: Vector2, tree: Vector2) -> Vector2:
	return tree.move_toward(at, minf(Balance.HARVESTER["reach"] * APPROACH, tree.distance_to(at)))


## Fährt die Strecke entlang und gibt den neuen Ort zurück. Erreichte Punkte fallen aus "route" heraus.
static func drive(at: Vector2, route: Array[Vector2], way: float) -> Vector2:
	while way > 0.0 and not route.is_empty():
		var gap := at.distance_to(route[0])
		if gap > way:
			return at.move_toward(route[0], way)
		way -= gap
		at = route.pop_front()
	return at


## Ob jemand auf dem nächsten Stück der Strecke steht. Wer schon daneben steht und nur zurückbleibt, stört nicht.
static func is_blocked(at: Vector2, route: Array[Vector2], someone: Vector2) -> bool:
	if route.is_empty() or at.is_equal_approx(route[0]):
		return false
	var next := at.move_toward(route[0], LOOK_AHEAD)
	var closest := Geometry2D.get_closest_point_to_segment(someone, at, next)
	var ahead := (route[0] - at).normalized().dot(someone - at)
	return ahead > 0.3 and closest.distance_to(someone) < HALF_WIDTH + 0.3


## Ob man von a nach b kommt, ohne etwas zu berühren.
static func is_clear(a: Vector2, b: Vector2, obstacles: Array[Vector3], clearance := HALF_WIDTH) -> bool:
	for obstacle in obstacles:
		var center := Vector2(obstacle.x, obstacle.y)
		if Geometry2D.get_closest_point_to_segment(center, a, b).distance_to(center) < obstacle.z + clearance:
			return false
	return true
