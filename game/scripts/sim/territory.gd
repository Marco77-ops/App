class_name Territory
## Fahne und Revier der Elfen (P4-01, docs/specs/elfen.md): Jede Hütte hat eine Fahne, ihre Elfen arbeiten im
## Kreis darum. Reine Rechnung ohne Szenen. Der Ort der Fahne steht als "flag" bei der Hütte in GameState.buildings.

## Hier steht die Fahne nach dem Bauen, von der Hütte aus gesehen.
const FLAG_OFFSET := Vector3(-4.0, 0.0, 2.6)
## So viel Platz braucht die Fahne zu Bäumen, Gebäuden und zur Zentrale, in Metern.
const DISTANCE_TREE := 1.0
const DISTANCE_BUILDING := 4.0
const DISTANCE_CENTRE := 8.0
## Unter diesem Namen und der Nummer der Hütte startet der Bau-Umriss für die Fahne.
const BUILD_PREFIX := "elf_flag:"


static func default_flag(hut_at: Vector3, turn: float) -> Vector3:
	return hut_at + FLAG_OFFSET.rotated(Vector3.UP, turn)


## Ob ein Ort im Revier liegt. "extra" macht den Kreis so viele Meter größer.
static func contains(flag: Vector3, at: Vector3, extra := 0.0) -> bool:
	return TruckSim.flat(flag).distance_to(TruckSim.flat(at)) <= Balance.ELF_WORK["radius"] + extra


static func spot_is_free(spot: Vector2, trees: Array[Vector2], buildings: Array[Vector2]) -> bool:
	var half := Balance.WORLD_SIZE / 2.0
	if spot.length() < DISTANCE_CENTRE or absf(spot.x) > half or absf(spot.y) > half:
		return false
	for tree in trees:
		if spot.distance_to(tree) < DISTANCE_TREE:
			return false
	for building in buildings:
		if spot.distance_to(building) < DISTANCE_BUILDING:
			return false
	return true


static func build_type(hut: int) -> String:
	return BUILD_PREFIX + str(hut)


## Zu welcher Hütte die Fahne gehört, die gerade gesetzt wird. -1 heißt: Hier wird etwas anderes gebaut.
static func hut_of(type: String) -> int:
	return int(type.trim_prefix(BUILD_PREFIX)) if type.begins_with(BUILD_PREFIX) else -1
