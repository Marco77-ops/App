extends Node
## Globaler Spielzustand (Autoload "GameState").
## Hier liegt, was der Spieler gerade hat: Geld, Werkzeug, Ladung, gefällte Bäume.
## Die Spielzahlen (Preise, Schaden) stehen in data/balance.gd.
## Andere Skripte lesen von hier und hören auf die Signale.

signal changed
signal toast(text: String)
signal log_picked
signal sold(amount: int)
signal bought(item_name: String)
## Etwas Schweres ist aufgeschlagen (z. B. ein Baum). Der Spieler wackelt je nach Entfernung.
signal impact(position: Vector3, strength: float)
## Jemand möchte, dass jetzt gespeichert wird (zum Beispiel das Menü vor dem Beenden).
## Die Hauptszene hört darauf, weil nur sie die Position des Spielers kennt.
signal save_requested

const SAVE_VERSION := 1
const START_POSITION := Vector3(0.0, 0.1, 11.0)

var money := 0
var tool_level := 0
var carry_level := 0
var carrying := 0
var trees_total := 0
var trees_left := 0
var near_hut := false
## Rückewagen: ob er gekauft ist, was er geladen hat und wo er steht (Drehung in Radiant).
var has_vehicle := false
var vehicle_load := 0
var vehicle_position := Balance.VEHICLE_START
var vehicle_rotation := 0.0
## true, solange der Spieler im Fahrzeug sitzt. Wird nicht gespeichert.
var driving := false
## true, solange der Spieler nah genug am Fahrzeug steht, um einzusteigen oder aufzuladen.
var near_vehicle := false
## true, solange ein Menü offen ist. Der Spieler steht dann still.
var menu_open := false
## true, solange das Hauptmenü zu sehen ist. Die Anzeige im Spiel blendet sich dann aus.
var in_main_menu := false

## Der Wald entsteht aus diesem Startwert, damit er nach dem Laden gleich aussieht.
var world_seed := 0
## Nummern der schon gefällten Bäume (Reihenfolge beim Pflanzen).
var felled: Array[int] = []
var player_position := START_POSITION
## Wohin gespeichert wird. Tests setzen hier eine eigene Datei.
var save_path := "user://savegame.json"


func _ready() -> void:
	Texts.register()
	InputSetup.register()
	if not load_game():
		new_game()


func current_tool() -> Dictionary:
	return Balance.TOOLS[tool_level]


func capacity() -> int:
	return Balance.CARRY[carry_level]["capacity"]


func next_tool() -> Dictionary:
	return Balance.TOOLS[tool_level + 1] if tool_level + 1 < Balance.TOOLS.size() else {}


func next_carry() -> Dictionary:
	return Balance.CARRY[carry_level + 1] if carry_level + 1 < Balance.CARRY.size() else {}


func register_trees(total: int, left: int) -> void:
	trees_total = total
	trees_left = left
	changed.emit()


func tree_felled(index: int) -> void:
	if index >= 0 and not felled.has(index):
		felled.append(index)
	trees_left -= 1
	changed.emit()
	if trees_left == 0:
		toast.emit(tr("TOAST_CLEAR_CUT"))


## Versucht, einen Stamm aufzunehmen. Gibt false zurück, wenn man voll beladen ist.
func add_log() -> bool:
	if carrying >= capacity():
		return false
	carrying += 1
	log_picked.emit()
	changed.emit()
	return true


## Legt alles ab, was man trägt. Gibt zurück, wie viele Stämme es waren.
func drop_all() -> int:
	var count := carrying
	carrying = 0
	if count > 0:
		changed.emit()
	return count


func sell_carried() -> void:
	if carrying == 0:
		return
	var earned := carrying * Balance.LOG_PRICE
	money += earned
	carrying = 0
	toast.emit(tr("TOAST_EARNED") % earned)
	sold.emit(earned)
	changed.emit()


