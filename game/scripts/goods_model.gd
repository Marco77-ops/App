class_name GoodsModel
## Was E an Schreinerei und Fertighaus-Werk tut und welcher Hinweis dazu unten steht (docs/specs/schreinerei.md). Reine
## Regel ohne Darstellung, die Gebäude selbst zeigen carpentry.gd und house_works.gd.

enum Action { NONE, DELIVER, TAKE, PLACE, KEEP, SELL }


## Abgeben geht immer vor, wie an den übrigen Gebäuden.
static func next_action(index: int, with_vehicle: bool) -> Action:
	var building := GameState.buildings[index]
	if _can_deliver(building, with_vehicle):
		return Action.DELIVER
	if building["type"] != HouseSim.WORKS:
		var has_room := _has_room(Cargo.HAND, GameState.capacity()) or _vehicle_has_room(with_vehicle)
		return Action.TAKE if building["output"] > 0 and has_room else Action.NONE
	if HouseSim.is_ready(building) and (building["kept"] or HouseSim.may_keep(GameState.buildings)):
		return Action.PLACE
	if building["kept"]:
		return Action.SELL
	return Action.KEEP if HouseSim.may_keep(GameState.buildings) else Action.NONE


## Führt die Aktion aus. Gibt zurück, wie viele Stücke dabei bewegt wurden.
static func run(index: int, with_vehicle: bool) -> int:
	match next_action(index, with_vehicle):
		Action.DELIVER:
			var moved := GameState.deliver_goods(index)
			if with_vehicle:
				moved += GameState.deliver_goods(index, true)
			return moved
		Action.TAKE:
			return GameState.take_furniture(index, _vehicle_has_room(with_vehicle))
		Action.PLACE:
			# Vorgemerkt, bevor der Umriss kommt: So holt es niemand ab, während man einen Platz sucht.
			GameState.keep_house(index, true)
			GameState.build_requested.emit(HouseSim.HOUSE)
		Action.KEEP:
			GameState.keep_house(index, true)
			GameState.toast.emit(GameState.tr("TOAST_HOUSE_KEPT"))
		Action.SELL:
			GameState.keep_house(index, false)
			GameState.toast.emit(GameState.tr("TOAST_HOUSE_FOR_SALE"))
	return 0


## Textschlüssel des Hinweises oder ein fertiger Text.
static func hint(index: int, with_vehicle: bool) -> String:
	var building := GameState.buildings[index]
	var is_works: bool = building["type"] == HouseSim.WORKS
	match next_action(index, with_vehicle):
		Action.DELIVER:
			return "HUD_HINT_DELIVER_GOODS" if is_works else "HUD_HINT_DELIVER_BOARDS"
		Action.TAKE:
			return "HUD_HINT_TAKE_FURNITURE"
		Action.PLACE:
			return "HUD_HINT_PLACE_HOUSE"
		Action.KEEP:
			return "HUD_HINT_KEEP_HOUSE"
		Action.SELL:
			return "HUD_HINT_SELL_HOUSE"
	if is_works:
		return "HUD_HINT_WORKS_LIMIT"
	if building["output"] > 0:
		return "HUD_HINT_NO_ROOM_FURNITURE"
	var kind := FactorySim.next_kind(building)
	if kind == "":
		return "HUD_HINT_CARPENTRY_EMPTY"
	return GameState.tr("HUD_HINT_CARPENTRY_WORKING") % [
		GameState.tr(Balance.TREE_KINDS[kind]["name"]), GameState.tr(Balance.TREE_KINDS[kind]["furniture"]),
	]


static func _can_deliver(building: Dictionary, with_vehicle: bool) -> bool:
	for good: String in ["boards", "furniture"]:
		var brought: int = GameState.get(Cargo.HAND[good]) + (GameState.get(Cargo.VEHICLE[good]) if with_vehicle else 0)
		if brought > 0 and FactorySim.room_for(building, good) > 0:
			return true
	return false


static func _vehicle_has_room(with_vehicle: bool) -> bool:
	return with_vehicle and _has_room(Cargo.VEHICLE, Balance.VEHICLE["capacity"])


static func _has_room(place: Dictionary, capacity: int) -> bool:
	return Cargo.room(GameState, place, "furniture", capacity) > 0
