class_name ElfSim
## Was ein Elf als Nächstes tut und wie weit er damit ist (P4-01, docs/specs/elfen.md). Reine Rechnung ohne Szenen.
## Ein Elf ist ein Dictionary. elf_crew.gd zeigt ihn an und führt aus, was hier als Ereignis herauskommt.
##
## Felder: "task", "position", "heading", "logs", "target" (Nummer des Baums oder Stamms, 0 heißt keiner), "goal" (wohin
## er geht), "look" (wohin er dort schaut), "wood" (Art des Stamms, den er holt), "route" (Rest der Strecke) und "work" (angesparte Zeit für den nächsten
## Handgriff).

enum Task { SEEK, TO_TREE, FELL, WATCH, TO_LOG, PICK, TO_DROP, WAIT, TO_HOME, REST }
enum Event { NONE, HIT, PICKED, DELIVER }

## So weit steht der Elf beim Fällen neben der Mitte des Baums und beim Aufheben neben dem Stamm.
const REACH_TREE := 1.05
const REACH_LOG := 0.6
## So lange schaut er einem fallenden Baum höchstens zu. fir_tree.gd zerlegt ihn nach vier Sekunden.
const WATCH_SECONDS := 8.0
## Abstand zwischen zwei Versuchen beim Abgeben und zwischen zwei Blicken nach neuer Arbeit.
const DELIVER_SECONDS := 0.5
const THINK_SECONDS := 1.0
const TURN_SPEED := 9.0
## An der Zentrale wird auf diesem Kreis abgegeben, am Polter so weit vor oder hinter der Mitte.
const CENTRE_RADIUS := 5.0
const STORAGE_OFFSET := 2.3
const PLACE_GAP := 0.9
## Umkippen und Aufheben zusammen, für die Rechnung in income_per_minute.
const COLLECT_SECONDS := 4.0


static func create(at: Vector3, heading: float) -> Dictionary:
	return {
		"task": Task.SEEK, "position": at, "heading": heading, "logs": 0, "target": 0, "goal": at, "look": at,
		"route": PackedVector2Array(), "work": 0.0, "wood": Wood.PLAIN,
	}


## Ob choose() für diesen Elf dran ist. Wer nichts zu tun hat, schaut nur jede Sekunde nach.
static func wants_job(elf: Dictionary) -> bool:
	return elf["task"] == Task.SEEK or (_is_off(elf) and elf["work"] >= THINK_SECONDS)


## Sucht die nächste Aufgabe. Gibt true zurück, wenn der Elf dafür einen neuen Weg braucht.
## "world" beschreibt, was er sieht: "flag", "trees" und "logs" (je "id" und "at", Stämme auch "kind"), "taken" (Ziele der anderen),
## "home", "drop", "drop_look", "drop_full" und "paused".
static func choose(elf: Dictionary, world: Dictionary) -> bool:
	var paused: bool = world["paused"]
	var logs: int = elf["logs"]
	if not paused and logs < Balance.ELF_WORK["carry"]:
		var found := _nearest(elf, world, "logs", Balance.ELF_WORK["log_reach"])
		# Mit Holz in der Hand lohnt sich nur noch, was in der Nähe liegt.
		if not found.is_empty() and (logs == 0 or _distance(elf, found["at"]) <= Balance.ELF_WORK["log_reach"]):
			return _go_to(elf, Task.TO_LOG, found, REACH_LOG)
	if logs > 0 and not (paused and world["drop_full"]):
		return _go(elf, Task.TO_DROP, world["drop"], world["drop_look"])
	if not paused and logs == 0:
		var tree := _nearest(elf, world, "trees", 0.0)
		if not tree.is_empty():
			return _go_to(elf, Task.TO_TREE, tree, REACH_TREE)
	if _is_off(elf):
		elf["work"] = 0.0
		return false
	if _distance(elf, world["home"]) < 0.1:
		_begin(elf, Task.REST)
		return false
	return _go(elf, Task.TO_HOME, world["home"], world["home"])


