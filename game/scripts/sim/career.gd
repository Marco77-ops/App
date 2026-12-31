class_name Career
## Beförderungen (P5-04, docs/specs/befoerderungen.md): sieben Stellen, jede mit ein bis drei Aufgaben. Reine Rechnung ohne
## Szenen, die Stellen stehen in Balance.CAREER.
##
## Was erledigt ist, wird nicht gemerkt, sondern jedes Mal aus dem Spielstand gelesen ("state" ist GameState). Nichts davon
## kann man wieder verlieren, deshalb reicht das.


## Wie viel von dieser Aufgabe schon geschafft ist. Fertig ist sie bei task["count"].
static func have(state: Node, task: Dictionary) -> int:
	match task["what"]:
		"felled":
			return state.felled.size()
		"sold":
			return int(state.wood_sold)
		"tool":
			return state.tool_level
		"carry":
			return state.carry_level
		"vehicle":
			return int(state.has_vehicle)
		"building":
			return state.building_count(task["type"])
		"elf":
			return Crew.count(state.buildings)
		"truck":
			return int(state.has_truck())
		"house":
			return state.houses_sold + state.building_count(HouseSim.HOUSE)
	push_warning("Unbekannte Aufgabe: %s" % task["what"])
	return 0


static func is_done(state: Node, task: Dictionary) -> bool:
	return have(state, task) >= task["count"]


## Die Stelle, die zu diesem Stand passt: die erste ab "from", auf der noch etwas zu tun ist, höchstens die letzte.
static func reached(state: Node, from := 0) -> int:
	var place := from
	while place < Balance.CAREER.size() - 1 and _all_done(state, place):
		place += 1
	return place


static func _all_done(state: Node, place: int) -> bool:
	for task: Dictionary in Balance.CAREER[place]["tasks"]:
		if not is_done(state, task):
			return false
	return true


## Alle Prämien auf dem Weg von einer Stelle zur anderen.
static func bonus(from: int, to: int) -> int:
	var sum := 0
	for place in range(from + 1, to + 1):
		sum += Balance.CAREER[place]["bonus"]
	return sum


## Die Stelle aus dem Spielstand. Fehlt sie (älterer Spielstand), ist sie kaputt oder zu niedrig, zählt der übrige Stand.
static func from_save(saved: Variant, state: Node) -> int:
	var fitting := reached(state)
	if not (saved is float or saved is int) or saved < 0 or saved >= Balance.CAREER.size():
		return fitting
	return maxi(int(saved), fitting)