func buy_tool() -> void:
	var item := next_tool()
	if item.is_empty() or money < item["cost"]:
		return
	money -= item["cost"]
	tool_level += 1
	bought.emit(item["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(item["name"]))
	changed.emit()


func buy_carry() -> void:
	var item := next_carry()
	if item.is_empty() or money < item["cost"]:
		return
	money -= item["cost"]
	carry_level += 1
	bought.emit(item["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(item["name"]))
	changed.emit()


func buy_vehicle() -> void:
	var item := Balance.VEHICLE
	if has_vehicle or money < item["cost"]:
		return
	money -= item["cost"]
	has_vehicle = true
	vehicle_load = 0
	vehicle_position = Balance.VEHICLE_START
	vehicle_rotation = 0.0
	bought.emit(item["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(item["name"]))
	changed.emit()


## Legt getragene Stämme auf den Rückewagen, bis er voll ist. Gibt zurück, wie viele es waren.
func load_vehicle() -> int:
	if not has_vehicle:
		return 0
	var count := mini(carrying, Balance.VEHICLE["capacity"] - vehicle_load)
	if count <= 0:
		return 0
	carrying -= count
	vehicle_load += count
	changed.emit()
	return count


func sell_vehicle_load() -> void:
	if vehicle_load == 0:
		return
	var earned := vehicle_load * Balance.LOG_PRICE
	money += earned
	vehicle_load = 0
	toast.emit(tr("TOAST_EARNED") % earned)
	sold.emit(earned)
	changed.emit()


## Setzt alles auf Anfang und würfelt einen neuen Wald.
func new_game() -> void:
	money = 0
	tool_level = 0
	carry_level = 0
	carrying = 0
	has_vehicle = false
	vehicle_load = 0
	vehicle_position = Balance.VEHICLE_START
	vehicle_rotation = 0.0
	driving = false
	near_vehicle = false
	felled.clear()
	player_position = START_POSITION
	world_seed = randi()
	changed.emit()


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game() -> void:
	SaveFile.write(save_path, {
		"version": SAVE_VERSION,
		"money": money,
		"tool_level": tool_level,
		"carry_level": carry_level,
		"carrying": carrying,
		"world_seed": world_seed,
		"felled": felled,
		"player": [player_position.x, player_position.y, player_position.z],
		"has_vehicle": has_vehicle,
		"vehicle_load": vehicle_load,
		"vehicle": [vehicle_position.x, vehicle_position.y, vehicle_position.z, vehicle_rotation],
	})


## Lädt den Spielstand. Gibt false zurück, wenn es keinen brauchbaren gibt.
func load_game() -> bool:
	if not has_save():
		return false
	var data := SaveFile.read(save_path)
	if int(data.get("version", 0)) != SAVE_VERSION:
		push_warning("Spielstand ist unlesbar oder veraltet und wird ignoriert.")
		return false
	money = int(data.get("money", 0))
	tool_level = clampi(int(data.get("tool_level", 0)), 0, Balance.TOOLS.size() - 1)
	carry_level = clampi(int(data.get("carry_level", 0)), 0, Balance.CARRY.size() - 1)
	carrying = clampi(int(data.get("carrying", 0)), 0, capacity())
	world_seed = int(data.get("world_seed", 0))
	felled.clear()
	for index: Variant in data.get("felled", []):
		felled.append(int(index))
	var spot: Array = data.get("player", [])
	player_position = Vector3(spot[0], spot[1], spot[2]) if spot.size() == 3 else START_POSITION
	has_vehicle = bool(data.get("has_vehicle", false))
	vehicle_load = clampi(int(data.get("vehicle_load", 0)), 0, Balance.VEHICLE["capacity"]) if has_vehicle else 0
	var parked: Array = data.get("vehicle", [])
	vehicle_position = Vector3(parked[0], parked[1], parked[2]) if parked.size() == 4 else Balance.VEHICLE_START
	vehicle_rotation = float(parked[3]) if parked.size() == 4 else 0.0
	driving = false
	near_vehicle = false
	changed.emit()
	return true