## Rechnet den Elf weiter. "target_there" heißt, dass sein Baum noch steht oder der Stamm noch liegt. Beim Zuschauen
## heißt es, dass der Baum noch fällt.
static func step(elf: Dictionary, seconds: float, target_there: bool, paused: bool) -> Event:
	var task: Task = elf["task"]
	if paused and task in [Task.TO_TREE, Task.FELL, Task.TO_LOG, Task.PICK]:
		_begin(elf, Task.SEEK)
		return Event.NONE
	match task:
		Task.TO_TREE, Task.TO_LOG:
			if not target_there:
				_begin(elf, Task.SEEK)
			elif _walk(elf, seconds):
				_begin(elf, Task.FELL if task == Task.TO_TREE else Task.PICK)
		Task.FELL:
			# Fällt der Baum schneller als gedacht, hat der Spieler geholfen. Die Stämme holt trotzdem der Elf.
			if not target_there:
				_begin(elf, Task.WATCH)
			elif _worked(elf, seconds, Balance.ELF_WORK["hit_seconds"]):
				return Event.HIT
		Task.WATCH:
			elf["work"] += seconds
			if not target_there or elf["work"] >= WATCH_SECONDS:
				_begin(elf, Task.SEEK)
		Task.PICK:
			if not target_there:
				_begin(elf, Task.SEEK)
			elif _worked(elf, seconds, Balance.ELF_WORK["pick_seconds"]):
				Wood.add(elf, "logs", elf["wood"])
				_begin(elf, Task.SEEK)
				return Event.PICKED
		Task.TO_DROP:
			if _walk(elf, seconds):
				_begin(elf, Task.WAIT)
		Task.WAIT:
			if _worked(elf, seconds, DELIVER_SECONDS):
				return Event.DELIVER
		Task.TO_HOME:
			elf["work"] += seconds
			if _walk(elf, seconds):
				_begin(elf, Task.REST)
		Task.REST:
			elf["work"] += seconds
	return Event.NONE


## Verbucht, wie viele Stämme angenommen wurden. Mit dem Rest wartet er weiter, in der Pause geht er heim.
static func delivered(elf: Dictionary, count: int, paused: bool) -> void:
	Wood.remove(elf, "logs", count)
	if elf["logs"] <= 0 or paused:
		_begin(elf, Task.SEEK)


## Die Fahne steht woanders: Wer noch nichts in der Hand hat, sucht sich dort neue Arbeit.
static func think_again(elf: Dictionary) -> void:
	if elf["task"] in [Task.TO_TREE, Task.FELL, Task.TO_LOG]:
		_begin(elf, Task.SEEK)


## Schaden je Schlag, sodass eine Tanne "fell_seconds" dauert. Härtere Bäume dauern entsprechend länger.
static func hit_damage() -> float:
	return Balance.TREE_HP * Balance.ELF_WORK["hit_seconds"] / Balance.ELF_WORK["fell_seconds"]


## Wo der Elf mit diesem Platz sein Holz abgibt: am Polter auf der Seite, von der er kommt, sonst an der Zentrale.
static func drop_place(from: Vector3, place: int, storage: Dictionary) -> Vector3:
	var beside := (place % 4 - 1.5) * PLACE_GAP
	if storage.is_empty():
		var out := Vector3(from.x, 0.0, from.z).normalized() if TruckSim.flat(from).length() > 0.1 else Vector3.BACK
		return out.rotated(Vector3.UP, beside / CENTRE_RADIUS) * CENTRE_RADIUS
	var spot: Array = storage["position"]
	var center := Vector3(spot[0], 0.0, spot[2])
	var front := Vector3.BACK.rotated(Vector3.UP, storage["rotation"])
	if front.dot(from - center) < 0.0:
		front = -front
	return center + front * STORAGE_OFFSET + front.cross(Vector3.UP) * beside


## true, wenn es Elfen gibt und keiner von ihnen etwas zu tun findet.
static func out_of_work(elves: Array) -> bool:
	return not elves.is_empty() and elves.all(_is_off)


