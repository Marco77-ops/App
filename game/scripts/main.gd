extends Node3D
## Hauptszene: pflanzt den Wald, verdrahtet die Verkaufszone, lässt es schneien
## und speichert regelmäßig den Spielstand.

const TREE_SCENE := preload("res://scenes/fir_tree.tscn")
const LOG_SCENE := preload("res://scenes/log.tscn")
## Unter diesen Namen stehen die Maschinen in der Szene.
const MACHINE_NODES := {"harvester": "Harvester", "skidder": "Skidder"}
const AUTOSAVE_SECONDS := 20.0
## Takt, in dem Gebäude weiterrechnen. Viermal pro Sekunde reicht und bleibt billig.
const FACTORY_STEP := 0.25
## Links neben der Tür der Zentrale, gegenüber vom Fahnenmast.
const ORDER_BOARD_AT := Vector3(-3.6, 0.0, 3.0)
## Rechts vor der Zentrale, außerhalb vom Ring und neben dem Halt des Holz-LKW.
const TRINKET_TREE_AT := Vector3(6.6, 0.0, 4.6)

@onready var forest: Node3D = $Wald
@onready var sell_zone: Area3D = $Verkaufszone
@onready var player: CharacterBody3D = $Player
@onready var sun: DirectionalLight3D = $Sonne
@onready var world_environment: WorldEnvironment = $WorldEnvironment


func _ready() -> void:
	Atmosphere.apply(world_environment.environment, sun)
	# Eine neu aufgebaute Welt weiß noch nicht, wo der Spieler steht. Die Zone meldet es gleich.
	GameState.near_hut = false
	var plan := _plant_forest()
	_add_snow()
	sell_zone.body_entered.connect(_on_sell_zone_entered)
	sell_zone.body_exited.connect(_on_sell_zone_exited)

	player.global_position = GameState.player_position
	var autosave := Timer.new()
	autosave.wait_time = AUTOSAVE_SECONDS
	autosave.autostart = true
	autosave.timeout.connect(save)
	add_child(autosave)
	GameState.sold.connect(save.unbind(1))
	GameState.bought.connect(save.unbind(1))
	GameState.save_requested.connect(save)
	GameState.bought.connect(_place_vehicle.unbind(1))
	_place_vehicle()
	GameState.bought.connect(_place_truck.unbind(1))
	_place_truck()
	GameState.bought.connect(_place_machines.unbind(1))
	_place_machines()
	_place_lying_logs()
	_build_flagpole()
	var board := OrderBoard.new()
	board.name = "Auftragstafel"
	board.position = ORDER_BOARD_AT
	add_child(board)
	GameState.changed.connect(_show_hut_level)
	_show_hut_level()
	GameState.build_mode = false
	GameState.building_hint = ""
	GameState.building_placed.connect(_place_building)
	GameState.build_requested.connect(_start_build)
	for i in GameState.buildings.size():
		_place_building(i)
	GameState.ropeways_changed.connect(_place_ropeways)
	_place_ropeways()
	_add_trinkets(plan)
	var factory := Timer.new()
	factory.wait_time = FACTORY_STEP
	factory.autostart = true
	factory.timeout.connect(GameState.tick_buildings.bind(FACTORY_STEP))
	factory.timeout.connect(GameState.tick_wages.bind(FACTORY_STEP))
	add_child(factory)
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	# Abkürzungen zum Testen. In einer Fassung für Spieler gibt es sie nicht (dev_tools.gd).
	if DevTools.allowed():
		var dev := DevOverlay.new()
		dev.name = "Testmodus"
		add_child(dev)


func _physics_process(delta: float) -> void:
	GameState.tick_ropeways(delta)


func _apply_settings() -> void:
	sun.shadow_enabled = Settings.shadows


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## Speichert den Spielstand samt aktueller Position des Spielers, der Fahrzeuge und der Stämme am Boden.
func save() -> void:
	GameState.player_position = player.global_position
	var vehicle := _vehicle()
	if vehicle != null:
		GameState.vehicle_position = vehicle.global_position
		GameState.vehicle_rotation = vehicle.rotation.y
	for type: String in GameState.machines:
		var machine: Node3D = get_node_or_null(MACHINE_NODES[type])
		if machine != null:
			GameState.machines[type]["position"] = machine.global_position
			GameState.machines[type]["rotation"] = machine.rotation.y
	_note_lying_logs()
	GameState.save_game()


