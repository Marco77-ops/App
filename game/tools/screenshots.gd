extends Node
## Bildschirmfoto-Werkzeug: stellt feste Situationen im Spiel her und speichert je ein Bild.
## Damit kann man Aussehen prüfen, ohne selbst zu spielen. Tests ohne Fenster zeichnen nichts.
##
## Start:   bash game/tools/screenshots.sh        (Windows: game\tools\screenshots.ps1)
## Ergebnis: game/screenshots/*.png, der Ordner gehört nicht ins Repo.
## Nur einzelne Bilder: bash game/tools/screenshots.sh laden pause
## Andere Licht-Stimmung (siehe data/moods.gd): bash game/tools/screenshots.sh stimmung=abend wald
##
## Wer etwas Sichtbares baut, ergänzt unten in SHOTS eine Zeile und eine Funktion.
## Das Werkzeug fasst weder den echten Spielstand noch die echten Einstellungen an.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const LOG_SCENE := preload("res://scenes/log.tscn")
const TOOL_SAVE := "user://screenshot_tool_save.json"
const TOOL_SETTINGS := "user://screenshot_tool_settings.json"
## Eigener Ordner, damit die Anzeige des Testmodus den echten Dateinamen zeigt, ohne die echte Datei anzufassen.
const TOOL_DEV_SAVE := "user://screenshot_tool/savegame_test.json"
const OUTPUT_DIR := "res://screenshots"
const IMAGE_SIZE := Vector2i(1280, 720)
## Fester Startwert, damit der Wald auf jedem Bild und jedem Rechner gleich aussieht.
const WORLD_SEED := 20261216
## So lange darf sich die Szene vor der Aufnahme beruhigen (Einblenden, Schnee, Physik).
const SETTLE_SECONDS := 0.9

## Name des Bildes und die Funktion, die die Situation herstellt.
## "menu": true braucht das Hauptmenü, alle anderen laufen direkt im Spiel.
## Die Welt wird nur zweimal aufgebaut (einmal mit Hauptmenü, einmal im Spiel), weil
## häufiges Neuaufbauen manche Grafiktreiber zum Absturz bringt. Bilder, die die Welt
## verändern (gefällter Baum), stehen deshalb am Ende.
const SHOTS: Array[Dictionary] = [
	{"name": "hauptmenue", "setup": &"_shot_main_menu", "menu": true},
	{"name": "einstellungen", "setup": &"_shot_settings", "menu": true},
	{"name": "start_zentrale", "setup": &"_shot_start"},
	{"name": "wald", "setup": &"_shot_forest"},
	{"name": "wald_aussen", "setup": &"_shot_outer_forest"},
	{"name": "wald_ecke", "setup": &"_shot_forest_corner"},
	{"name": "wald_birken", "setup": &"_shot_birches"},
	{"name": "wald_kiefern", "setup": &"_shot_pines"},
	{"name": "wald_eichen", "setup": &"_shot_oaks"},
	{"name": "tragen", "setup": &"_shot_carrying"},
	{"name": "schlitten_abgestellt", "setup": &"_shot_sled_parked"},
	{"name": "ziel", "setup": &"_shot_goal"},
	{"name": "ziel_kaufbar", "setup": &"_shot_goal_ready"},
	{"name": "auftrag", "setup": &"_shot_order"},
	{"name": "aufgaben", "setup": &"_shot_tasks"},
	{"name": "befoerderung", "setup": &"_shot_promotion"},
	{"name": "schmuck_baum", "setup": &"_shot_trinket_fir"},
	{"name": "schmuck_ferne", "setup": &"_shot_trinket_far"},
	{"name": "schmuck_birke", "setup": &"_shot_trinket_birch"},
	{"name": "schmuck_kiefer", "setup": &"_shot_trinket_pine"},
	{"name": "schmuck_eiche", "setup": &"_shot_trinket_oak"},
	{"name": "schmucktanne_kahl", "setup": &"_shot_trinket_tree_bare"},
	{"name": "schmucktanne", "setup": &"_shot_trinket_tree"},
	{"name": "schmucktanne_fertig", "setup": &"_shot_trinket_tree_done"},
	{"name": "goldene_feile", "setup": &"_shot_gold_file"},
	{"name": "zahltag_summe", "setup": &"_shot_payout_sum"},
	{"name": "zahltag", "setup": &"_shot_payout"},
	{"name": "laden", "setup": &"_shot_shop"},
	{"name": "laden_kauf", "setup": &"_shot_shop_bought"},
	{"name": "pause", "setup": &"_shot_pause"},
	{"name": "fahrzeug", "setup": &"_shot_vehicle"},
	{"name": "fahren", "setup": &"_shot_driving"},
	{"name": "bauplatz", "setup": &"_shot_build"},
	{"name": "saegewerk", "setup": &"_shot_sawmill"},
	# Vor dem LKW, denn mit ihm bleibt ein volles Sägewerk nicht stehen.
	{"name": "stau_saegewerk", "setup": &"_shot_jam_sawmill"},
	{"name": "stau_ferne", "setup": &"_shot_jam_far"},
	{"name": "laden_holz", "setup": &"_shot_shop_wood"},
	{"name": "polter_bauplatz", "setup": &"_shot_storage_build"},
	{"name": "polter", "setup": &"_shot_storage"},
	{"name": "polter_voll", "setup": &"_shot_storage_full"},
	# Vor dem LKW, denn der verkauft Bretter, und mit Geld gibt es keine Pause.
	{"name": "elfen_bauplatz", "setup": &"_shot_elves_build"},
	{"name": "elfen_huette", "setup": &"_shot_elves"},
	{"name": "elfen_pause", "setup": &"_shot_elves_paused"},
	{"name": "revier_leer", "setup": &"_shot_territory_empty"},
	{"name": "fahne_setzen", "setup": &"_shot_flag_build"},
	{"name": "elfen_arbeit", "setup": &"_shot_elves_felling"},
	{"name": "elfen_tragen", "setup": &"_shot_elves_carrying"},
	{"name": "ladeplatz_bauplatz", "setup": &"_shot_loading_build"},
	{"name": "lkw_laedt", "setup": &"_shot_truck_loading"},
	{"name": "lkw_saegewerk", "setup": &"_shot_truck_sawmill"},
	{"name": "lkw_unterwegs", "setup": &"_shot_truck_driving"},
	{"name": "zentrale_ausgebaut", "setup": &"_shot_hut_level"},
	{"name": "goldene_tanne", "setup": &"_shot_gold"},
	{"name": "baum_gefaellt", "setup": &"_shot_felled"},
	{"name": "schmuck_schnee", "setup": &"_shot_trinket_snow"},
	{"name": "schmuck_tafel", "setup": &"_shot_trinket_panel"},
	{"name": "schmuck_nagelfeile", "setup": &"_shot_trinket_file_panel"},
	# Steht am Ende, weil danach Stämme neben dem Rückewagen liegen bleiben können.
	{"name": "kran", "setup": &"_shot_crane"},
	{"name": "harvester", "setup": &"_shot_harvester"},
	{"name": "harvester_sicht", "setup": &"_shot_harvester_seat"},
	{"name": "harvester_elf", "setup": &"_shot_harvester_elf"},
	{"name": "skidder", "setup": &"_shot_skidder"},
	{"name": "skidder_sicht", "setup": &"_shot_skidder_seat"},
	{"name": "schreinerei_bauplatz", "setup": &"_shot_carpentry_build"},
	{"name": "schreinerei", "setup": &"_shot_carpentry"},
	{"name": "schreinerei_tisch", "setup": &"_shot_carpentry_oak"},
	{"name": "werk_bauplatz", "setup": &"_shot_works_build"},
	{"name": "werk_boden", "setup": &"_shot_works_floor"},
	{"name": "werk_waende", "setup": &"_shot_works_walls"},
	{"name": "werk_dach", "setup": &"_shot_works_roof"},
	{"name": "werk_fertig", "setup": &"_shot_works_ready"},
	{"name": "werk_tieflader", "setup": &"_shot_works_loader"},
	{"name": "werk_abfahrt", "setup": &"_shot_works_leaving"},
	{"name": "haus_bauplatz", "setup": &"_shot_house_build"},
	{"name": "eigenes_haus", "setup": &"_shot_own_house"},
	{"name": "moebel_arm", "setup": &"_shot_furniture_arm"},
	{"name": "moebel_schlitten", "setup": &"_shot_furniture_sled"},
	{"name": "moebel_lkw", "setup": &"_shot_furniture_truck"},
	{"name": "moebel_rueckewagen", "setup": &"_shot_furniture_vehicle"},
	# Danach steht der Ladeplatz falsch und die Meldung bliebe auf jedem weiteren Bild.
	{"name": "stau_lkw", "setup": &"_shot_jam_truck"},
	# Lädt einen fertigen Spielstand und baut dafür die Welt ein drittes Mal auf. Die Seilbahnen stehen darin schon, deshalb
	# kommen ihre Bilder danach.
	{"name": "testmodus", "setup": &"_shot_test_mode"},
	{"name": "seilbahn_kette", "setup": &"_shot_ropeways"},
	{"name": "seilbahn_staemme", "setup": &"_shot_ropeway_logs"},
	{"name": "seilbahn_bretter", "setup": &"_shot_ropeway_boards"},
	{"name": "seilbahn_moebel", "setup": &"_shot_ropeway_furniture"},
	{"name": "seilbahn_abreissen", "setup": &"_shot_ropeway_remove"},
	{"name": "laden_seilbahn", "setup": &"_shot_shop_ropeway"},
	{"name": "seilbahn_erster_klick", "setup": &"_shot_ropeway_first"},
	{"name": "seilbahn_bauen", "setup": &"_shot_ropeway_build"},
	{"name": "seilbahn_zu_teuer", "setup": &"_shot_ropeway_poor"},
]

