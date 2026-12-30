class_name Cargo
## Was der Spieler trägt und was auf Schlitten und Rückewagen liegt: Stämme, Bretter und Möbel teilen sich denselben Platz
## (P5-01, docs/specs/schreinerei.md). Reine Rechnung ohne Szenen.
##
## Ein Ort ist ein Dictionary aus Ware und Schlüssel, der Behälter dazu ist GameState. Der Holz-LKW hat für jede Ware
## eigene Plätze und braucht deshalb nur die Schlüssel.

const HAND := {"logs": "carrying", "boards": "carrying_boards", "furniture": "carrying_furniture"}
const VEHICLE := {"logs": "vehicle_load", "boards": "vehicle_boards", "furniture": "vehicle_furniture"}
const SLED := {"logs": "sled_load", "boards": "sled_boards", "furniture": "sled_furniture"}
const TRUCK := {"logs": "logs", "boards": "boards", "furniture": "furniture"}
## Unter diesem Schlüssel steht der Preis je Ware in Balance.TREE_KINDS.
const PRICES := {"logs": "log_price", "boards": "board_price", "furniture": "furniture_price"}


## Belegter Platz, gezählt in Stämmen.
static func used(holder: Variant, place: Dictionary) -> int:
	return holder[place["logs"]] + ceili(float(holder[place["boards"]]) / Balance.BOARDS_PER_SLOT) \
			+ holder[place["furniture"]] * Balance.SLOTS_PER_FURNITURE


## Wie viele Stücke dieser Ware noch dazupassen, wenn insgesamt Platz für "capacity" Stämme ist.
static func room(holder: Variant, place: Dictionary, good: String, capacity: int) -> int:
	if good == "boards":
		var bulky: int = holder[place["logs"]] + holder[place["furniture"]] * Balance.SLOTS_PER_FURNITURE
		return maxi(0, (capacity - bulky) * Balance.BOARDS_PER_SLOT - holder[place["boards"]])
	var free := maxi(0, capacity - used(holder, place))
	@warning_ignore("integer_division")
	return free / Balance.SLOTS_PER_FURNITURE if good == "furniture" else free


## Lädt von einem Ort zum anderen, so viel wie passt. Gibt zurück, wie viele Stücke es waren.
static func move(holder: Variant, from: Dictionary, to: Dictionary, capacity: int) -> int:
	var moved := 0
	for good: String in from:
		var count := mini(holder[from[good]], room(holder, to, good, capacity))
		moved += Wood.move(holder, from[good], holder, to[good], count)
	return moved


static func is_empty(holder: Variant, place: Dictionary) -> bool:
	return place.values().all(func(key: String) -> bool: return holder[key] == 0)


## Was alles zusammen wert ist, ohne den Faktor der Zentrale.
static func value(holder: Variant, place: Dictionary) -> int:
	var sum := 0
	for good: String in place:
		sum += Wood.value(holder, place[good], PRICES[good])
	return sum
