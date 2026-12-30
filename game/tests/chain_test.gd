extends Node
## Kettentest (P4-06, docs/specs/erste-kette.md): Der Spieler steht fünf Minuten nur da und schaut zu, und das Geld
## steigt trotz Lohn, weil Elfen fällen, der LKW fährt und das Sägewerk sägt.
## Start: godot --headless --fixed-fps 20 --path game res://tests/chain_test.tscn
## Mit --fixed-fps rechnet Godot so schnell es kann. Die Physik macht trotzdem dieselben kleinen Schritte wie im Spiel.
## Endet mit Exit-Code 0 bei Erfolg und 1 bei einem Fehler.

const MAIN_SCENE := preload("res://scenes/main.tscn")
## Eigene Datei, damit der Test den echten Spielstand nicht anfasst.
const TEST_SAVE := "user://chain_test_save.json"
const TEST_SEED := 20261216
const MINUTES := 5
const START_MONEY := 100
## So viele Bäume hat der Spieler bis hierhin selbst gefällt, wie im Testspielstand "Stunde zwei".
const FELLED := 250
const MILL := Vector3(20.0, 0.0, -12.0)
const STORAGE := Vector3(50.0, 0.0, 0.0)
const LOADING_SIGN := Vector3(37.0, 0.0, 0.0)
const HUT := Vector3(66.0, 0.0, -1.0)
const FLAG := Vector3(82.0, 0.0, 0.0)
## Hier steht der Spieler: mitten auf der Strecke des LKW zwischen Sägewerk und Ladeplatz.
const WATCHER := Vector3(28.5, 0.1, 0.0)

var _failed := false
var _wages := 0
var _sales := 0
var _runs := 0
var _paused := false


func _ready() -> void:
	seed(TEST_SEED)
	GameState.save_path = TEST_SAVE
	_set_up_chain()
	GameMenu.skip_main_menu = true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().physics_frame
	var player: Player = get_tree().get_first_node_in_group("player")
	player.global_position = WATCHER
	GameState.wages_paid.connect(func(amount: int) -> void: _wages += amount)
	GameState.sold.connect(func(_amount: int) -> void: _sales += 1)
	GameState.building_worked.connect(func(_index: int) -> void: _runs += 1)

	var before := GameState.money
	for minute in range(1, MINUTES + 1):
		for i in 60 * Engine.physics_ticks_per_second:
			await get_tree().physics_frame
			_paused = _paused or GameState.elves_paused
		print("  Minute %d: %d € (%+d), %d Bäume gefällt, %d Stämme gesägt, %d Verkäufe, %d € Lohn" % [minute,
				GameState.money, GameState.money - before, GameState.felled.size() - FELLED, _runs, _sales, _wages])
		before = GameState.money

	_check(player.global_position.distance_to(WATCHER) < 0.5, "Der Spieler stand nur da")
	_check(GameState.felled.size() >= FELLED + 12, "Die Elfen haben gefällt")
	_check(_runs >= 30, "Das Sägewerk hat gesägt")
	_check(_sales >= 3, "Der LKW hat mehrmals verkauft")
	_check(_wages >= (MINUTES - 1) * Crew.wages(4) and not _paused, "Der Lohn war jede Minute da, keiner machte Pause")
	_check(GameState.money >= START_MONEY + 200, "Das Geld ist trotz Lohn gestiegen (%d auf %d €)" % [START_MONEY, GameState.money])
	_finish()


func _set_up_chain() -> void:
	GameState.new_game()
	GameState.world_seed = TEST_SEED
	GameState.felled.assign(ForestPlan.nearest(ForestPlan.trees(TEST_SEED), Vector2.ZERO, FELLED))
	# Gekauft wird wie im Spiel, damit alle Felder so aussehen wie dort.
	GameState.money = 1_000_000
	GameState.place_building("sawmill", MILL, 0.0)
	GameState.buildings[0]["level"] = 1
	GameState.place_building("storage", STORAGE, 0.0)
	GameState.place_building("elf_hut", HUT, 0.0)
	for i in 4:
		GameState.hire_elf(2)
	GameState.move_flag(2, FLAG)
	GameState.place_loading_spot(LOADING_SIGN, 0.0)
	GameState.money = START_MONEY


func _finish() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("KETTENTEST: ", "FEHLGESCHLAGEN" if _failed else "BESTANDEN")
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FEHLER "), what)
	if not ok:
		_failed = true