## Hier steht die Fahne auf den Bildern im Wald.
const FOREST_SPOT := Vector3(40.0, 0.0, -30.0)
const HARVEST_SPOT := Vector3(-55.0, 0.0, -45.0)
const SKIDDER_SPOT := Vector3(-55.0, 0.0, -10.0)
const CARPENTRY_SPOT := Vector3(6.0, 0.0, -64.0)
const WORKS_SPOT := Vector3(-20.0, 0.0, -64.0)
const HOUSE_SPOT := Vector3(-20.0, 0.0, -92.0)

const HOUR_FIVE := 4

var _main: Node3D
## Ob die gerade aufgebaute Welt mit Hauptmenü gestartet wurde.
var _main_has_menu := false
var _saved := 0
var _skipped := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Bildschirmfotos brauchen ein Fenster. Ohne --headless starten.")
		get_tree().quit(1)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.save_path = TOOL_SAVE
	Settings.save_path = TOOL_SETTINGS
	AudioServer.set_bus_mute(0, true)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = IMAGE_SIZE

	# "stimmung=abend" stellt die Licht-Stimmung um und hängt ihren Namen an die Dateinamen.
	var wanted: Array[String] = []
	var suffix := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("stimmung="):
			Atmosphere.current = StringName(argument.trim_prefix("stimmung="))
			suffix = "_" + argument.trim_prefix("stimmung=")
		else:
			wanted.append(argument)
	var out_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_dir)

	var number := 0
	for shot in SHOTS:
		number += 1
		var shot_name: String = shot["name"]
		if not wanted.is_empty() and not wanted.has(shot_name):
			continue
		await _prepare(shot.get("menu", false))
		if not await call(shot["setup"]):
			print("  übersprungen ", shot_name)
			_skipped += 1
			continue
		await _settle()
		var path := out_dir.path_join("%02d_%s%s.png" % [number, shot_name, suffix])
		var image := get_viewport().get_texture().get_image()
		if image.save_png(path) == OK:
			print("  gespeichert ", path)
			_saved += 1
		else:
			push_error("Bild konnte nicht gespeichert werden: " + path)

	_cleanup()
	print("BILDSCHIRMFOTOS: %d gespeichert, %d übersprungen, Ordner: %s" % [_saved, _skipped, out_dir])
	get_tree().quit(0 if _saved > 0 and _skipped == 0 else 1)


## Sorgt für eine passende Welt und räumt auf, was das vorige Bild hinterlassen hat.
func _prepare(with_main_menu: bool) -> void:
	if _main == null or _main_has_menu != with_main_menu:
		await _build_world(with_main_menu)
	elif not with_main_menu:
		_reset_game()
	# Sichtbare Maus: So dreht eine Mausbewegung während der Aufnahme nicht die Kamera.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Baut die Hauptszene mit einem frischen, immer gleichen Spiel neu auf.
func _build_world(with_main_menu: bool) -> void:
	if _main != null:
		_main.queue_free()
		await _wait(0.5)
	get_tree().paused = false
	_leave_test_mode()
	GameState.new_game()
	GameState.world_seed = WORLD_SEED
	GameMenu.skip_main_menu = not with_main_menu
	_main_has_menu = with_main_menu
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _wait(0.5)


## Schließt offene Menüs und setzt Geld und Ladung zurück, ohne die Welt neu zu bauen.
func _reset_game() -> void:
	var menu: GameMenu = _main.get_node_or_null("Menue")
	if menu != null and menu.page != GameMenu.Page.NONE:
		menu.resume()
	var shop: CanvasLayer = _main.get_node_or_null("Laden")
	if shop != null and shop.visible:
		shop.call(&"close")
	if GameState.driving and Drivable.driven != null:
		Drivable.driven.leave()
	GameState.release_driver()
	if GameState.has_machine("skidder"):
		GameState.skidder_drop()
	_leave_test_mode()
	GameState.money = 0
	GameState.carry_level = 0
	GameState.hut_level = 0
	GameState.order = {}
	GameState.career = 0
	GameState.wood_sold = false
	GameState.trinkets.clear()
	Wood.remove(GameState, "vehicle_load", GameState.vehicle_load)
	GameState.carrying = 0
	GameState.sled_parked = false
	GameState.sled_load = 0
	for key: String in [Cargo.HAND["furniture"], Cargo.VEHICLE["furniture"], Cargo.SLED["furniture"]]:
		Wood.remove(GameState, key, GameState.get(key))
	if GameState.build_mode:
		_main.get_node("Bauplatz").queue_free()
	# Ein volles Sägewerk würde sich auf allen weiteren Bildern melden.
	for building in GameState.buildings:
		building["output"] = 0
		if building.has("elves"):
			building["elves"] = 0
	GameState.elves_paused = false
	GameState.elf_status.clear()
	GameState.wage_left = Balance.ELF["payday"]
	get_tree().call_group(&"payout_view", &"clear")
	get_tree().call_group(&"promotion_view", &"clear")
	get_tree().call_group(&"trinket_view", &"clear")
	GameState.changed.emit()


## Der Testmodus speichert in eine eigene Datei. Für die übrigen Bilder gilt wieder die des Werkzeugs.
func _leave_test_mode() -> void:
	DevTools.reset()
	GameState.save_path = TOOL_SAVE


func _settle() -> void:
	await _wait(SETTLE_SECONDS)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await RenderingServer.frame_post_draw


## Wartet auch dann, wenn das Spiel pausiert ist.
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _player() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("player")


