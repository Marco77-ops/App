class_name StorageModel
## Was E am Polter tut und welcher Hinweis dazu unten steht (docs/specs/lager.md). Reine Regel ohne
## Darstellung, das Polter selbst zeigt storage.gd.

enum Action { NONE, DELIVER, TAKE }


## Ablegen geht vor: Erst wenn niemand mehr Stämme hat oder nichts mehr hineinpasst, wird geholt.
static func next_action(index: int, with_vehicle: bool) -> Action:
	var building := GameState.buildings[index]
	if _has_logs(with_vehicle) and not FactorySim.is_full(building):
		return Action.DELIVER
	if building["input"] > 0 and (_vehicle_has_room(with_vehicle) or _hands_have_room()):
		return Action.TAKE
	return Action.NONE


## Führt die Aktion aus. Gibt zurück, wie viele Stämme bewegt wurden.
static func run(index: int, with_vehicle: bool) -> int:
	match next_action(index, with_vehicle):
		Action.DELIVER:
			var moved := GameState.deliver_logs(index)
			if with_vehicle:
				moved += GameState.deliver_logs(index, true)
			if _has_logs(with_vehicle):
				GameState.toast.emit(GameState.tr("TOAST_STORAGE_FULL"))
			return moved
		Action.TAKE:
			return GameState.take_logs(index, _vehicle_has_room(with_vehicle))
	return 0


## Textschlüssel des Hinweises. Leer heißt, dass der allgemeine Hinweis gilt (zum Beispiel "Voll beladen").
static func hint(index: int, with_vehicle: bool) -> String:
	match next_action(index, with_vehicle):
		Action.DELIVER:
			return "HUD_HINT_STORE"
		Action.TAKE:
			return "HUD_HINT_TAKE_LOGS"
	var building := GameState.buildings[index]
	if FactorySim.is_full(building):
		return "HUD_HINT_STORAGE_FULL"
	return "HUD_HINT_STORAGE_EMPTY" if building["input"] == 0 else ""


static func _has_logs(with_vehicle: bool) -> bool:
	return GameState.carrying > 0 or (with_vehicle and GameState.vehicle_load > 0)


static func _vehicle_has_room(with_vehicle: bool) -> bool:
	return with_vehicle and GameState.vehicle_used() < Balance.VEHICLE["capacity"]


static func _hands_have_room() -> bool:
	return GameState.carry_used() < GameState.capacity()
