class_name Crew
## Rechnet zusammen, wie viele Elfen es gibt, wo noch Platz ist und was sie kosten (P4-02,
## docs/specs/elfenhuette.md). Reine Rechnung ohne Szenen. Den Zustand hält GameState.


## Alle eingestellten Elfen in allen Hütten.
static func count(buildings: Array[Dictionary]) -> int:
	var total := 0
	for building in buildings:
		total += building.get("elves", 0)
	return total


## Alle Plätze für Elfen, in Hütten und eigenen Häusern.
static func places(buildings: Array[Dictionary]) -> int:
	var total := 0
	for building in buildings:
		total += Balance.BUILDINGS[building["type"]].get("places", 0)
	return total


## Freie Plätze in diesem Gebäude. Wo keine Elfen wohnen, sind es immer null.
static func free_places(building: Dictionary) -> int:
	return Balance.BUILDINGS[building["type"]].get("places", 0) - building.get("elves", 0)


## Was so viele Elfen an einem Zahltag kosten.
static func wages(elves: int) -> int:
	return elves * Balance.ELF["wage"]