## Stellt den Spieler an einen Ort und lässt ihn auf einen Punkt in Augenhöhe schauen.
func _place_player(at: Vector3, look_target: Vector3) -> void:
	var player := _player()
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.look_at(Vector3(look_target.x, at.y, look_target.z))
	player.camera.rotation.x = 0.0


func _cleanup() -> void:
	for file: String in [TOOL_SAVE, TOOL_SETTINGS, TOOL_DEV_SAVE]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TOOL_DEV_SAVE.get_base_dir()))


# --- Die einzelnen Situationen. Jede gibt true zurück, wenn sie hergestellt werden konnte. ---

func _shot_main_menu() -> bool:
	return true


func _shot_settings() -> bool:
	var menu: GameMenu = _main.get_node_or_null("Menue")
	if menu == null or not menu.has_method(&"_open_settings"):
		return false
	menu.call(&"_open_settings")
	return menu.page == GameMenu.Page.SETTINGS


func _shot_start() -> bool:
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	return true


func _shot_forest() -> bool:
	var tree: Node3D = get_tree().get_first_node_in_group("tree")
	if tree == null:
		return false
	# Vom Baum aus ein Stück Richtung Lichtung zurücktreten und ihn ansehen.
	var back := (Vector3.ZERO - tree.global_position).normalized() * 4.0
	_place_player(tree.global_position + back + Vector3.UP * 0.1, tree.global_position)
	return true


func _shot_birches() -> bool:
	return _look_at_kind("birch")


func _shot_pines() -> bool:
	return _look_at_kind("pine")


func _shot_oaks() -> bool:
	return _look_at_kind("oak")


## Vor einem Baum mitten in der Gegend seiner Art, mit den Nachbarn im Bild.
func _look_at_kind(kind: String) -> bool:
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		var spot := tree.global_position
		if tree.kind != kind or spot.x < 0.0 or absf(spot.z) > spot.x * 0.6 or spot.x < Balance.TREE_KINDS[kind]["from"] + 8.0:
			continue
		var stand := spot + Vector3(-7.5, 0.1, 4.0)
		_place_player(stand, spot)
		_player().camera.rotation.x = 0.12
		for other: Node3D in get_tree().get_nodes_in_group("tree"):
			if other != tree and other.global_position.distance_to(stand) < 4.0:
				other.visible = false
		return true
	return false


## Mitten im neuen, dichteren Wald außen herum.
func _shot_outer_forest() -> bool:
	_place_player(Vector3(100.0, 0.1, 20.0), Vector3(130.0, 0.0, -20.0))
	return true


## Ganz am Ende der Welt, Blick über die Ecke hinaus: Hier zeigt sich, ob die Berge weit genug weg stehen.
func _shot_forest_corner() -> bool:
	var corner := Balance.WORLD_SIZE / 2.0
	_place_player(Vector3(corner - 25.0, 0.1, corner - 25.0), Vector3(corner, 0.0, corner))
	return true


func _shot_felled() -> bool:
	var tree: Node3D = get_tree().get_first_node_in_group("tree")
	if tree == null or not tree.has_method(&"take_damage"):
		return false
	var back := (Vector3.ZERO - tree.global_position).normalized() * 7.0
	var stand := tree.global_position + back + Vector3.UP * 0.1
	_place_player(stand, tree.global_position)
	tree.take_damage(tree.max_hp, stand)
	# Der Baum kippt, schlägt auf und zerlegt sich in Stämme.
	for i in 70:
		if not get_tree().get_nodes_in_group("log").is_empty():
			break
		await _wait(0.1)
	await _wait(1.0)
	return not get_tree().get_nodes_in_group("log").is_empty()


func _shot_vehicle() -> bool:
	var vehicle: Vehicle = await _owned_vehicle(34)
	if vehicle == null:
		return false
	var beside := vehicle.global_position + Vector3(4.5, 0.1, 6.5)
	_place_player(beside, vehicle.global_position)
	return true


func _shot_driving() -> bool:
	var vehicle: Vehicle = await _owned_vehicle(34)
	if vehicle == null:
		return false
	vehicle.enter()
	return GameState.driving


## Kran bei der Arbeit: Neben dem stehenden Rückewagen liegen Stämme, einer schwebt zur Ladefläche.
## Es sind so viele, dass der Kran während der Aufnahme sicher noch beschäftigt ist.
func _shot_crane() -> bool:
	var vehicle: Vehicle = await _owned_vehicle(8)
	if vehicle == null:
		return false
	for i in 14:
		var log_body: RigidBody3D = LOG_SCENE.instantiate()
		log_body.position = vehicle.global_position \
				+ Vector3(3.0 + (i % 4) * 0.8, 0.4, 0.5 + floorf(i / 4.0) * 1.3)
		_main.add_child(log_body)
	_place_player(vehicle.global_position + Vector3(6.5, 0.1, 8.0),
			vehicle.global_position + Vector3(1.0, 0.0, 1.0))
	return true


## Sorgt dafür, dass der Rückewagen gekauft ist und an seinem Startplatz steht.
func _owned_vehicle(logs: int) -> Vehicle:
	if not GameState.has_vehicle:
		GameState.money = Balance.VEHICLE["cost"]
		GameState.buy_vehicle()
		GameState.money = 0
	GameState.vehicle_load = logs
	GameState.changed.emit()
	await _wait(0.2)
	var vehicle: Vehicle = get_tree().get_first_node_in_group("vehicle")
	if vehicle != null:
		vehicle.speed = 0.0
		vehicle.global_position = Balance.VEHICLE_START
		vehicle.rotation.y = 0.0
	return vehicle


## Macht einen Kahlschlag, damit dort gebaut werden kann.
func _clear_trees(center: Vector3, radius: float) -> void:
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree.global_position.distance_to(center) < radius:
			tree.remove_from_group("tree")
			tree.queue_free()


## Eine gekaufte Maschine an diesem Ort. Vorn ist -Z.
func _machine(type: String, at: Vector3) -> Drivable:
	GameState.tool_level = Balance.TOOLS.size() - 1
	GameState.has_vehicle = true
	GameState.money = Balance.MACHINES[type]["cost"]
	GameState.buy_machine(type)
	GameState.money = 0
	await _wait(0.2)
	var machine: Drivable = _main.get_node_or_null(_main.MACHINE_NODES[type])
	# Vom vorigen Bild kann der Kran noch einen Baum halten.
	while machine != null and machine._is_busy():
		await _wait(0.2)
	if machine != null:
		machine.speed = 0.0
		machine.global_position = at
		machine.rotation.y = 0.0
		await _wait(0.5)
	return machine


## Der Harvester im Wald, mit einem Baum schräg vor sich und einem halben Bündel daneben.
func _harvester_at_work() -> Harvester:
	var at := HARVEST_SPOT
	var machine: Harvester = await _machine("harvester", at)
	if machine == null:
		return null
	_clear_trees(at, 5.0)
	await _wait(0.2)
	machine.enter()
	for i in 4:
		# Den nächsten Baum vor der Maschine ansehen und fällen, bis das Bündel etwas hergibt.
		await _wait(0.1)
		if machine.target == null:
			_turn_to_tree(machine)
			await _wait(0.1)
		if machine.cut_target():
			await _wait(HarvesterSim.seconds_per_tree("oak") + 0.2)
	_turn_to_tree(machine)
	await _wait(0.1)
	return machine


func _turn_to_tree(machine: Harvester) -> void:
	var best := INF
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		var way := tree.global_position - machine.global_position
		# Bäume vor der Maschine zuerst, dann sieht man den Kran arbeiten.
		var rank := way.length() + (0.0 if way.z < 0.0 else 100.0)
		if way.length() < Balance.HARVESTER["reach"] and rank < best:
			best = rank
			machine._camera.rotation.y = atan2(-way.x, -way.z) - machine.rotation.y