## Wie viele gerade mit Holz vor dem Ziel stehen.
static func waiting(elves: Array) -> int:
	return elves.filter(func(elf: Dictionary) -> bool: return elf["task"] == Task.WAIT).size()


## Was ein Elf in der Minute mit Tannen einbringt, wenn er je Runde so viele Sekunden unterwegs ist. Ohne Ausbau der Zentrale.
static func income_per_minute(way_seconds: float) -> float:
	var logs := mini(Balance.ELF_WORK["carry"], Balance.LOGS_PER_TREE)
	return logs * Balance.LOG_PRICE * 60.0 / (float(Balance.ELF_WORK["fell_seconds"]) + COLLECT_SECONDS + way_seconds)


static func _is_off(elf: Dictionary) -> bool:
	return elf["task"] == Task.TO_HOME or elf["task"] == Task.REST


static func _distance(elf: Dictionary, at: Vector3) -> float:
	return TruckSim.flat(elf["position"]).distance_to(TruckSim.flat(at))


## Das Nächste aus world[kind], das im Revier liegt (plus "extra" Meter) und das kein anderer Elf haben will.
static func _nearest(elf: Dictionary, world: Dictionary, kind: String, extra: float) -> Dictionary:
	var taken: Array[int] = world["taken"]
	var best := {}
	var best_distance := INF
	for thing: Dictionary in world[kind]:
		var distance := _distance(elf, thing["at"])
		if distance < best_distance and Territory.contains(world["flag"], thing["at"], extra) \
				and not taken.has(thing["id"]):
			best = thing
			best_distance = distance
	return best


static func _begin(elf: Dictionary, task: Task) -> void:
	elf["task"] = task
	elf["work"] = 0.0
	if task == Task.SEEK:
		elf["target"] = 0


static func _go(elf: Dictionary, task: Task, goal: Vector3, look: Vector3) -> bool:
	_begin(elf, task)
	elf["target"] = 0
	elf["goal"] = goal
	elf["look"] = look
	elf["route"] = PackedVector2Array()
	return true


## Geht zu einem Baum oder Stamm und bleibt auf der eigenen Seite davor stehen.
static func _go_to(elf: Dictionary, task: Task, thing: Dictionary, reach: float) -> bool:
	var at := Vector3(thing["at"].x, 0.0, thing["at"].z)
	var from: Vector3 = elf["position"]
	_go(elf, task, at.move_toward(from, minf(reach, _distance(elf, at))), at)
	elf["target"] = thing["id"]
	elf["wood"] = thing.get("kind", Wood.PLAIN)
	return true


## Zählt Arbeitszeit und gibt true zurück, sobald ein Handgriff fertig ist.
static func _worked(elf: Dictionary, seconds: float, needed: float) -> bool:
	_turn(elf, TruckSim.flat(elf["look"]) - TruckSim.flat(elf["position"]), seconds)
	elf["work"] += seconds
	if elf["work"] < needed:
		return false
	elf["work"] -= needed
	return true


## Geht die Strecke entlang. Gibt true zurück, wenn der Elf da ist.
static func _walk(elf: Dictionary, seconds: float) -> bool:
	var route: PackedVector2Array = elf["route"]
	var at := TruckSim.flat(elf["position"])
	var left: float = Balance.ELF_WORK["speed"] * seconds
	while left > 0.0 and not route.is_empty():
		var gap := at.distance_to(route[0])
		if gap > left:
			_turn(elf, route[0] - at, seconds)
			at = at.move_toward(route[0], left)
			break
		left -= gap
		at = route[0]
		route.remove_at(0)
	elf["route"] = route
	elf["position"] = Vector3(at.x, 0.0, at.y)
	return route.is_empty()


## Die Figur schaut nach +Z, deshalb ist die Drehung der Winkel von dort zur Richtung.
static func _turn(elf: Dictionary, way: Vector2, seconds: float) -> void:
	if way.length() > 0.01:
		elf["heading"] = rotate_toward(elf["heading"], atan2(way.x, way.y), TURN_SPEED * seconds)