func _note_lying_logs() -> void:
	GameState.lying.clear()
	for piece: Node3D in get_tree().get_nodes_in_group("log"):
		if GameState.lying.size() >= Balance.LYING_MOST:
			break
		if not piece.is_queued_for_deletion():
			# Stämme liegen in ihrer Szene entlang der X-Achse.
			var along := piece.global_basis.x
			GameState.lying.append({"position": piece.global_position, "turn": atan2(-along.z, along.x), "kind": piece.kind})


## Legt die Stämme aus dem Spielstand wieder dorthin, wo sie lagen.
func _place_lying_logs() -> void:
	for entry in GameState.lying:
		var piece: RigidBody3D = LOG_SCENE.instantiate()
		piece.kind = entry["kind"]
		piece.transform = Transform3D(Basis(Vector3.UP, entry["turn"]), entry["position"])
		piece.linear_damp = 2.0
		piece.angular_damp = 8.0
		add_child(piece)


func _vehicle() -> Vehicle:
	return get_node_or_null("Rueckewagen") as Vehicle


## Stellt den Rückewagen in die Welt, sobald er gekauft ist.
func _place_vehicle() -> void:
	if not GameState.has_vehicle or _vehicle() != null:
		return
	var vehicle := Vehicle.new()
	vehicle.name = "Rueckewagen"
	vehicle.position = GameState.vehicle_position
	vehicle.rotation.y = GameState.vehicle_rotation
	add_child(vehicle)


## Stellt Harvester und Skidder in die Welt, sobald sie gekauft sind (docs/specs/maschinen.md).
func _place_machines() -> void:
	for type: String in GameState.machines:
		if get_node_or_null(MACHINE_NODES[type]) != null:
			continue
		var machine: Drivable = Harvester.new() if type == "harvester" else Skidder.new()
		machine.name = MACHINE_NODES[type]
		machine.position = GameState.machines[type]["position"]
		add_child(machine)


## Stellt den Holz-LKW und sein Schild in die Welt, sobald er gekauft ist (docs/specs/holz-lkw.md).
func _place_truck() -> void:
	if not GameState.has_truck() or get_node_or_null("HolzLkw") != null:
		return
	var spot := LoadingSpot.new()
	spot.name = "Ladeplatz"
	add_child(spot)
	var truck := Truck.new()
	truck.name = "HolzLkw"
	add_child(truck)


## Fahnenmast an der Zentrale: je Ausbaustufe ein goldener Wimpel mehr.
func _build_flagpole() -> void:
	var pole := MeshInstance3D.new()
	pole.name = "Fahnenmast"
	var pole_mesh := BoxMesh.new()
	pole_mesh.size = Vector3(0.14, 6.0, 0.14)
	pole.mesh = pole_mesh
	pole.position = Vector3(4.2, 3.0, 3.2)
	add_child(pole)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = LowPoly.GOLD
	for i in Balance.HUT_LEVELS.size() - 1:
		var flag_mesh := BoxMesh.new()
		flag_mesh.size = Vector3(1.1, 0.5, 0.05)
		flag_mesh.material = gold
		var flag := MeshInstance3D.new()
		flag.mesh = flag_mesh
		flag.position = Vector3(0.62, 2.6 - i * 0.65, 0.0)
		pole.add_child(flag)


func _show_hut_level() -> void:
	var pole := get_node_or_null("Fahnenmast")
	if pole == null:
		return
	pole.visible = GameState.hut_level > 0
	for i in pole.get_child_count():
		(pole.get_child(i) as Node3D).visible = i < GameState.hut_level


func _place_building(index: int) -> void:
	var building := GameState.buildings[index]
	var node: Building
	match building["type"]:
		"storage":
			node = Storage.new()
		"elf_hut":
			node = ElfHut.new()
		"carpentry":
			node = Carpentry.new()
		HouseSim.WORKS:
			node = HouseWorks.new()
		HouseSim.HOUSE:
			node = ElfHouse.new()
		_:
			node = Sawmill.new()
	node.index = index
	node.position = GameState.building_position(index)
	node.rotation.y = building["rotation"]
	add_child(node)