func _shot_harvester() -> bool:
	var machine: Harvester = await _harvester_at_work()
	if machine == null or not machine.cut_target():
		return false
	machine.leave()
	var at := machine.global_position
	_place_player(at + Vector3(9.0, 0.1, -9.0), at + Vector3(0.0, 0.0, -3.0))
	return true


func _shot_harvester_seat() -> bool:
	var at := HARVEST_SPOT + Vector3(0.0, 0.0, -24.0)
	_clear_trees(at, 4.5)
	var machine: Harvester = await _machine("harvester", at)
	if machine == null:
		return false
	machine.enter()
	_turn_to_tree(machine)
	machine._camera.rotation.x = -0.15
	await _wait(0.2)
	return machine.target != null


func _shot_harvester_elf() -> bool:
	if not await _move_in(3, 500):
		return false
	var hut := _elf_hut()
	var at := hut.global_position + Vector3(9.0, 0.0, 14.0)
	_clear_trees(at, 7.0)
	var machine := await _machine("harvester", at)
	GameState.money = 500
	if machine == null or not GameState.toggle_driver():
		return false
	_place_player(at + Vector3(-5.0, 0.1, -5.0), at)
	return true


func _shot_skidder() -> bool:
	var at := SKIDDER_SPOT
	_clear_trees(at, 12.0)
	var machine := await _machine("skidder", at)
	if machine == null:
		return false
	GameState.skidder_grab(Wood.lineup({"logs": 18, "logs_kinds": {"oak": 4, "pine": 5}}, "logs"))
	_place_player(at + Vector3(6.0, 0.1, 5.0), at + Vector3(0.0, 0.0, 0.8))
	return true


func _shot_skidder_seat() -> bool:
	var at := SKIDDER_SPOT
	_clear_trees(at, 12.0)
	var machine := await _machine("skidder", at)
	if machine == null:
		return false
	for i in 9:
		var piece: RigidBody3D = LOG_SCENE.instantiate()
		piece.position = at + Vector3((i % 3) * 0.6 - 0.6, 0.4 + floorf(i / 3.0) * 0.4, 5.5)
		_main.add_child(piece)
	machine.enter()
	machine._camera.rotation = Vector3(-0.35, PI, 0.0)
	return true


func _shot_build() -> bool:
	_clear_trees(Vector3(-35.0, 0.0, 38.0), 15.0)
	_place_player(Vector3(-35.0, 0.1, 52.0), Vector3(-35.0, 0.0, 38.0))
	_player().camera.rotation.x = -0.12
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	GameState.build_requested.emit("sawmill")
	await _wait(0.3)
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	return build != null and build.spot_free


func _shot_sawmill() -> bool:
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	if build == null:
		return false
	GameState.money = Balance.BUILDINGS["sawmill"]["cost"]
	build.confirm()
	await _wait(0.3)
	if GameState.buildings.is_empty():
		return false
	GameState.buildings[0]["level"] = 2
	GameState.hut_level = 2
	GameState.buildings[0]["input"] = 30
	GameState.buildings[0]["output"] = 120
	GameState.changed.emit()
	_player().camera.rotation.x = -0.05
	return true


## Volles Sägewerk aus der Nähe: rote Lampe, Meldung links, Pfeil darüber (docs/specs/uebersicht.md).
func _shot_jam_sawmill() -> bool:
	_place_player(Vector3(-24.0, 0.1, 56.0), Vector3(-33.0, 0.0, 42.0))
	_player().camera.rotation.x = 0.08
	return await _jam_sawmill()


## Dasselbe von der Zentrale aus, das Sägewerk liegt außerhalb des Bildes. Der Pfeil steht am Rand.
func _shot_jam_far() -> bool:
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	return await _jam_sawmill()


func _jam_sawmill() -> bool:
	if not GameState.has_building("sawmill"):
		return false
	var mill := TruckSim.sawmill(GameState.buildings)
	mill["input"] = 30
	mill["output"] = Balance.BUILDINGS["sawmill"]["output_storage"]
	GameState.changed.emit()
	await _wait(Balance.ALERT_DELAY + 0.5)
	return true


func _shot_elves_build() -> bool:
	# So weit frei, dass die Elfen auf den nächsten Bildern vor der Hütte bleiben.
	_clear_trees(Vector3(35.0, 0.0, 10.0), Balance.ELF_WORK["radius"] + 6.0)
	_place_player(Vector3(25.0, 0.1, 10.0), Vector3(35.0, 0.0, 10.0))
	_player().camera.rotation.x = -0.12
	GameState.money = Balance.BUILDINGS["elf_hut"]["cost"]
	GameState.build_requested.emit("elf_hut")
	await _wait(0.3)
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	if build == null:
		return false
	build.rotation.y = -PI / 2.0
	return build.spot_free


## Drei von vier Plätzen belegt, damit der Hinweis zum Einstellen noch dasteht. Dazu ein Zahltag.
func _shot_elves() -> bool:
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	if build == null:
		return false
	GameState.money = Balance.BUILDINGS["elf_hut"]["cost"]
	build.confirm()
	await _wait(0.3)
	return _move_in(3, 1240)


## Das Geld fehlt: Alle sitzen auf dem Stamm, und links steht, warum.
func _shot_elves_paused() -> bool:
	if not _move_in(4, 12):
		return false
	await _wait(Balance.ALERT_DELAY + 0.6)
	return GameState.elves_paused


## Rund um die Fahne steht kein Baum mehr: rote Lampe, Meldung links, Pfeil zur Fahne.
func _shot_territory_empty() -> bool:
	if not _move_in(4, 1240):
		return false
	GameState.wage_left = Balance.ELF["payday"]
	_place_player(Vector3(22.0, 0.1, 16.0), Vector3(35.0, 0.0, 8.0))
	await _wait(Balance.ALERT_DELAY + 1.5)
	return true


## Die Fahne in der Hand, mitten im Wald: grüner Kreis und die Zahl der Bäume darin.
func _shot_flag_build() -> bool:
	var hut := _elf_hut()
	if hut == null:
		return false
	_place_player(FOREST_SPOT + Vector3(0.0, 0.1, 10.0), FOREST_SPOT)
	_clear_trees(FOREST_SPOT, 3.0)
	_player().camera.rotation.x = -0.1
	GameState.build_requested.emit(Territory.build_type(hut.index))
	await _wait(0.3)
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	return build != null and build.spot_free


## Vier Elfen im neuen Revier, einer davon nah vor der Kamera am Baum.
func _shot_elves_felling() -> bool:
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	if build == null or not _move_in(4, 1240):
		return false
	build.confirm()
	GameState.wage_left = Balance.ELF["payday"]
	await _wait(0.2)
	var elves := _elves()
	for i in elves.size():
		elves[i]["position"] = FOREST_SPOT + Vector3(i - 1.5, 0.0, 0.0)
		elves[i]["task"] = ElfSim.Task.SEEK
	for i in 100:
		if elves[0]["task"] == ElfSim.Task.FELL:
			break
		await _wait(0.1)
	_look_at_elf(elves[0], 3.4)
	return elves[0]["task"] == ElfSim.Task.FELL


## Alle vier tragen ihr Holz weg.
func _shot_elves_carrying() -> bool:
	if not _move_in(4, 1240):
		return false
	GameState.wage_left = Balance.ELF["payday"]
	await _wait(0.2)
	var elves := _elves()
	for i in elves.size():
		elves[i]["position"] = Vector3(20.0 + i * 1.2, 0.0, i % 2 * 1.3)
		elves[i]["logs"] = 3 - i % 2
		elves[i]["task"] = ElfSim.Task.SEEK
	_place_player(Vector3(14.5, 0.1, 4.5), Vector3(18.0, 0.0, 0.0))
	_player().camera.rotation.x = -0.15
	return true


