class_name ElfHouse
extends ElfHut
## Ein Fertighaus, das der Spieler behalten und aufgestellt hat (P5-01, docs/specs/schreinerei.md). Darin wohnen vier
## Elfen. Fahne, Bank, Schild und Einstellen sind wie an der Elfen-Hütte, nur das Haus sieht anders aus.

## Etwas zurückgesetzt, damit davor dieselbe Bank Platz hat.
const HOUSE_AT := Vector3(-0.2, 0.0, -0.5)


func _build_cabin() -> void:
	var own := 0
	for i in index:
		if GameState.buildings[i]["type"] == HouseSim.HOUSE:
			own += 1
	add_house(self, own)
	_add_collision(HouseModel.SIZE, HOUSE_AT)


func footprint() -> Array[Vector3]:
	var found := super()
	found.append(Vector3(HOUSE_AT.x - 1.3, HOUSE_AT.z, 2.2))
	found.append(Vector3(HOUSE_AT.x + 1.3, HOUSE_AT.z, 2.2))
	return found


## Haus, Bank und Schild für den Bau-Umriss. "look" ist das Aussehen aus HouseModel.LOOKS.
static func build_house_model(parent: Node3D, look: int) -> void:
	add_house(parent, look)
	build_front(parent)


static func add_house(parent: Node3D, look: int) -> void:
	var house := HouseModel.new(look)
	house.position = HOUSE_AT
	parent.add_child(house)
