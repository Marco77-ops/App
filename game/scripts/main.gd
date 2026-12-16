extends Node3D
## Hauptszene: pflanzt den Wald, verdrahtet die Verkaufszone und lässt es schneien.

const TREE_SCENE := preload("res://scenes/fir_tree.tscn")
const TREE_COUNT := 380
const WORLD_SIZE := 150.0
const CLEARING_RADIUS := 13.0
const MIN_TREE_DISTANCE := 2.3

@onready var forest: Node3D = $Wald
@onready var sell_zone: Area3D = $Verkaufszone
@onready var player: CharacterBody3D = $Player


func _ready() -> void:
	_plant_forest()
	_add_snow()
	sell_zone.body_entered.connect(_on_sell_zone_entered)
	sell_zone.body_exited.connect(_on_sell_zone_exited)


## Zufälliger Wald mit Mindestabstand und einer freien Lichtung um die Zentrale.
func _plant_forest() -> void:
	var spots: Array[Vector2] = []
	var half := WORLD_SIZE / 2.0
	var tries := 0
	while spots.size() < TREE_COUNT and tries < 20000:
		tries += 1
		var spot := Vector2(randf_range(-half, half), randf_range(-half, half))
		if spot.length() < CLEARING_RADIUS:
			continue
		var free := true
		for other in spots:
			if spot.distance_to(other) < MIN_TREE_DISTANCE:
				free = false
				break
		if not free:
			continue
		spots.append(spot)
		var tree: Node3D = TREE_SCENE.instantiate()
		tree.size = randf_range(0.8, 1.5)
		tree.variant = randi() % LowPoly.FIR_VARIANTS.size()
		tree.position = Vector3(spot.x, 0.0, spot.y)
		forest.add_child(tree)
	GameState.register_trees(spots.size())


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
	if body.is_in_group("player"):
		GameState.near_hut = true
		GameState.sell_carried()
		GameState.changed.emit()


func _on_sell_zone_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		GameState.near_hut = false
		GameState.changed.emit()