func _elf_hut() -> ElfHut:
	for building in get_tree().get_nodes_in_group("building"):
		if building is ElfHut:
			return building
	return null


func _elves() -> Array[Dictionary]:
	return _elf_hut().find_children("*", "ElfCrew", true, false)[0].get("_elves")


## Schräg von vorn auf einen Elf, der etwas tut. Bäume im Weg verschwinden aus dem Bild.
func _look_at_elf(elf: Dictionary, distance: float) -> void:
	var at: Vector3 = elf["position"]
	var ahead := (elf["look"] as Vector3 - at).normalized()
	var stand := at + ahead.rotated(Vector3.UP, PI * 0.6) * distance
	_place_player(stand + Vector3.UP * 0.1, at + ahead * 0.5)
	_player().camera.rotation.x = -0.25
	for other: Node3D in get_tree().get_nodes_in_group("tree"):
		if other.get_instance_id() != elf["target"] and other.global_position.distance_to(stand) < 3.0:
			other.visible = false


func _move_in(elves: int, money: int) -> bool:
	for building in GameState.buildings:
		if building.has("elves"):
			building["elves"] = elves
			GameState.money = money
			GameState.wage_left = 0.2
			GameState.wages_started = true
			GameState.changed.emit()
			_place_player(Vector3(28.4, 0.1, 10.6), Vector3(35.0, 0.0, 9.6))
			_player().camera.rotation.x = -0.1
			return true
	return false


# --- Schreinerei und Fertighaus-Werk (docs/specs/schreinerei.md) ---

func _shot_carpentry_build() -> bool:
	return await _outline("carpentry", CARPENTRY_SPOT, BuildMode.DISTANCE)


## Bretter aller Arten warten, fertige Möbel stehen daneben, auf der Werkbank das nächste Stück.
func _shot_carpentry() -> bool:
	var building := await _place("carpentry", CARPENTRY_SPOT)
	_put(building, "input", {"fir": 24, "pine": 16, "birch": 12})
	_put(building, "output", {"oak": 1, "birch": 3, "pine": 3, "fir": 3})
	_place_player(CARPENTRY_SPOT + Vector3(-1.0, 0.1, 9.5), CARPENTRY_SPOT)
	_player().camera.rotation.x = -0.02
	return true


func _shot_carpentry_oak() -> bool:
	var building := await _place("carpentry", CARPENTRY_SPOT)
	_put(building, "input", {"oak": 16})
	_put(building, "output", {"oak": 6})
	_place_player(CARPENTRY_SPOT + Vector3(2.6, 0.1, 6.8), CARPENTRY_SPOT + Vector3(1.4, 0.0, 0.0))
	_player().camera.rotation.x = -0.1
	return true


func _shot_works_build() -> bool:
	return await _outline(HouseSim.WORKS, WORKS_SPOT, BuildMode.DISTANCE_WORKS)


func _shot_works_floor() -> bool:
	return await _works_at(8, 0, {"boards": 7, "furniture": {}})


func _shot_works_walls() -> bool:
	return await _works_at(28, 0, {"boards": 14, "furniture": {"fir": 1}})


func _shot_works_roof() -> bool:
	return await _works_at(50, 0, {"boards": 60, "furniture": {"oak": 1, "birch": 1, "pine": 1}})


## Fertig und vorgemerkt: Unten steht, dass E es aufstellt.
func _shot_works_ready() -> bool:
	var fine := await _works_at(60, 4, {"boards": 40, "furniture": {"fir": 3}})
	GameState.keep_house(_index_of(HouseSim.WORKS), true)
	return fine


## Der Kran hat das Haus angehoben, der Tieflader steht darunter.
func _shot_works_loader() -> bool:
	return await _works_at(60, 4, {"boards": 40, "furniture": {}}, 6.3)


func _shot_works_leaving() -> bool:
	return await _works_at(60, 4, {"boards": 40, "furniture": {}}, 8.2)


func _shot_house_build() -> bool:
	var works := await _place(HouseSim.WORKS, WORKS_SPOT)
	_put(works, "used", {"fir": 60})
	_put(works, "fitted", {"fir": 4})
	GameState.keep_house(_index_of(HouseSim.WORKS), true)
	return await _outline(HouseSim.HOUSE, HOUSE_SPOT, BuildMode.DISTANCE)


func _shot_own_house() -> bool:
	if not GameState.has_building(HouseSim.HOUSE):
		var works := await _place(HouseSim.WORKS, WORKS_SPOT)
		_clear_trees(HOUSE_SPOT, 16.0)
		for i in 2:
			_put(works, "used", {"fir": 60})
			_put(works, "fitted", {"fir": 4})
			GameState.keep_house(_index_of(HouseSim.WORKS), true)
			GameState.place_house(HOUSE_SPOT + Vector3(i * 13.0, 0.0, 0.0), -0.2 * i)
			GameState.buildings[-1]["elves"] = 3
	GameState.money = 500
	GameState.changed.emit()
	_place_player(HOUSE_SPOT + Vector3(5.5, 0.1, 11.0), HOUSE_SPOT + Vector3(4.0, 0.0, 0.0))
	await _wait(0.3)
	return true


func _shot_furniture_arm() -> bool:
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	_put(GameState, "carrying_furniture", {"birch": 1})
	return true


func _shot_furniture_sled() -> bool:
	var sled_spot := Vector3(1.0, 0.0, 9.5)
	_place_player(Vector3(0.0, 0.1, 12.5), sled_spot)
	_player().camera.rotation.x = -0.35
	GameState.carry_level = 2
	GameState.carrying = 6
	_put(GameState, "carrying_furniture", {"birch": 3, "fir": 4, "pine": 3})
	return GameState.park_sled(sled_spot, 0.8)


func _shot_furniture_truck() -> bool:
	var works := await _place(HouseSim.WORKS, WORKS_SPOT)
	if not GameState.has_truck():
		_clear_trees(HARVEST_SPOT, 16.0)
		GameState.money = Balance.TRUCK["cost"]
		GameState.place_loading_spot(HARVEST_SPOT, 0.0)
		await _wait(0.2)
	works["waited"] = 0.0
	_put(works, "used", {"fir": 33})
	_put(works, "fitted", {})
	_put_truck(TruckSim.Stop.HOUSE_WORKS, PI / 2.0, 0, 90)
	_put(GameState.truck, "furniture", {"oak": 2, "birch": 4, "pine": 3, "fir": 3})
	_place_player(WORKS_SPOT + Vector3(9.0, 0.1, 20.0), WORKS_SPOT + Vector3(0.0, 0.0, 9.0))
	return true


func _shot_furniture_vehicle() -> bool:
	var vehicle := await _owned_vehicle(20)
	_put(GameState, "vehicle_furniture", {"oak": 3, "birch": 3, "fir": 3})
	_place_player(vehicle.global_position + Vector3(-4.0, 0.1, 4.5), vehicle.global_position)
	_player().camera.rotation.x = -0.05
	return true


## Das Werk mit einem Haus in diesem Zustand, von vorn gesehen. "waited" sind Sekunden seit der Fertigstellung.
func _works_at(boards: int, furniture: int, stock: Dictionary, waited := 0.0) -> bool:
	var works := await _place(HouseSim.WORKS, WORKS_SPOT)
	works["kept"] = false
	works["waited"] = waited
	_put(works, "used", {"fir": boards})
	_put(works, "fitted", {"fir": furniture})
	_put(works, "input", {"fir": stock["boards"]})
	_put(works, "furniture", stock["furniture"])
	(_node_of(HouseSim.WORKS) as HouseWorks).set(&"_time", waited / Balance.BUILDINGS[HouseSim.WORKS]["sell_seconds"])
	_place_player(WORKS_SPOT + Vector3(3.0, 0.1, 17.0), WORKS_SPOT + Vector3(0.6, 0.0, 0.0))
	_player().camera.rotation.x = 0.06
	return true


