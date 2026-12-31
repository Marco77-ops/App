class_name DevTools
## Abkürzungen zum Testen: Geld geben, Zeit vorspulen, fertige Spielstände laden
## (docs/specs/testabkuerzungen.md). Hier stehen nur die Regeln. Tasten und Anzeige liegen in
## dev_overlay.gd.
##
## Drei Sicherungen: Es gibt die Abkürzungen nur in Entwickler-Builds, jede wirkt erst, wenn der
## Testmodus eingeschaltet ist, und ab der ersten Abkürzung speichert das Spiel in eine eigene
## Datei. Der echte Spielstand bekommt davon nichts mit.

## Hauptschalter. Mit false gibt es die Abkürzungen nirgends mehr, auch nicht im Editor.
const ENABLED := true
## So viel Geld gibt eine Abkürzung.
const MONEY_STEP := 1000
## So viel schneller läuft das Spiel beim Vorspulen.
const FAST_FORWARD := 4.0
const DEFAULT_TEST_SAVE := "user://savegame_test.json"

## Die fertigen Spielstände entstehen immer in derselben Welt, damit jeder dasselbe sieht.
const PRESET_SEED := 20261217
## Hier steht das Sägewerk der fertigen Spielstände (x und z), rechts hinter der Zentrale.
const SAWMILL_SPOT := Vector2(20.0, -12.0)
## Polter, Hütte, Fahne, Schild des Ladeplatzes und beide Maschinen für den Spielstand mit "machines".
const STORAGE_SPOT := Vector3(0.0, 0.0, -56.0)
const HUT_SPOT := Vector3(20.0, 0.0, -54.0)
const FLAG_SPOT := Vector3(2.0, 0.0, -86.0)
const LOADING_SPOT := Vector3(-14.0, 0.0, -50.0)
const HARVESTER_SPOT := Vector3(6.0, 0.0, -66.0)
const SKIDDER_SPOT := Vector3(-6.0, 0.0, -66.0)
## Schreinerei und Fertighaus-Werk für den Spielstand mit "goods".
const CARPENTRY_SPOT := Vector3(-22.0, 0.0, -14.0)
const WORKS_SPOT := Vector3(-26.0, 0.0, 14.0)
## Seilbahnen für den Spielstand mit "ropeways", nach ihrem Startgebäude. So legt sie auch das Spiel in dieser Welt.
const ROPEWAY_PATHS := {
	"storage": [Vector2(4.9, -56.0), Vector2(15.0, -12.0)],
	"sawmill": [Vector2(25.0, -12.0), Vector2(29.0, -8.0), Vector2(20.0, 1.0), Vector2(0.0, -11.0), Vector2(-15.6, -13.4)],
	"carpentry": [Vector2(-27.6, -13.0), Vector2(-36.0, 10.0), Vector2(-33.4, 16.6)],
}
## Fertige Spielstände. "felled" ist die Zahl der gefällten Bäume, es sind immer die, die der
## Zentrale am nächsten stehen. "sawmill_level" ist die Ausbaustufe des Sägewerks, -1 heißt: keins.
## Die Werte sind geschätzt, die Balance über die ganze Spielzeit kommt mit P6-04.
const PRESETS: Array[Dictionary] = [
	{
		"name": "Stunde eins", "money": 300, "tool_level": 3, "carry_level": 2, "hut_level": 0,
		"felled": 190, "vehicle": false, "sawmill_level": -1,
	},
	{
		"name": "Stunde zwei", "money": 2500, "tool_level": 3, "carry_level": 2, "hut_level": 2,
		"felled": 250, "vehicle": true, "sawmill_level": 1, "sawmill_input": 20, "sawmill_output": 40,
	},
	# Harvester und Skidder zum Ausprobieren: Polter, Hütte mit vier Elfen und Fahne am Waldrand (docs/specs/maschinen.md).
	{
		"name": "Stunde drei", "money": 5000, "tool_level": 3, "carry_level": 2, "hut_level": 3,
		"felled": 320, "vehicle": true, "sawmill_level": 2, "sawmill_input": 0, "sawmill_output": 0, "machines": true,
	},
	# Die ganze Kette bis zum Fertighaus (docs/specs/schreinerei.md). Alle vier Holzarten liegen bereit.
	{
		"name": "Stunde vier", "money": 8000, "tool_level": 3, "carry_level": 2, "hut_level": 3,
		"felled": 320, "vehicle": true, "sawmill_level": 2, "sawmill_input": 0, "sawmill_output": 80, "machines": true,
		"goods": true,
	},
	# Dieselbe Kette mit allen drei Seilbahnen und der schnellsten Säge (docs/specs/foerderstrecken.md). Das Polter ist gut
	# gefüllt, damit etwas zu tun ist.
	{
		"name": "Stunde fünf", "money": 12000, "tool_level": 3, "carry_level": 2, "hut_level": 3,
		"felled": 320, "vehicle": true, "sawmill_level": 3, "sawmill_input": 0, "sawmill_output": 80, "machines": true,
		"goods": true, "ropeways": true,
	},
]

