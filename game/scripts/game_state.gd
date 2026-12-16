extends Node
## Globaler Spielzustand (Autoload "GameState").
## Hier liegen Geld, Werkzeuge und alle Balancing-Zahlen an einem Ort.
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

const LOG_PRICE := 5
const SAVE_VERSION := 1
const START_POSITION := Vector3(0.0, 0.1, 11.0)

## Werkzeuge: Schaden pro Schlag und Schläge pro Sekunde.
## "style" bestimmt Aussehen, Animation und Ton (siehe tool_view.gd und sfx.gd).
const TOOLS: Array[Dictionary] = [
	{"name": "Nagelfeile", "damage": 1.0, "rate": 4.0, "cost": 0, "style": "file"},
	{"name": "Handsäge", "damage": 3.0, "rate": 3.0, "cost": 40, "style": "saw"},
	{"name": "Axt", "damage": 10.0, "rate": 1.5, "cost": 220, "style": "axe"},
	{"name": "Kettensäge", "damage": 6.0, "rate": 10.0, "cost": 1000, "style": "chainsaw"},
]

## Tragekapazität: wie viele Stämme man gleichzeitig schleppen kann.
const CARRY: Array[Dictionary] = [
	{"name": "Bloße Hände", "capacity": 3, "cost": 0},
	{"name": "Rodelschlitten", "capacity": 10, "cost": 80},
	{"name": "Großer Schlitten", "capacity": 30, "cost": 450},
]

var money := 0
var tool_level := 0
var carry_level := 0
var carrying := 0
var trees_total := 0
var trees_left := 0
var near_hut := false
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
	# Tastenbelegung im Code, damit project.godot klein und lesbar bleibt.
	_add_key(&"move_forward", KEY_W)
	_add_key(&"move_back", KEY_S)
	_add_key(&"move_left", KEY_A)
	_add_key(&"move_right", KEY_D)
	_add_key(&"sprint", KEY_SHIFT)
	_add_key(&"interact", KEY_E)
	_add_key(&"drop", KEY_G)
	if not load_game():
		new_game()


func _add_key(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)


func current_tool() -> Dictionary:
	return TOOLS[tool_level]


func capacity() -> int:
	return CARRY[carry_level]["capacity"]


func next_tool() -> Dictionary:
	return TOOLS[tool_level + 1] if tool_level + 1 < TOOLS.size() else {}


func next_carry() -> Dictionary:
	return CARRY[carry_level + 1] if carry_level + 1 < CARRY.size() else {}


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
		toast.emit("Kahlschlag! Kein Baum steht mehr.")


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
	var earned := carrying * LOG_PRICE
	money += earned
	carrying = 0
	toast.emit("+%d €" % earned)
	sold.emit(earned)
	changed.emit()


func buy_tool() -> void:
	var item := next_tool()
	if item.is_empty() or money < item["cost"]:
		return
	money -= item["cost"]
	tool_level += 1
	bought.emit(item["name"])
	toast.emit("Neu: %s" % item["name"])
	changed.emit()


func buy_carry() -> void:
	var item := next_carry()
	if item.is_empty() or money < item["cost"]:
		return
	money -= item["cost"]
	carry_level += 1
	bought.emit(item["name"])
	toast.emit("Neu: %s" % item["name"])
	changed.emit()


## Setzt alles auf Anfang und würfelt einen neuen Wald.
func new_game() -> void:
	money = 0
	tool_level = 0
	carry_level = 0
	carrying = 0
	felled.clear()
	player_position = START_POSITION
	world_seed = randi()
	changed.emit()


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"money": money,
		"tool_level": tool_level,
		"carry_level": carry_level,
		"carrying": carrying,
		"world_seed": world_seed,
		"felled": felled,
		"player": [player_position.x, player_position.y, player_position.z],
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Spielstand konnte nicht gespeichert werden: %s" % save_path)
		return
	file.store_string(JSON.stringify(data))


## Lädt den Spielstand. Gibt false zurück, wenn es keinen brauchbaren gibt.
func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	# JSON.parse statt JSON.parse_string: Eine kaputte Datei soll kein Engine-Fehler sein.
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(FileAccess.get_file_as_string(save_path)) == OK else null
	if not parsed is Dictionary or int(parsed.get("version", 0)) != SAVE_VERSION:
		push_warning("Spielstand ist unlesbar oder veraltet und wird ignoriert.")
		return false
	var data: Dictionary = parsed
	money = int(data.get("money", 0))
	tool_level = clampi(int(data.get("tool_level", 0)), 0, TOOLS.size() - 1)
	carry_level = clampi(int(data.get("carry_level", 0)), 0, CARRY.size() - 1)
	carrying = clampi(int(data.get("carrying", 0)), 0, capacity())
	world_seed = int(data.get("world_seed", 0))
	felled.clear()
	for index: Variant in data.get("felled", []):
		felled.append(int(index))
	var spot: Array = data.get("player", [])
	player_position = Vector3(spot[0], spot[1], spot[2]) if spot.size() == 3 else START_POSITION
	changed.emit()
	return true