## Baut das Gebäude, wenn es noch nicht steht, und gibt seinen Zustand zurück.
func _place(type: String, at: Vector3) -> Dictionary:
	if _index_of(type) < 0:
		_clear_trees(at + Vector3(0.0, 0.0, 4.0), 22.0)
		GameState.money = Balance.BUILDINGS[type]["cost"]
		GameState.place_building(type, at, 0.0)
		await _wait(0.2)
	return GameState.buildings[_index_of(type)]


func _index_of(type: String) -> int:
	for i in GameState.buildings.size():
		if GameState.buildings[i]["type"] == type:
			return i
	return -1


func _node_of(type: String) -> Building:
	for building: Building in get_tree().get_nodes_in_group("building"):
		if building.index == _index_of(type):
			return building
	return null


## Ersetzt einen Vorrat durch diese Stückzahlen je Holzart.
func _put(holder: Variant, key: String, kinds: Dictionary) -> void:
	Wood.remove(holder, key, holder.get(key))
	for kind: String in kinds:
		Wood.add(holder, key, kind, kinds[kind])
	GameState.changed.emit()


func _outline(type: String, at: Vector3, distance: float) -> bool:
	_clear_trees(at + Vector3(0.0, 0.0, 4.0), 22.0)
	_place_player(at + Vector3(0.0, 0.1, distance), at)
	GameState.build_requested.emit(type)
	await _wait(0.3)
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	return build != null and build.spot_free


## Der LKW steht, weil der Ladeplatz zu weit vom Polter weg ist.
func _shot_jam_truck() -> bool:
	if not GameState.has_truck() or not GameState.has_building("storage"):
		return false
	var post := Vector3(0.0, 0.0, 30.0)
	_clear_trees(post, 16.0)
	GameState.truck["sign"] = post
	GameState.truck["turn"] = 0.0
	# Fertige Bretter würde er trotzdem holen fahren.
	for building in GameState.buildings:
		building["input"] = 40 if building["type"] == "storage" else 0
		building["output"] = 0
	_put_truck(TruckSim.Stop.SIGN, 2.2, 0, 0)
	GameState.truck["idle"] = Balance.TRUCK["patience"]
	_place_player(Vector3(8.0, 0.1, 46.0), Vector3(0.0, 0.0, 33.0))
	await _wait(Balance.ALERT_DELAY + 0.5)
	return FlowStatus.truck_state(GameState.truck, GameState.buildings) == FlowStatus.State.STUCK


func _shot_storage_build() -> bool:
	_clear_trees(Vector3(-35.0, 0.0, 10.0), 13.0)
	_place_player(Vector3(-25.0, 0.1, 10.0), Vector3(-35.0, 0.0, 10.0))
	_player().camera.rotation.x = -0.12
	GameState.money = Balance.BUILDINGS["storage"]["cost"]
	GameState.build_requested.emit("storage")
	await _wait(0.3)
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	if build == null:
		return false
	build.rotation.y = PI / 2.0
	return build.spot_free


## Polter auf der ersten Stufe, gut halb voll.
func _shot_storage() -> bool:
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	if build == null:
		return false
	GameState.money = Balance.BUILDINGS["storage"]["cost"]
	build.confirm()
	await _wait(0.3)
	_place_player(Vector3(-28.5, 0.1, 9.0), Vector3(-35.0, 0.0, 9.0))
	GameState.buildings[-1]["input"] = 80
	# Gemischt, damit man die Rinden nebeneinander sieht.
	GameState.buildings[-1]["input_kinds"] = {"birch": 24, "pine": 16, "oak": 12}
	GameState.changed.emit()
	return GameState.has_building("storage")


## Volles Polter auf der letzten Stufe: 480 Stämme, rotes Schild.
func _shot_storage_full() -> bool:
	if not GameState.has_building("storage"):
		return false
	_place_player(Vector3(-28.5, 0.1, 9.0), Vector3(-35.0, 0.0, 9.0))
	_player().camera.rotation.x = 0.05
	GameState.buildings[-1]["level"] = 2
	GameState.buildings[-1]["input"] = 480
	GameState.buildings[-1].erase("input_kinds")
	GameState.changed.emit()
	return true


## Ladeplatz neben dem Polter aussuchen. Auf dem Schild steht, ob das Polter in Reichweite ist.
func _shot_loading_build() -> bool:
	if not GameState.has_building("storage"):
		return false
	_clear_trees(Vector3(-35.0, 0.0, -7.0), 14.0)
	_place_player(Vector3(-35.0, 0.1, 0.0), Vector3(-35.0, 0.0, -10.0))
	_player().camera.rotation.x = -0.12
	GameState.money = Balance.TRUCK["cost"]
	GameState.build_requested.emit(TruckSim.BUILD_TYPE)
	await _wait(0.3)
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	return build != null and build.spot_free


## Der LKW steht am Schild und lädt aus dem Polter dahinter.
func _shot_truck_loading() -> bool:
	var build: BuildMode = _main.get_node_or_null("Bauplatz")
	if build == null:
		return false
	GameState.money = Balance.TRUCK["cost"]
	build.confirm()
	await _wait(0.3)
	if not GameState.has_truck():
		return false
	_put_truck(TruckSim.Stop.SIGN, 2.2, 34, 0)
	_place_player(Vector3(-28.0, 0.1, 3.5), Vector3(-35.0, 0.0, -7.0))
	return true


## Der LKW tauscht am Sägewerk Stämme gegen Bretter.
func _shot_truck_sawmill() -> bool:
	if not GameState.has_truck() or not GameState.has_building("sawmill"):
		return false
	var mill := TruckSim.sawmill(GameState.buildings)
	mill["input"] = 60
	mill["output"] = 0
	_put_truck(TruckSim.Stop.MILL, PI / 2.0, 40, 150)
	var truck_at: Vector3 = GameState.truck["position"]
	_clear_trees(truck_at, 14.0)
	_place_player(truck_at + Vector3(-7.0, 0.1, 8.0), truck_at + Vector3(0.0, 0.0, -3.0))
	return true


## Unterwegs vom Sägewerk zur Zentrale, mitten im Wald.
func _shot_truck_driving() -> bool:
	if not GameState.has_truck():
		return false
	var truck: Truck = _main.get_node("HolzLkw")
	_put_truck(TruckSim.Stop.MILL, 0.0, 0, 240)
	_place_player(Vector3(0.0, 0.1, 15.0), Vector3(-10.0, 0.0, 20.0))
	TruckSim.send_to(GameState.truck, TruckSim.Stop.HUT)
	await _wait(5.5)
	var ahead := truck.global_position - truck.global_basis.z * 9.0
	_place_player(Vector3(ahead.x, 0.1, ahead.z) - truck.global_basis.x * 6.0, truck.global_position)
	return GameState.truck["driving"]


func _put_truck(stop: TruckSim.Stop, heading: float, logs: int, boards: int) -> void:
	var truck := GameState.truck
	TruckSim.send_to(truck, stop)
	truck["position"] = TruckSim.stop_position(truck, GameState.buildings)
	truck["heading"] = heading
	truck["driving"] = false
	truck["logs"] = logs
	truck["boards"] = boards
	Wood.remove(truck, "furniture", truck["furniture"])
	GameState.changed.emit()


func _shot_hut_level() -> bool:
	_place_player(GameState.START_POSITION + Vector3(3.0, 0.0, 2.0), Vector3(2.0, 0.0, 0.0))
	_player().camera.rotation.x = 0.12
	GameState.hut_level = 3
	GameState.changed.emit()
	return true