## Wohin gespeichert wird, sobald eine Abkürzung benutzt wurde. Tests setzen hier eine eigene Datei.
static var test_save_path := DEFAULT_TEST_SAVE
## true, solange der Testmodus eingeschaltet ist. Nur dann wirken die Abkürzungen.
static var active := false
## true, solange vorgespult wird.
static var fast := false


## Ob es die Abkürzungen in dieser Fassung des Spiels überhaupt gibt. Ein Export für Spieler
## (Release) ist kein Entwickler-Build und hat sie damit nicht.
static func allowed(debug_build := OS.is_debug_build()) -> bool:
	return ENABLED and debug_build


## Schaltet den Testmodus um und gibt zurück, ob er danach an ist.
static func toggle(can := allowed()) -> bool:
	active = can and not active
	if not active:
		_set_fast(false)
	return active


## Ob das Spiel gerade in die Testdatei speichert statt in den echten Spielstand.
static func saves_to_test_file() -> bool:
	return GameState.save_path == test_save_path


static func give_money() -> bool:
	if not active:
		return false
	_protect_save()
	GameState.money += MONEY_STEP
	GameState.changed.emit()
	return true


## Gibt das nächste Schmuckstück, das noch fehlt. Für die goldene Nagelfeile müsste man sonst jedes Mal alle zwölf suchen.
static func give_trinket() -> bool:
	if not active or GameState.has_gold_file():
		return false
	_protect_save()
	for piece: String in Trinkets.PIECES:
		if not GameState.trinkets.has(piece):
			GameState.trinkets.append(piece)
			GameState.trinket_found.emit(piece)
			break
	GameState.changed.emit()
	return true


## Schaltet das Vorspulen um. Alles im Spiel läuft dann schneller, auch der Spieler.
static func toggle_fast_forward() -> bool:
	if not active:
		return false
	_protect_save()
	_set_fast(not fast)
	return true