## Stellt neue Seilbahnen auf und räumt abgerissene weg (docs/specs/foerderstrecken.md).
func _place_ropeways() -> void:
	var standing: Array[int] = []
	for ropeway: Ropeway in get_tree().get_nodes_in_group("ropeway"):
		if GameState.buildings[ropeway.index].has("rope"):
			standing.append(ropeway.index)
		else:
			# Wer gerade einen Weg sucht, soll die Masten schon nicht mehr finden.
			remove_child(ropeway)
			ropeway.queue_free()
	for i in GameState.buildings.size():
		if GameState.buildings[i].has("rope") and not standing.has(i):
			var ropeway := Ropeway.new()
			ropeway.index = i
			add_child(ropeway)


## Zeigt den Bau-Umriss. Läuft schon einer, bleibt es bei dem.
func _start_build(type: String) -> void:
	if get_node_or_null("Bauplatz") != null:
		return
	if type == RopewaySim.BUILD_TYPE:
		var ropeway := RopewayMode.new()
		ropeway.name = "Bauplatz"
		add_child(ropeway)
		return
	var build := BuildMode.new()
	build.name = "Bauplatz"
	build.type = type
	add_child(build)


## Pflanzt den Wald nach dem Plan aus ForestPlan. Der hängt nur an GameState.world_seed, damit
## derselbe Spielstand denselben Wald ergibt. Schon gefällte Bäume werden nur als Stumpf gepflanzt.
## Gibt den Plan zurück, denn ihn neu zu rechnen dauert.
func _plant_forest() -> Array[Dictionary]:
	var plan := ForestPlan.trees(GameState.world_seed)
	var gold_total := 0
	var gold_found := 0
	var left := 0
	for index in plan.size():
		var entry := plan[index]
		var spot: Vector2 = entry["spot"]
		var at := Vector3(spot.x, 0.0, spot.y)
		if entry["golden"]:
			gold_total += 1
		if GameState.felled.has(index):
			if entry["golden"]:
				gold_found += 1
			forest.add_child(LowPoly.make_stump(at, entry["size"], entry["kind"]))
			continue
		left += 1
		var tree: Node3D = TREE_SCENE.instantiate()
		tree.index = index
		tree.size = entry["size"]
		tree.kind = entry["kind"]
		tree.variant = entry["shape"]
		tree.golden = entry["golden"]
		tree.position = at
		forest.add_child(tree)
	GameState.register_trees(plan.size(), left)
	GameState.register_gold(gold_total, gold_found)
	return plan


## Hängt die Sammelobjekte in ihre Bäume und stellt die Tanne auf, an der die gefundenen hängen
## (docs/specs/sammelobjekte.md). Kommt nach den Gebäuden, damit unter keinem etwas liegt.
func _add_trinkets(plan: Array[Dictionary]) -> void:
	var tree := TrinketTree.new()
	tree.name = "Schmucktanne"
	tree.position = TRINKET_TREE_AT
	add_child(tree)
	GameState.register_trinkets(Trinkets.place(plan, GameState.world_seed))
	var field := TrinketField.new()
	field.name = "Schmuck"
	add_child(field)
	field.hide_pieces(plan)
	GameState.trinket_found.connect(save.unbind(1))


func _add_snow() -> void:
	var flake := QuadMesh.new()
	flake.size = Vector2(0.1, 0.1)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake.material = material

	var snow := CPUParticles3D.new()
	snow.name = "Schnee"
	snow.mesh = flake
	snow.amount = 900
	snow.lifetime = 7.0
	snow.preprocess = 7.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(30.0, 0.5, 30.0)
	snow.direction = Vector3.DOWN
	snow.spread = 8.0
	snow.gravity = Vector3.ZERO
	snow.initial_velocity_min = 2.0
	snow.initial_velocity_max = 3.0
	snow.position = Vector3(0.0, 16.0, 0.0)
	player.add_child(snow)


func _on_sell_zone_entered(body: Node3D) -> void:
	if body.is_in_group("vehicle"):
		GameState.sell_vehicle_load()
	elif body.is_in_group("player"):
		GameState.near_hut = true
		GameState.sell_carried()
		GameState.changed.emit()


func _on_sell_zone_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		GameState.near_hut = false
		GameState.changed.emit()