func _shot_gold() -> bool:
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree.golden:
			var back := (Vector3.ZERO - tree.global_position).normalized() * 9.0
			var stand := tree.global_position + back + Vector3.UP * 0.1
			_place_player(stand, tree.global_position)
			# Tannen direkt vor der Kamera würden das Bild verdecken.
			for other: Node3D in get_tree().get_nodes_in_group("tree"):
				if other != tree and other.global_position.distance_to(stand) < 8.0:
					other.visible = false
			_player().camera.rotation.x = 0.2
			return true
	return false


func _shot_trinket_fir() -> bool:
	return _look_at_trinket("fir", 6.0)


## Von so weit weg sieht man nur noch das Funkeln. Quer zur Lichtung, sonst stünde die Zentrale davor.
func _shot_trinket_far() -> bool:
	return _look_at_trinket("fir", 26.0, PI / 2.0)


func _shot_trinket_birch() -> bool:
	return _look_at_trinket("birch", 7.0)


func _shot_trinket_pine() -> bool:
	return _look_at_trinket("pine", 9.0)


func _shot_trinket_oak() -> bool:
	return _look_at_trinket("oak", 9.0)


## Vor dem ersten Schmuckstück, das in einem Baum dieser Art hängt. Was davorsteht, ist für das Bild unsichtbar.
func _look_at_trinket(kind: String, distance: float, turn := 0.0) -> bool:
	var piece := _hanging_trinket(kind)
	if piece == null:
		return false
	var tree := _tree_of(piece)
	var home := (Vector3.ZERO - tree.global_position).normalized().rotated(Vector3.UP, turn)
	var stand := tree.global_position + home * distance + Vector3.UP * 0.1
	_place_player(stand, tree.global_position)
	var eye: Vector3 = _player().camera.global_position
	_player().camera.rotation.x = atan2(piece.global_position.y - eye.y - 0.8, TruckSim.flat(piece.global_position).distance_to(TruckSim.flat(eye)))
	for other: Node3D in get_tree().get_nodes_in_group("tree"):
		var at := TruckSim.flat(other.global_position)
		var beside := Geometry2D.get_closest_point_to_segment(at, TruckSim.flat(stand), TruckSim.flat(tree.global_position))
		if other != tree and at.distance_to(beside) < 2.5:
			other.visible = false
	return true


func _hanging_trinket(kind: String) -> Trinket:
	var field: TrinketField = _main.get_node("Schmuck")
	for piece_name: String in Trinkets.PIECES:
		var piece := field.piece(piece_name)
		if piece != null and piece.is_hanging() and _tree_of(piece).kind == kind:
			return piece
	return null


func _tree_of(piece: Trinket) -> Node3D:
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		if tree.index == GameState.trinket_trees[piece.piece]:
			return tree
	return null


## Der Baum ist gefällt, das Stück liegt am Stumpf.
func _shot_trinket_snow() -> bool:
	var piece := _hanging_trinket("fir")
	if piece == null:
		return false
	var tree := _tree_of(piece)
	var at := tree.global_position
	var home := (Vector3.ZERO - at).normalized()
	_place_player(at + home * 5.5 + Vector3.UP * 0.1, at)
	_player().camera.rotation.x = -0.25
	tree.take_damage(tree.max_hp, _player().global_position)
	await _wait(3.5)
	return piece.is_lying()


func _shot_trinket_tree_bare() -> bool:
	return _show_trinkets(0)


func _shot_trinket_tree() -> bool:
	return _show_trinkets(7)


func _shot_trinket_tree_done() -> bool:
	return _show_trinkets(12)


## Die Tanne neben der Zentrale mit den ersten Stücken aus der Liste.
func _show_trinkets(count: int) -> bool:
	_place_player(Vector3(6.0, 0.1, 12.0), Vector3(5.0, 0.0, 3.0))
	_player().camera.rotation.x = 0.08
	GameState.trinkets.assign(Trinkets.PIECES.keys().slice(0, count))
	GameState.changed.emit()
	return true


func _shot_trinket_panel() -> bool:
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	GameState.trinkets.assign(Trinkets.PIECES.keys().slice(0, 5))
	GameState.trinket_found.emit("nutcracker")
	return true


func _shot_trinket_file_panel() -> bool:
	_shot_trinket_panel()
	GameState.trinkets.assign(Trinkets.PIECES.keys())
	GameState.trinket_found.emit("star")
	GameState.changed.emit()
	await _wait(0.2)
	var view: TrinketView = get_tree().get_first_node_in_group(&"trinket_view")
	view.skip()
	return true


## Die goldene Nagelfeile in der Hand, vor einer Eiche.
func _shot_gold_file() -> bool:
	if not _look_at_kind("oak"):
		return false
	GameState.trinkets.assign(Trinkets.PIECES.keys())
	GameState.changed.emit()
	return true


func _shot_carrying() -> bool:
	_place_player(GameState.START_POSITION + Vector3(0.0, 0.0, 6.0), Vector3.ZERO)
	GameState.carry_level = 1
	GameState.carrying = 6
	GameState.changed.emit()
	return true


## Abgestellter Schlitten: Er steht mit seiner Ladung da, unten steht, wie man ihn wieder nimmt.
func _shot_sled_parked() -> bool:
	var sled_spot := Vector3(1.0, 0.0, 9.5)
	_place_player(Vector3(0.0, 0.1, 12.0), sled_spot)
	_player().camera.rotation.x = -0.4
	GameState.carry_level = 1
	GameState.carrying = 6
	GameState.changed.emit()
	return GameState.park_sled(sled_spot, 0.5)


## Nächstes Ziel unter dem Kontostand: Die Säge ist zu drei Vierteln erspart.
func _shot_goal() -> bool:
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	GameState.money = 45
	GameState.changed.emit()
	return true


## Der laufende Auftrag auf der Tafel an der Zentrale und in der Anzeige.
func _shot_order() -> bool:
	_place_player(Vector3(-1.6, 0.1, 9.0), Vector3(-2.2, 0.0, 0.0))
	GameState.money = 45
	GameState.tool_level = 1
	GameState.order = {"kind": "birch", "count": 30, "parts": 48}
	GameState.changed.emit()
	return true


## Stelle und Aufgaben oben links, zwei von drei sind abgehakt.
func _shot_tasks() -> bool:
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	GameState.career = 1
	GameState.tool_level = 1
	GameState.carry_level = 1
	GameState.money = 45
	GameState.changed.emit()
	return true


## Die Tafel einer Beförderung mit Prämie.
func _shot_promotion() -> bool:
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	GameState.career = 3
	GameState.changed.emit()
	GameState.promoted.emit(3, Balance.CAREER[3]["bonus"])
	return true


## Das Ziel wird gerade bezahlbar: gold und pulsierend.
func _shot_goal_ready() -> bool:
	_shot_goal()
	GameState.money = Balance.TOOLS[1]["cost"]
	GameState.changed.emit()
	return true


## Zahltag am Ende: Die Summe steht groß oben in der Mitte.
func _shot_payout_sum() -> bool:
	_place_player(Vector3(0.0, 0.1, 9.0), Vector3.ZERO)
	GameState.carrying = 3
	GameState.sell_carried()
	return true


## Zahltag mittendrin: Eine große Fuhre wird in zwölf Schritten abgerechnet.
func _shot_payout() -> bool:
	_place_player(Vector3(0.0, 0.1, 9.0), Vector3.ZERO)
	GameState.carry_level = 2
	GameState.carrying = 30
	GameState.sell_carried()
	return true