## Ersetzt den Zustand durch einen fertigen Spielstand und speichert ihn in die Testdatei.
## Die Welt muss danach neu aufgebaut werden, das macht die Ansicht.
static func load_preset(index: int) -> bool:
	if not active or index < 0 or index >= PRESETS.size():
		return false
	_protect_save()
	var preset := PRESETS[index]
	GameState.new_game()
	GameState.world_seed = PRESET_SEED
	GameState.money = preset["money"]
	GameState.tool_level = preset["tool_level"]
	GameState.carry_level = preset["carry_level"]
	GameState.hut_level = preset["hut_level"]
	GameState.has_vehicle = preset["vehicle"]
	# Ohne Verkauf bliebe der Spielstand beim Praktikum (docs/specs/befoerderungen.md).
	GameState.wood_sold = true
	var plan := ForestPlan.trees(PRESET_SEED)
	GameState.felled.assign(ForestPlan.nearest(plan, Vector2.ZERO, preset["felled"]))
	if preset["sawmill_level"] >= 0:
		GameState.buildings.append({
			"type": "sawmill", "position": [SAWMILL_SPOT.x, 0.0, SAWMILL_SPOT.y], "rotation": 0.0,
			"input": preset["sawmill_input"], "output": preset["sawmill_output"], "progress": 0.0,
			"level": preset["sawmill_level"],
		})
	if preset.get("machines", false):
		_add_machines()
	if preset.get("goods", false):
		_add_goods()
	if preset.get("ropeways", false):
		_add_ropeways()
	GameState.save_game()
	# Das Laden ergänzt, was sich aus dem Stand ergibt, zum Beispiel den ersten Auftrag.
	return GameState.load_game()


## Kauft wie im Spiel, damit alle Felder so aussehen wie dort.
static func _add_machines() -> void:
	var money := GameState.money
	GameState.money = 1_000_000
	GameState.place_building("storage", STORAGE_SPOT, 0.0)
	GameState.place_building("elf_hut", HUT_SPOT, 0.0)
	var hut := GameState.buildings.size() - 1
	for i: int in Balance.BUILDINGS["elf_hut"]["places"]:
		GameState.hire_elf(hut)
	GameState.move_flag(hut, FLAG_SPOT)
	GameState.place_loading_spot(LOADING_SPOT, 0.0)
	GameState.buy_machine("harvester")
	GameState.buy_machine("skidder")
	GameState.machines["harvester"]["position"] = HARVESTER_SPOT
	GameState.machines["skidder"]["position"] = SKIDDER_SPOT
	GameState.player_position = Vector3(0.0, 0.1, -62.0)
	GameState.money = money


## Schreinerei mit Brettern aller Arten und ein Werk, in dem schon ein Haus angefangen ist.
static func _add_goods() -> void:
	var money := GameState.money
	GameState.money = 1_000_000
	GameState.place_building("carpentry", CARPENTRY_SPOT, 0.0)
	for kind: String in Balance.TREE_KINDS:
		Wood.add(GameState.buildings[-1], "input", kind, 8)
	GameState.place_building(HouseSim.WORKS, WORKS_SPOT, 0.0)
	Wood.add(GameState.buildings[-1], "used", Wood.PLAIN, 30)
	Wood.add(GameState.buildings[-1], "input", Wood.PLAIN, 10)
	Wood.add(GameState.buildings[-1], "furniture", "birch", 2)
	GameState.player_position = Vector3(-8.0, 0.1, 12.0)
	GameState.money = money


static func _add_ropeways() -> void:
	for type: String in ROPEWAY_PATHS:
		RopewaySim.find(type, GameState.buildings)["rope"] = RopewaySim.create(PackedVector2Array(ROPEWAY_PATHS[type]))
	var storage := RopewaySim.find("storage", GameState.buildings)
	storage["level"] = Balance.BUILDINGS["storage"]["levels"].size()
	for kind: String in Balance.TREE_KINDS:
		Wood.add(storage, "input", kind, 100)
	GameState.player_position = Vector3(8.0, 0.1, -16.0)


## Alles aus, wie nach dem Start. Für Tests und Werkzeuge.
static func reset() -> void:
	active = false
	_set_fast(false)
	test_save_path = DEFAULT_TEST_SAVE


## Vor der ersten Abkürzung wird der echte Stand noch einmal gespeichert, danach geht alles in
## die Testdatei. So landet Geschenktes nie im echten Spielstand.
static func _protect_save() -> void:
	if saves_to_test_file():
		return
	GameState.save_requested.emit()
	GameState.save_path = test_save_path


static func _set_fast(on: bool) -> void:
	fast = on
	Engine.time_scale = FAST_FORWARD if on else 1.0