func _shot_shop() -> bool:
	var shop: CanvasLayer = _main.get_node_or_null("Laden")
	if shop == null or not shop.has_method(&"open"):
		return false
	_place_player(Vector3(0.0, 0.1, 5.5), Vector3.ZERO)
	# Ein Stand, bei dem alle vier Zustände vorkommen: gekauft, kaufbar, zu teuer, gesperrt.
	GameState.money = 1240
	GameState.tool_level = 1
	GameState.changed.emit()
	await _wait(0.2)
	shop.call(&"open")
	return shop.visible


## Ausbaustufen, die auch Holz kosten: am Sägewerk fehlen Kiefern, die Zentrale ist kaufbar.
func _shot_shop_wood() -> bool:
	if not GameState.has_building("sawmill") or not await _shot_shop():
		return false
	TruckSim.sawmill(GameState.buildings)["level"] = 0
	GameState.money = 2100
	GameState.hut_level = 1
	Wood.add(GameState, "vehicle_load", "pine", 12)
	Wood.add(GameState, "vehicle_load", "birch", 20)
	GameState.changed.emit()
	return true


## Der Laden kurz nach einem Kauf, mit dem Band "... gekauft" und dem frisch gekauften Kreis.
func _shot_shop_bought() -> bool:
	if not await _shot_shop():
		return false
	var shop: CanvasLayer = _main.get_node("Laden")
	var axe: Dictionary = ShopModel.rows()[ShopModel.ROW_TOOLS]["steps"][2]
	shop.call(&"_buy", Vector2i(ShopModel.ROW_TOOLS, 2), axe)
	return GameState.tool_level == 2


func _shot_pause() -> bool:
	var menu: GameMenu = _main.get_node_or_null("Menue")
	if menu == null:
		return false
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	menu.open_pause()
	return menu.page == GameMenu.Page.PAUSE


## Testmodus mit dem fertigen Spielstand "Stunde zwei": Kahlschlag, Sägewerk und Rückewagen stehen,
## oben rechts die Anzeige mit den Tasten (docs/specs/testabkuerzungen.md).
func _shot_test_mode() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TOOL_DEV_SAVE.get_base_dir()))
	DevTools.reset()
	DevTools.test_save_path = TOOL_DEV_SAVE
	if not DevTools.toggle(true) or not DevTools.load_preset(HOUR_FIVE):
		return false
	_main.queue_free()
	await _wait(0.5)
	GameMenu.skip_main_menu = true
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _wait(0.5)
	_place_player(Vector3(2.0, 0.1, 16.0), Vector3(DevTools.SAWMILL_SPOT.x * 0.5, 0.0, DevTools.SAWMILL_SPOT.y))
	return _main.get_node_or_null("Testmodus") != null


# --- Seilbahn (docs/specs/foerderstrecken.md) ---

## Die Welt von "Stunde fünf" mit allen drei Seilbahnen. Aufgebaut wird sie nur einmal.
func _hour_five() -> bool:
	if GameState.world_seed != DevTools.PRESET_SEED and not await _shot_test_mode():
		return false
	_leave_test_mode()
	for camera: Node in get_tree().get_nodes_in_group("overview_camera"):
		camera.queue_free()
	_player().camera.make_current()
	# Sonst kostete der Lohn Geld, oder jemand liefe ins Bild.
	GameState.elves_paused = false
	return true


## Hängt an die Seilbahn von diesem Gebäude alle sechs Meter dieselbe Ware, abwechselnd in diesen Holzarten.
func _hang(type: String, good: String, kinds: Array[String]) -> void:
	var rope: Dictionary = RopewaySim.find(type, GameState.buildings)["rope"]
	rope["loads"].clear()
	var end := RopewaySim.length(RopewaySim.points(rope))
	var at := end - 3.0
	while at > 0.0:
		var item := {"good": good, "count": 0, "at": at}
		Wood.add(item, "count", kinds[rope["loads"].size() % kinds.size()], Balance.ROPEWAY["load"][good])
		rope["loads"].append(item)
		at -= Balance.ROPEWAY["spacing"]


func _shot_ropeways() -> bool:
	if not await _hour_five():
		return false
	_hang("storage", "logs", ["fir", "birch", "pine", "oak"])
	_hang("sawmill", "boards", ["oak", "fir", "birch"])
	_hang("carpentry", "furniture", ["oak", "birch", "fir", "pine"])
	var camera := Camera3D.new()
	camera.fov = 60.0
	camera.add_to_group("overview_camera")
	_main.add_child(camera)
	camera.look_at_from_position(Vector3(16.0, 22.0, 26.0), Vector3(-4.0, 0.0, -16.0))
	camera.make_current()
	await _wait(0.5)
	return true


func _shot_ropeway_logs() -> bool:
	if not await _hour_five():
		return false
	_hang("storage", "logs", ["fir", "birch", "pine", "oak"])
	_place_player(Vector3(17.0, 0.1, -34.0), Vector3(7.0, 0.0, -44.0))
	_player().camera.rotation.x = 0.2
	return true


func _shot_ropeway_boards() -> bool:
	if not await _hour_five():
		return false
	_hang("sawmill", "boards", ["oak", "fir", "birch"])
	_place_player(Vector3(-4.0, 0.1, -20.0), Vector3(-13.0, 0.0, -13.0))
	_player().camera.rotation.x = 0.15
	return true


func _shot_ropeway_furniture() -> bool:
	if not await _hour_five():
		return false
	_hang("carpentry", "furniture", ["oak", "birch", "fir", "pine"])
	_place_player(Vector3(-22.0, 0.1, 2.0), Vector3(-33.0, 0.0, 4.0))
	_player().camera.rotation.x = 0.22
	return true


## Zweiter Klick auf zwei Gebäude, die schon verbunden sind: Die Strecke leuchtet rot.
func _shot_ropeway_remove() -> bool:
	return await _aim_ropeway(100, false)


## Der Laden, wenn alles steht: Die Reihe mit dem Sägewerk ist jetzt am längsten.
func _shot_shop_ropeway() -> bool:
	if not await _hour_five():
		return false
	GameState.money = 700
	GameState.has_vehicle = true
	_place_player(GameState.START_POSITION, Vector3.ZERO)
	await _wait(0.2)
	(_main.get_node("Laden") as CanvasLayer).call(&"open")
	return true


func _shot_ropeway_first() -> bool:
	if not await _hour_five():
		return false
	_place_player(Vector3(8.0, 0.1, -42.0), GameState.building_position(_index_of("storage")))
	GameState.build_requested.emit(RopewaySim.BUILD_TYPE)
	await _wait(0.3)
	return _main.get_node_or_null("Bauplatz") != null


func _shot_ropeway_build() -> bool:
	return await _aim_ropeway(5000, true)


func _shot_ropeway_poor() -> bool:
	return await _aim_ropeway(100, true)


## Polter angeklickt, Blick zum Sägewerk. "tear" reißt die Strecke dazwischen vorher ab.
func _aim_ropeway(money: int, tear: bool) -> bool:
	if not await _hour_five():
		return false
	# Der Bauplatz des vorigen Bildes ist erst im nächsten Moment weg.
	await _wait(0.1)
	if tear:
		GameState.remove_ropeway(_index_of("storage"))
	_place_player(Vector3(0.0, 0.1, -46.0), GameState.building_position(_index_of("storage")))
	GameState.money = money
	GameState.build_requested.emit(RopewaySim.BUILD_TYPE)
	await _wait(0.2)
	var mode: RopewayMode = _main.get_node_or_null("Bauplatz")
	if mode == null:
		return false
	mode.confirm()
	_place_player(Vector3(0.0, 0.1, -46.0), GameState.building_position(_index_of("sawmill")))
	_player().camera.rotation.x = 0.1
	await _wait(0.3)
	return mode.first == _index_of("storage") and mode.looked_at == _index_of("sawmill")
